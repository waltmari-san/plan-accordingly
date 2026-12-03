-- Plan accordingly · Common tab (shared projects) · Supabase setup, part 2
-- Run once after supabase-setup.sql: SQL Editor → New query → paste → Run.
-- Creates new tables only; nothing existing is changed or deleted.
-- (The "drop … if exists" lines only let you run this file again without errors.)
--
-- Rules, enforced by the database:
--   • a project and its notes are visible only to its members
--   • you can join a project only with its invite link (join_project)
--   • only the owner can delete a project; anyone can leave
--   • profiles (username + picture) are visible only to you and people you share a project with

-- ---------- tables ----------
create table if not exists public.profiles (
  id         uuid primary key default auth.uid() references auth.users (id) on delete cascade,
  username   text not null unique check (username ~ '^[a-z0-9_.]{3,20}$'),
  avatar     text check (avatar is null or length(avatar) < 150000), -- small JPEG as data URL
  updated_at timestamptz not null default now()
);

create table if not exists public.projects (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (length(name) between 1 and 80),
  owner       uuid not null default auth.uid() references auth.users (id) on delete cascade,
  invite_code text not null unique default replace(gen_random_uuid()::text, '-', ''),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table if not exists public.project_members (
  project_id uuid not null references public.projects (id) on delete cascade,
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  joined_at  timestamptz not null default now(),
  primary key (project_id, user_id)
);

create table if not exists public.project_items (
  project_id uuid not null references public.projects (id) on delete cascade,
  kind       text not null,                 -- 'note' (later: 'photo', 'strat', …)
  id         text not null,
  data       jsonb,
  deleted    boolean not null default false,
  updated_by uuid default auth.uid(),
  updated_at timestamptz not null default now(),
  primary key (project_id, kind, id)
);
create index if not exists project_items_changes on public.project_items (project_id, updated_at);
create index if not exists project_members_user on public.project_members (user_id);

-- ---------- helpers (security definer = can look at memberships without tripping the rules) ----------
create or replace function public.is_member(p uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.project_members m where m.project_id = p and m.user_id = (select auth.uid()));
$$;

create or replace function public.shares_project(u uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.project_members a
    join public.project_members b on a.project_id = b.project_id
    where a.user_id = (select auth.uid()) and b.user_id = u);
$$;

-- the creator of a project becomes its first member
create or replace function public.projects_add_owner() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.project_members (project_id, user_id) values (new.id, new.owner) on conflict do nothing;
  return new;
end $$;
drop trigger if exists projects_add_owner on public.projects;
create trigger projects_add_owner after insert on public.projects
  for each row execute function public.projects_add_owner();

-- joining only works with a valid invite code
create or replace function public.join_project(code text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare pid uuid;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  select id into pid from public.projects where invite_code = code;
  if pid is null then raise exception 'invalid invite'; end if;
  insert into public.project_members (project_id, user_id) values (pid, auth.uid()) on conflict do nothing;
  return pid;
end $$;

-- server clock for "changed since …"
create or replace function public.common_touch() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;
drop trigger if exists project_items_touch on public.project_items;
create trigger project_items_touch before insert or update on public.project_items for each row execute function public.common_touch();
drop trigger if exists projects_touch on public.projects;
create trigger projects_touch before update on public.projects for each row execute function public.common_touch();
drop trigger if exists profiles_touch on public.profiles;
create trigger profiles_touch before insert or update on public.profiles for each row execute function public.common_touch();

-- ---------- row-level security ----------
alter table public.profiles        enable row level security;
alter table public.projects        enable row level security;
alter table public.project_members enable row level security;
alter table public.project_items   enable row level security;

drop policy if exists "profiles: me and project mates" on public.profiles;
drop policy if exists "profiles: create my own"        on public.profiles;
drop policy if exists "profiles: edit my own"          on public.profiles;
create policy "profiles: me and project mates" on public.profiles for select to authenticated using (id = (select auth.uid()) or public.shares_project(id));
create policy "profiles: create my own"        on public.profiles for insert to authenticated with check (id = (select auth.uid()));
create policy "profiles: edit my own"          on public.profiles for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));

drop policy if exists "projects: members see"      on public.projects;
drop policy if exists "projects: create as owner"  on public.projects;
drop policy if exists "projects: members rename"   on public.projects;
drop policy if exists "projects: owner deletes"    on public.projects;
create policy "projects: members see"     on public.projects for select to authenticated using (owner = (select auth.uid()) or public.is_member(id));
create policy "projects: create as owner" on public.projects for insert to authenticated with check (owner = (select auth.uid()));
create policy "projects: members rename"  on public.projects for update to authenticated using (public.is_member(id)) with check (public.is_member(id));
create policy "projects: owner deletes"   on public.projects for delete to authenticated using (owner = (select auth.uid()));

drop policy if exists "members: see fellow members"   on public.project_members;
drop policy if exists "members: leave or owner removes" on public.project_members;
create policy "members: see fellow members"     on public.project_members for select to authenticated using (public.is_member(project_id));
create policy "members: leave or owner removes" on public.project_members for delete to authenticated using (
  user_id = (select auth.uid()) or exists (select 1 from public.projects p where p.id = project_id and p.owner = (select auth.uid())));
-- no insert policy: joining happens only through join_project() and the owner trigger

drop policy if exists "items: members read"   on public.project_items;
drop policy if exists "items: members add"    on public.project_items;
drop policy if exists "items: members edit"   on public.project_items;
drop policy if exists "items: members delete" on public.project_items;
create policy "items: members read"   on public.project_items for select to authenticated using (public.is_member(project_id));
create policy "items: members add"    on public.project_items for insert to authenticated with check (public.is_member(project_id));
create policy "items: members edit"   on public.project_items for update to authenticated using (public.is_member(project_id)) with check (public.is_member(project_id));
create policy "items: members delete" on public.project_items for delete to authenticated using (public.is_member(project_id));

-- ---------- who may touch what at all ----------
revoke all on public.profiles, public.projects, public.project_members, public.project_items from anon;
revoke all on public.projects from authenticated;
grant select, insert, delete on public.projects to authenticated;
grant update (name) on public.projects to authenticated;           -- members can rename, nothing else
grant select, insert, update on public.profiles to authenticated;
grant select, delete on public.project_members to authenticated;
grant select, insert, update, delete on public.project_items to authenticated;
revoke all on function public.join_project(text) from public, anon;
grant execute on function public.join_project(text) to authenticated;
revoke all on function public.is_member(uuid), public.shares_project(uuid) from public, anon;
grant execute on function public.is_member(uuid), public.shares_project(uuid) to authenticated;
