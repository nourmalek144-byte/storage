-- Run this once in Supabase: SQL Editor > New query > paste > Run.
-- Before that: Authentication > Sign In / Providers > enable "Allow anonymous sign-ins".

create table public.messages (
  id bigint generated always as identity primary key,
  room text not null,
  user_id uuid not null default auth.uid(),
  name text not null default 'Anonymous',
  kind text not null default 'text' check (kind in ('text','img','vid','voice','file')),
  body text check (char_length(body) <= 4000),
  file_path text,
  file_name text,
  file_size bigint,
  mime text,
  duration int,
  edited_at timestamptz,
  created_at timestamptz not null default now()
);

create index messages_room_id_idx on public.messages (room, id desc);

alter table public.messages enable row level security;

create policy "read messages"  on public.messages for select to authenticated using (true);
create policy "send messages"  on public.messages for insert to authenticated with check (user_id = auth.uid());
create policy "edit own"       on public.messages for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "delete own"     on public.messages for delete to authenticated using (user_id = auth.uid());

-- live updates
alter publication supabase_realtime add table public.messages;

-- file storage (public bucket, random file names)
insert into storage.buckets (id, name, public, file_size_limit)
values ('chat', 'chat', true, 52428800)
on conflict (id) do nothing;

create policy "upload to chat bucket" on storage.objects
  for insert to authenticated with check (bucket_id = 'chat');
