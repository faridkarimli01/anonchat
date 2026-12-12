-- =========================================================
-- Sky of Lanterns — Supabase schema
-- Supabase → SQL Editor → paste this whole file → Run
-- =========================================================

create extension if not exists pgcrypto;

-- ---------- Tables ----------
create table if not exists public.lanterns (
  id          uuid primary key default gen_random_uuid(),
  body        text not null check (char_length(body) between 3 and 240),
  color       text not null check (color in ('#ffb48a','#ff6f91','#7fe0c3','#b9a4ff')),
  city        text not null check (char_length(city) <= 60),
  local_time  text not null check (char_length(local_time) <= 8),
  reports     int  not null default 0,
  created_at  timestamptz not null default now()
);

-- The author is stored separately so others can't see who wrote what
create table if not exists public.lantern_owners (
  lantern_id uuid primary key references public.lanterns(id) on delete cascade,
  author     uuid not null
);

create table if not exists public.lantern_reports (
  lantern_id uuid references public.lanterns(id) on delete cascade,
  reporter   uuid not null,
  primary key (lantern_id, reporter)
);

create table if not exists public.threads (
  id         uuid primary key default gen_random_uuid(),
  lantern_id uuid not null references public.lanterns(id) on delete cascade,
  opener     uuid not null,
  owner      uuid not null,
  closed     boolean not null default false,
  created_at timestamptz not null default now(),
  unique (lantern_id, opener)
);

create table if not exists public.messages (
  id         uuid primary key default gen_random_uuid(),
  thread_id  uuid not null references public.threads(id) on delete cascade,
  sender     uuid not null default auth.uid(),
  body       text not null check (char_length(body) between 1 and 500),
  created_at timestamptz not null default now()
);

create index if not exists lanterns_created_idx on public.lanterns(created_at desc);
create index if not exists messages_thread_idx  on public.messages(thread_id, created_at);
create index if not exists owners_author_idx    on public.lantern_owners(author);

-- ---------- Link / contact-details filter ----------
create or replace function public.has_contact(t text) returns boolean
language sql immutable as $$
  select t ~* '(https?://|www\.|\.(com|net|org|az|ru|io)\M|@[a-z0-9_]{3,}|\+?\d[\d\s\-]{7,}\d|t\.me|instagram|telegram|whatsapp|snapchat)'
$$;

-- ---------- RLS ----------
alter table public.lanterns        enable row level security;
alter table public.lantern_owners  enable row level security;
alter table public.lantern_reports enable row level security;
alter table public.threads         enable row level security;
alter table public.messages        enable row level security;

-- Lanterns: those newer than 24 hours with fewer than 3 reports are visible to everyone
drop policy if exists "lanterns read" on public.lanterns;
create policy "lanterns read" on public.lanterns for select to authenticated
  using (created_at > now() - interval '24 hours' and reports < 3);

-- Everyone sees ownership of their own lanterns only
drop policy if exists "owners read own" on public.lantern_owners;
create policy "owners read own" on public.lantern_owners for select to authenticated
  using (author = auth.uid());

-- Chats: visible only to the two participants
drop policy if exists "threads read" on public.threads;
create policy "threads read" on public.threads for select to authenticated
  using (auth.uid() in (opener, owner) and created_at > now() - interval '24 hours');

-- Messages: only the two participants can read and write; no writing to an ended chat
drop policy if exists "messages read" on public.messages;
create policy "messages read" on public.messages for select to authenticated
  using (exists (select 1 from public.threads t where t.id = thread_id and auth.uid() in (t.opener, t.owner)));

drop policy if exists "messages write" on public.messages;
create policy "messages write" on public.messages for insert to authenticated
  with check (
    sender = auth.uid()
    and exists (select 1 from public.threads t
                where t.id = thread_id and auth.uid() in (t.opener, t.owner)
                  and not t.closed and t.created_at > now() - interval '24 hours')
  );

-- ---------- Spam and link protection for messages ----------
create or replace function public.messages_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if public.has_contact(new.body) then raise exception 'links not allowed'; end if;
  if (select count(*) from public.messages
      where sender = auth.uid() and created_at > now() - interval '1 minute') >= 20 then
    raise exception 'rate limit';
  end if;
  return new;
end $$;
drop trigger if exists messages_guard on public.messages;
create trigger messages_guard before insert on public.messages
  for each row execute function public.messages_guard();

-- ---------- RPC functions ----------
create or replace function public.release_lantern(p_body text, p_color text, p_city text, p_local_time text)
returns public.lanterns language plpgsql security definer set search_path = public as $$
declare r public.lanterns;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if public.has_contact(p_body) then raise exception 'links not allowed'; end if;
  if (select count(*) from public.lantern_owners o join public.lanterns l on l.id = o.lantern_id
      where o.author = auth.uid() and l.created_at > now() - interval '10 minutes') >= 3 then
    raise exception 'rate limit';
  end if;
  insert into public.lanterns(body, color, city, local_time)
  values (trim(p_body), p_color, left(p_city, 60), left(p_local_time, 8)) returning * into r;
  insert into public.lantern_owners values (r.id, auth.uid());
  return r;
end $$;

create or replace function public.open_thread(p_lantern uuid)
returns public.threads language plpgsql security definer set search_path = public as $$
declare v_owner uuid; r public.threads;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  select author into v_owner from public.lantern_owners where lantern_id = p_lantern;
  if v_owner is null then raise exception 'lantern not found'; end if;
  if v_owner = auth.uid() then raise exception 'own lantern'; end if;
  select * into r from public.threads where lantern_id = p_lantern and opener = auth.uid();
  if found then return r; end if;
  insert into public.threads(lantern_id, opener, owner) values (p_lantern, auth.uid(), v_owner) returning * into r;
  return r;
end $$;

create or replace function public.close_thread(p_thread uuid)
returns void language sql security definer set search_path = public as $$
  update public.threads set closed = true
  where id = p_thread and auth.uid() in (opener, owner);
$$;

create or replace function public.report_lantern(p_lantern uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  insert into public.lantern_reports values (p_lantern, auth.uid()) on conflict do nothing;
  if found then update public.lanterns set reports = reports + 1 where id = p_lantern; end if;
end $$;

grant execute on function public.release_lantern(text,text,text,text) to authenticated;
grant execute on function public.open_thread(uuid)   to authenticated;
grant execute on function public.close_thread(uuid)  to authenticated;
grant execute on function public.report_lantern(uuid) to authenticated;

-- ---------- Realtime ----------
alter publication supabase_realtime add table public.lanterns, public.threads, public.messages;

-- ---------- Delete everything older than 24 hours (optional, needs pg_cron) ----------
-- Database → Extensions → enable pg_cron, then:
-- select cron.schedule('fener-cleanup', '0 * * * *',
--   $$delete from public.lanterns where created_at < now() - interval '25 hours'$$);
