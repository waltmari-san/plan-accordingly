-- Plan accordingly · project types (Counter-Strike projects) · Supabase setup, part 3
-- Run once after supabase-common.sql: SQL Editor → New query → paste → Run.
-- Adds one column to projects; existing projects become 'general'. Nothing is deleted.
alter table public.projects add column if not exists type text not null default 'general';
alter table public.projects drop constraint if exists projects_type_check;
alter table public.projects add constraint projects_type_check check (type in ('general', 'cs'));
-- boards, utility sheets, utils, map images and lineup screenshots are stored as rows in
-- public.project_items (kinds 'board', 'sheet', 'util', 'map', 'img') — same member-only rules as notes.
