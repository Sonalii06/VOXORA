-- Verifies user isolation, forged-write protection, and the data lifecycle.
-- Any failed expectation aborts with an error.
\set ON_ERROR_STOP on
begin;
create function pg_temp.expect(ok boolean, what text) returns void language plpgsql as
$$ begin if ok is not true then raise exception 'FAILED: %', what; end if;
  raise notice 'ok - %', what; end $$;
create function pg_temp.expect_denied(statement text, what text) returns void language plpgsql as
$$ begin
  begin execute statement;
  exception when insufficient_privilege or check_violation then
    raise notice 'ok - %', what; return; end;
  raise exception 'FAILED (was allowed): %', what; end $$;
grant execute on all functions in schema pg_temp to public;

insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a'), ('00000000-0000-0000-0000-00000000000b');

set local role service_role;
insert into public.profiles (user_id, full_name) values
  ('00000000-0000-0000-0000-00000000000b', 'Bob');
insert into public.interview_sessions
  (id, user_id, request_id, mode, topic, difficulty, target_questions, target_minutes)
values
  ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a', gen_random_uuid(), 'viva', 'OS', 'intermediate', 4, 10),
  ('10000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000b', gen_random_uuid(), 'viva', 'DBMS', 'intermediate', 4, 10);
insert into public.session_questions (id, session_id, user_id, position, kind, prompt) values
  ('20000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a', 1, 'primary', 'Q'),
  ('20000000-0000-0000-0000-00000000000b', '10000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000b', 1, 'primary', 'Q');
insert into public.session_answers (question_id, session_id, user_id, answer, input_mode) values
  ('20000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a', 'A', 'voice'),
  ('20000000-0000-0000-0000-00000000000b', '10000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000b', 'A', 'voice');

select public.save_evaluation(s.id, s.user_id, jsonb_build_object(
  'overall_score', 71, 'summary', 'S', 'strengths', '["a"]'::jsonb,
  'improvements', '["b"]'::jsonb, 'model', 'test',
  'rubric', '[{"dimension":"Technical correctness","score":71,"rationale":"r"}]'::jsonb,
  'answers', jsonb_build_array(jsonb_build_object('question_id', q.id, 'score', 71, 'feedback', 'f'))))
from public.interview_sessions s join public.session_questions q on q.session_id = s.id;
select pg_temp.expect((select count(*) from public.answer_feedback) = 2, 'evaluation stores per-answer feedback');
select public.save_evaluation('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a',
  '{"overall_score":5,"summary":"dup","strengths":[],"improvements":[],"model":"x","rubric":[],"answers":[]}');
select pg_temp.expect((select overall_score from public.session_evaluations where session_id = '10000000-0000-0000-0000-00000000000a') = 71,
  'a duplicate evaluation does not overwrite the first');
select pg_temp.expect((select status from public.interview_sessions where id = '10000000-0000-0000-0000-00000000000a') = 'evaluated', 'session is marked evaluated');

select pg_temp.expect(public.consume_ai_quota('00000000-0000-0000-0000-00000000000a', 2), 'quota call 1 allowed');
select pg_temp.expect(public.consume_ai_quota('00000000-0000-0000-0000-00000000000a', 2), 'quota call 2 allowed');
select pg_temp.expect(not public.consume_ai_quota('00000000-0000-0000-0000-00000000000a', 2), 'quota call 3 refused');

insert into public.practice_attempts (user_id, request_id, topic, difficulty, prompt)
values ('00000000-0000-0000-0000-00000000000a', gen_random_uuid(), 'OS', 'foundational', 'Q'),
       ('00000000-0000-0000-0000-00000000000b', gen_random_uuid(), 'OS', 'foundational', 'Q');
select pg_temp.expect_denied($$insert into public.practice_attempts (user_id, request_id, topic, difficulty, prompt, score)
  values ('00000000-0000-0000-0000-00000000000a', gen_random_uuid(), 'OS', 'foundational', 'Q', 90)$$, 'a practice score needs an answer time');

-- As Alice -----------------------------------------------------------------
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
select pg_temp.expect((select count(*) from public.interview_sessions) = 1, 'sees only own sessions');
select pg_temp.expect((select count(*) from public.session_questions) = 1, 'sees only own questions');
select pg_temp.expect((select count(*) from public.session_answers) = 1, 'sees only own answers');
select pg_temp.expect((select count(*) from public.session_evaluations) = 1, 'sees only own evaluations');
select pg_temp.expect((select count(*) from public.rubric_scores) = 1, 'sees only own rubric');
select pg_temp.expect((select count(*) from public.answer_feedback) = 1, 'sees only own feedback');
select pg_temp.expect((select count(*) from public.profiles) = 0, 'cannot read another profile');

select pg_temp.expect((select count(*) from public.practice_attempts) = 1, 'sees only own practice');
select pg_temp.expect_denied($$update public.practice_attempts set score = 100, answered_at = now()$$, 'cannot change a practice score');
select pg_temp.expect_denied($$insert into public.practice_attempts (user_id, request_id, topic, difficulty, prompt) values ('00000000-0000-0000-0000-00000000000a', gen_random_uuid(), 'OS', 'rigorous', 'Q')$$, 'cannot invent practice');
insert into public.profiles (user_id, full_name) values ('00000000-0000-0000-0000-00000000000a', 'Alice');
select pg_temp.expect((select full_name from public.profiles) = 'Alice', 'can create own profile');
select pg_temp.expect_denied($$insert into public.profiles (user_id) values (gen_random_uuid())$$, 'cannot create a profile for someone else');
select pg_temp.expect_denied($$update public.profiles set user_id = '00000000-0000-0000-0000-00000000000b'$$, 'cannot hand a profile to someone else');
select pg_temp.expect_denied($$update public.session_evaluations set overall_score = 100$$, 'cannot change a score');
select pg_temp.expect_denied($$insert into public.session_evaluations values ('10000000-0000-0000-0000-00000000000a','00000000-0000-0000-0000-00000000000a',100,'','{}','{}','x')$$, 'cannot insert a score');
select pg_temp.expect_denied($$update public.rubric_scores set score = 100$$, 'cannot change a rubric score');
select pg_temp.expect_denied($$update public.interview_sessions set status = 'evaluated'$$, 'cannot change session status');
select pg_temp.expect_denied($$insert into public.session_answers values ('20000000-0000-0000-0000-00000000000a')$$, 'cannot write answers directly');
select pg_temp.expect_denied($$select * from public.ai_usage$$, 'cannot read usage counters');
select pg_temp.expect_denied($$select public.consume_ai_quota('00000000-0000-0000-0000-00000000000b', 1)$$, 'cannot spend quota directly');
select pg_temp.expect_denied($$select public.save_evaluation('10000000-0000-0000-0000-00000000000a','00000000-0000-0000-0000-00000000000a','{}')$$, 'cannot call save_evaluation');

insert into storage.objects (bucket_id, name) values ('resumes', '00000000-0000-0000-0000-00000000000a/cv.pdf');
select pg_temp.expect_denied($$insert into storage.objects (bucket_id, name) values ('resumes', '00000000-0000-0000-0000-00000000000b/cv.pdf')$$, 'cannot upload into another folder');
delete from public.interview_sessions where id = '10000000-0000-0000-0000-00000000000b';

set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
select pg_temp.expect((select count(*) from storage.objects) = 0, 'cannot list another user''s files');
select pg_temp.expect((select count(*) from public.interview_sessions) = 1, 'another user cannot delete my session');

-- Signed out ---------------------------------------------------------------
set local role anon;
set local request.jwt.claim.sub = '';
select pg_temp.expect_denied($$select * from public.interview_sessions$$, 'signed-out users cannot read sessions');
select pg_temp.expect_denied($$select * from public.profiles$$, 'signed-out users cannot read profiles');
select pg_temp.expect_denied($$select * from public.practice_attempts$$, 'signed-out users cannot read practice');

-- Deletion -----------------------------------------------------------------
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
delete from public.interview_sessions;
reset role;
select pg_temp.expect((select count(*) from public.session_evaluations where user_id = '00000000-0000-0000-0000-00000000000a') = 0, 'deleting a session deletes its evaluation');
select pg_temp.expect((select count(*) from public.session_answers where user_id = '00000000-0000-0000-0000-00000000000a') = 0, 'deleting a session deletes its answers');
delete from auth.users where id = '00000000-0000-0000-0000-00000000000b';
select pg_temp.expect((select count(*) from public.profiles where full_name = 'Bob') + (select count(*) from public.interview_sessions) = 0, 'deleting an account deletes all of its data');
rollback;
