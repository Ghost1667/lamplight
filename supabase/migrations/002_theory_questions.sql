-- Lamplight update: theory / essay questions (no exact answer required).
-- Run once in Supabase: SQL Editor → New query → paste → Run. Safe to run again.
--
-- Theory questions sit under a topic like MCQ questions, but have a marking
-- guide instead of fixed options. Learners write their own answer and rate
-- themselves against the guide (confident / partly / unsure). The answer and
-- self-rating are saved so the learner (or a teacher) can review them later.

create table if not exists public.theory_questions (
  id          uuid primary key default gen_random_uuid(),
  topic_id    text not null references public.topics (id) on delete cascade,
  question    text not null,
  guidance    text not null default '',   -- suggested answer / marking points
  marks       smallint not null default 10,
  created_at  timestamptz not null default now()
);
create index if not exists theory_questions_topic_idx on public.theory_questions (topic_id);

create table if not exists public.theory_attempts (
  learner_id         uuid not null references public.learners (id) on delete cascade,
  theory_question_id uuid not null references public.theory_questions (id) on delete cascade,
  answer             text not null default '',
  self_rating        text not null default 'unsure' check (self_rating in ('confident','partly','unsure')),
  created_at         timestamptz not null default now(),
  primary key (learner_id, theory_question_id)   -- one attempt per learner per question
);
create index if not exists theory_attempts_learner_idx on public.theory_attempts (learner_id);
create index if not exists theory_attempts_question_idx on public.theory_attempts (theory_question_id);

alter table public.theory_questions enable row level security;
alter table public.theory_attempts enable row level security;

drop policy if exists "theory readable" on public.theory_questions;
create policy "theory readable" on public.theory_questions
  for select to anon, authenticated using (true);

drop policy if exists "admins edit theory" on public.theory_questions;
create policy "admins edit theory" on public.theory_questions
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "own theory attempts" on public.theory_attempts;
create policy "own theory attempts" on public.theory_attempts
  for all to authenticated
  using (exists (select 1 from public.learners l where l.id = learner_id and l.owner = auth.uid()))
  with check (exists (select 1 from public.learners l where l.id = learner_id and l.owner = auth.uid()));

grant select on public.theory_questions to anon, authenticated;
grant insert, update, delete on public.theory_questions to authenticated;
grant select, insert, update, delete on public.theory_attempts to authenticated;