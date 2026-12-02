-- Plan accordingly · Supabase setup
-- Run once: Supabase dashboard → SQL Editor → New query → paste → Run.
-- One table for personal data of all apps (planner now, Muscle Maker later).
-- Row-level security: every row belongs to one user and only that user can read or change it.

create table if not exists public.items (
  user_id    uuid        not null default auth.uid() references auth.users (id) on delete cascade,
  app        text        not null,               -- 'planner', later 'musclemaker'
  kind       text        not null,               -- 'day' | 'note' | 'folder' | …
  id         text        not null,               -- e.g. '2026-12-02' or a note id
  data       jsonb,                              -- the item itself (markdown etc.)
  deleted    boolean     not null default false, -- deletions sync too
  updated_at timestamptz not null default now(), -- set by the server, used to fetch changes
  primary key (user_id, app, kind, id)
);

create index if not exists items_changes on public.items (user_id, app, updated_at);

-- server clock decides updated_at, so "what changed since…" is reliable across devices
create or replace function public.items_touch() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists items_touch on public.items;
create trigger items_touch before insert or update on public.items
  for each row execute function public.items_touch();

-- only the owner, only when signed in
alter table public.items enable row level security;

drop policy if exists "items: owner reads"   on public.items;
drop policy if exists "items: owner inserts" on public.items;
drop policy if exists "items: owner updates" on public.items;
drop policy if exists "items: owner deletes" on public.items;

create policy "items: owner reads"   on public.items for select to authenticated using ((select auth.uid()) = user_id);
create policy "items: owner inserts" on public.items for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "items: owner updates" on public.items for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "items: owner deletes" on public.items for delete to authenticated using ((select auth.uid()) = user_id);

revoke all on public.items from anon;
grant select, insert, update, delete on public.items to authenticated;
