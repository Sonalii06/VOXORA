-- Practice questions, missing concepts, fuller resume details, and Word files.
-- Additive only: the previous app version keeps working against this schema.

alter table public.resumes
  add column education jsonb not null default '[]',
  add column experience jsonb not null default '[]';

alter table public.answer_feedback
  add column missing_concepts text[] not null default '{}';

-- One practice question and, once answered, its marking. Like interviews,
-- rows are written only by the Edge Function, so scores cannot be forged.
create table public.practice_attempts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  -- Client-generated key making "next question" safe to retry.
  request_id uuid not null,
  topic text not null check (char_length(topic) between 1 and 120),
  difficulty text not null
    check (difficulty in ('foundational', 'intermediate', 'rigorous')),
  prompt text not null check (char_length(prompt) between 1 and 2000),
  hint text not null default '',
  answer text not null default '' check (char_length(answer) <= 8000),
  score integer check (score between 0 and 100),
  feedback text not null default '',
  stronger_answer text not null default '',
  missing_concepts text[] not null default '{}',
  created_at timestamptz not null default now(),
  answered_at timestamptz,
  unique (user_id, request_id),
  check ((score is null) = (answered_at is null))
);
create index practice_attempts_user_created_idx
  on public.practice_attempts (user_id, created_at desc);

revoke all on public.practice_attempts from anon, authenticated;
grant all on public.practice_attempts to service_role;
grant select, delete on public.practice_attempts to authenticated;
alter table public.practice_attempts enable row level security;
create policy "read own practice" on public.practice_attempts for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "delete own practice" on public.practice_attempts for delete to authenticated
  using ((select auth.uid()) = user_id);

update storage.buckets
set allowed_mime_types = array[
  'application/pdf',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
]
where id = 'resumes';

-- Same as before, plus missing_concepts. Older payloads without it still work.
create or replace function public.save_evaluation(
  p_session uuid,
  p_user uuid,
  p_evaluation jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform 1 from public.interview_sessions
    where id = p_session and user_id = p_user
    for update;
  if not found then
    raise exception 'session_not_found';
  end if;
  if exists (
    select 1 from public.session_evaluations where session_id = p_session
  ) then
    return;
  end if;

  insert into public.session_evaluations
    (session_id, user_id, overall_score, summary, strengths, improvements, model)
  values (
    p_session,
    p_user,
    (p_evaluation ->> 'overall_score')::integer,
    p_evaluation ->> 'summary',
    array(select jsonb_array_elements_text(p_evaluation -> 'strengths')),
    array(select jsonb_array_elements_text(p_evaluation -> 'improvements')),
    p_evaluation ->> 'model'
  );

  insert into public.rubric_scores
    (session_id, user_id, position, dimension, score, rationale)
  select p_session, p_user, r.ordinality, r.value ->> 'dimension',
         (r.value ->> 'score')::integer, r.value ->> 'rationale'
  from jsonb_array_elements(p_evaluation -> 'rubric') with ordinality as r;

  insert into public.answer_feedback
    (question_id, session_id, user_id, score, feedback, stronger_answer,
     missing_concepts)
  select (a.value ->> 'question_id')::uuid, p_session, p_user,
         (a.value ->> 'score')::integer, a.value ->> 'feedback',
         coalesce(a.value ->> 'stronger_answer', ''),
         array(select jsonb_array_elements_text(
           coalesce(a.value -> 'missing_concepts', '[]'::jsonb)))
  from jsonb_array_elements(p_evaluation -> 'answers') as a
  join public.session_questions q
    on q.id = (a.value ->> 'question_id')::uuid and q.session_id = p_session;

  update public.interview_sessions set status = 'evaluated' where id = p_session;
end;
$$;
