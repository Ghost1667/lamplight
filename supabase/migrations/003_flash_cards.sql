-- Lamplight update: tertiary (University) band + flash cards.
-- Run once in Supabase: SQL Editor â†’ New query â†’ paste â†’ Run. Safe to run again.
--
-- Adds the 'tertiary' band (University) so courses can sit alongside Primary and
-- Secondary subjects. At tertiary level a topic's 'class' becomes a 'department'
-- (any text; null = all departments).
--
-- Also adds a public flash_cards table (front/back per topic) that library
-- editors can manage from the Manage panel and learners can study.

do $$
begin
  -- 1a. Allow 'tertiary' in subject bands (named constraint, safe to re-run).
  if exists (
    select 1 from pg_constraint
    where conrelid = 'public.subjects'::regclass
      and contype = 'c'
      and conname = 'subjects_bands_valid'
  ) then
    alter table public.subjects drop constraint subjects_bands_valid;
  end if;
  alter table public.subjects
    add constraint subjects_bands_valid
    check (bands <@ array['primary','jss','sss','tertiary']::text[]);

  -- 1b. Allow 'tertiary' in topic bands (replace any existing inline band check).
  if exists (
    select 1 from pg_constraint
    where conrelid = 'public.topics'::regclass
      and contype = 'c'
      and pg_get_constraintdef(oid) like '%band in (%'
  ) then
    execute (
      'alter table public.topics drop constraint ' ||
      (select conname from pg_constraint
       where conrelid = 'public.topics'::regclass
         and contype = 'c'
         and pg_get_constraintdef(oid) like '%band in (%'
       limit 1)
    );
  end if;
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.topics'::regclass and conname = 'topics_band'
  ) then
    alter table public.topics
      add constraint topics_band check (band in ('primary','jss','sss','tertiary'));
  end if;

  -- 1c. Allow any department text for tertiary topics (null = all departments).
  if exists (
    select 1 from pg_constraint
    where conrelid = 'public.topics'::regclass
      and contype = 'c'
      and conname = 'topics_class_valid'
  ) then
    alter table public.topics drop constraint topics_class_valid;
  end if;
  alter table public.topics
    add constraint topics_class_valid check (
      class is null
      or (band = 'primary' and class in ('Primary 1','Primary 2','Primary 3','Primary 4','Primary 5','Primary 6'))
      or (band = 'jss'     and class in ('JSS 1','JSS 2','JSS 3'))
      or (band = 'sss'     and class in ('SS 1','SS 2','SS 3'))
      or (band = 'tertiary')
    );

  -- 2. Flash cards table.
  create table if not exists public.flash_cards (
    id          uuid primary key default gen_random_uuid(),
    topic_id    text not null references public.topics (id) on delete cascade,
    front       text not null,
    back        text not null,
    sort        int  not null default 99,
    created_at  timestamptz not null default now()
  );
  create index if not exists flash_cards_topic_idx on public.flash_cards (topic_id);

  alter table public.flash_cards enable row level security;
  drop policy if exists \"library readable\" on public.flash_cards;
  create policy \"library readable\" on public.flash_cards
    for select to anon, authenticated using (true);
  drop policy if exists \"admins edit flash cards\" on public.flash_cards;
  create policy \"admins edit flash cards\" on public.flash_cards
    for all to authenticated using (public.is_admin()) with check (public.is_admin());

  grant select on public.flash_cards to anon, authenticated;
  grant insert, update, delete on public.flash_cards to authenticated;
end
$$;
