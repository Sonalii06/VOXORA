import { docxText } from "./docx.ts";
import { parseRepositoryUrl, readRepository, type RepositorySource } from "./github.ts";
import {
  evaluationRequest,
  markingRequest,
  practiceQuestionRequest,
  questionRequest,
  repositoryRequest,
  resumeRequest,
} from "./prompts.ts";
import {
  type AiProvider,
  type AiRequest,
  type Answer,
  ApiError,
  type InputMode,
  type Session,
  type Store,
} from "./types.ts";
import {
  asObject,
  cleanText,
  invalidAi,
  parseEvaluation,
  parseMarking,
  parseQuestion,
  parseRepository,
  parseResume,
} from "./validate.ts";

export interface Deps {
  userId: string;
  store: Store;
  ai: AiProvider;
  dailyLimit: number;
  now: () => Date;
  readRepository: (owner: string, name: string) => Promise<RepositorySource>;
}

type Body = Record<string, unknown>;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const badRequest = (message: string) => new ApiError(400, "invalid_request", message);

function uuid(body: Body, key: string): string {
  const value = body[key];
  if (typeof value !== "string" || !UUID.test(value)) throw badRequest(`${key} is not valid`);
  return value;
}

const optionalUuid = (body: Body, key: string) => body[key] == null ? null : uuid(body, key);

function oneOf<T extends string>(body: Body, key: string, options: readonly T[]): T {
  if (!options.includes(body[key] as T)) throw badRequest(`${key} is not valid`);
  return body[key] as T;
}

function integer(body: Body, key: string, min: number, max: number): number {
  const value = body[key];
  if (typeof value !== "number" || !Number.isInteger(value) || value < min || value > max) {
    throw badRequest(`${key} is not valid`);
  }
  return value;
}

/** Runs an AI request within the user's daily quota, retrying one bad reply. */
async function ask<T>(deps: Deps, request: AiRequest, parse: (value: unknown) => T): Promise<T> {
  for (let attempt = 1;; attempt++) {
    if (!await deps.store.consumeQuota(deps.userId, deps.dailyLimit)) {
      throw new ApiError(429, "daily_limit", "You have reached today's AI limit. Try again tomorrow.");
    }
    try {
      return parse(await deps.ai.generateJson(request));
    } catch (error) {
      if (attempt === 2 || !(error instanceof ApiError) || error.code !== "ai_invalid") throw error;
    }
  }
}

async function ownSession(deps: Deps, id: string): Promise<Session> {
  const session = await deps.store.getSession(deps.userId, id);
  if (!session) throw new ApiError(404, "session_not_found", "That interview was not found.");
  return session;
}

async function describe(deps: Deps, session: Session) {
  const [questions, answers] = await Promise.all([
    deps.store.listQuestions(session.id),
    deps.store.listAnswers(session.id),
  ]);
  const answered = new Set(answers.map((a) => a.question_id));
  const current = questions.find((q) => !answered.has(q.id)) ?? null;
  return {
    session,
    questions,
    answers,
    current_question_id: session.status === "in_progress" ? current?.id ?? null : null,
    is_last: questions.length >= session.target_questions,
  };
}

/** Makes sure an unfinished session has a question waiting to be answered. */
async function advance(deps: Deps, session: Session) {
  const state = await describe(deps, session);
  if (
    session.status !== "in_progress" || state.current_question_id !== null ||
    state.questions.length >= session.target_questions
  ) return state;

  const [resume, repository] = await Promise.all([
    session.resume_id ? deps.store.getResume(deps.userId, session.resume_id) : null,
    session.repository_id
      ? deps.store.getRepository(deps.userId, session.repository_id)
      : null,
  ]);
  const next = await ask(
    deps,
    questionRequest(
      session,
      state.questions,
      state.answers,
      resume?.status === "ready" ? resume : null,
      repository,
    ),
    parseQuestion,
  );
  await deps.store.addQuestion(deps.userId, {
    session_id: session.id,
    position: state.questions.length + 1,
    ...next,
    kind: state.questions.length === 0 ? "primary" : next.kind,
  });
  return describe(deps, session);
}

async function startSession(deps: Deps, body: Body) {
  const topic = cleanText(body.topic, 120);
  if (!topic) throw badRequest("topic is required");
  const resumeId = optionalUuid(body, "resume_id");
  const repositoryId = optionalUuid(body, "repository_id");
  // The service role bypasses row security, so ownership is checked here.
  if (resumeId && !await deps.store.getResume(deps.userId, resumeId)) {
    throw new ApiError(404, "resume_not_found", "That resume was not found.");
  }
  if (repositoryId && !await deps.store.getRepository(deps.userId, repositoryId)) {
    throw new ApiError(404, "repository_not_found", "That repository analysis was not found.");
  }
  const session = await deps.store.createSession({
    user_id: deps.userId,
    request_id: uuid(body, "request_id"),
    mode: oneOf(body, "mode", ["viva", "technical", "placement", "projectDefence"]),
    topic,
    difficulty: oneOf(body, "difficulty", ["foundational", "intermediate", "rigorous"]),
    target_questions: integer(body, "target_questions", 1, 15),
    target_minutes: integer(body, "target_minutes", 1, 120),
    follow_up_probing: body.follow_up_probing === true,
    pressure_mode: body.pressure_mode === true,
    allow_hints: body.allow_hints === true,
    resume_id: resumeId,
    repository_id: repositoryId,
  });
  return advance(deps, session);
}

async function submitAnswer(deps: Deps, body: Body) {
  const session = await ownSession(deps, uuid(body, "session_id"));
  if (session.status !== "in_progress") {
    throw new ApiError(409, "session_closed", "This interview has already finished.");
  }
  const questionId = uuid(body, "question_id");
  const questions = await deps.store.listQuestions(session.id);
  if (!questions.some((q) => q.id === questionId)) {
    throw new ApiError(404, "question_not_found", "That question is not part of this interview.");
  }
  const inputMode = oneOf<InputMode>(body, "input_mode", ["voice", "text", "skipped"]);
  const text = inputMode === "skipped" ? "" : cleanText(body.answer, 8000);
  if (inputMode !== "skipped" && !text) {
    throw new ApiError(400, "empty_answer", "No answer was captured. Try again or skip the question.");
  }
  const answer: Answer = {
    question_id: questionId,
    answer: text,
    input_mode: inputMode,
    duration_ms: integer(body, "duration_ms", 0, 7_200_000),
  };
  // Saved before asking the AI, so an AI failure never loses an answer.
  await deps.store.addAnswer(deps.userId, session.id, answer);
  return advance(deps, session);
}

async function finishSession(deps: Deps, body: Body) {
  let session = await ownSession(deps, uuid(body, "session_id"));
  if (session.status === "evaluated" || session.status === "abandoned") {
    return describe(deps, session);
  }
  const [questions, answers] = await Promise.all([
    deps.store.listQuestions(session.id),
    deps.store.listAnswers(session.id),
  ]);
  const hasAnswers = answers.some((a) => a.input_mode !== "skipped");
  if (session.status === "in_progress") {
    await deps.store.updateSession(deps.userId, session.id, {
      status: hasAnswers ? "awaiting_evaluation" : "abandoned",
      completed_at: deps.now().toISOString(),
      duration_seconds: integer(body, "duration_seconds", 0, 86_400),
    });
    session = await ownSession(deps, session.id);
  }
  if (hasAnswers) {
    const evaluation = await ask(
      deps,
      evaluationRequest(session, questions, answers),
      (value) => parseEvaluation(value, questions, answers, deps.ai.model),
    );
    await deps.store.saveEvaluation(deps.userId, session.id, evaluation);
  }
  return describe(deps, await ownSession(deps, session.id));
}

async function abandonSession(deps: Deps, body: Body) {
  const session = await ownSession(deps, uuid(body, "session_id"));
  if (session.status === "in_progress") {
    await deps.store.updateSession(deps.userId, session.id, {
      status: "abandoned",
      completed_at: deps.now().toISOString(),
    });
  }
  return { ok: true };
}

async function analyzeResume(deps: Deps, body: Body) {
  const path = cleanText(body.storage_path, 400);
  if (!path.startsWith(`${deps.userId}/`) || path.includes("..")) {
    throw new ApiError(403, "forbidden", "That file does not belong to you.");
  }
  const file = await deps.store.downloadResume(path);
  if (!file) throw new ApiError(404, "file_not_found", "The upload was not found. Upload it again.");
  const reject = async (code: string, message: string) => {
    await deps.store.removeFile(path);
    return new ApiError(422, code, message);
  };
  if (file.length > 5_242_880) {
    throw await reject("file_too_large", "Resumes must be 5 MB or smaller.");
  }
  // Decided by the file's contents, never by its name or declared type.
  const isPdf = new TextDecoder().decode(file.subarray(0, 5)) === "%PDF-";
  const text = isPdf ? null : docxText(file);
  if (!isPdf && !text) {
    throw await reject("unsupported_file", "That file is not a readable PDF or Word document.");
  }
  let parsed;
  try {
    parsed = await ask(
      deps,
      resumeRequest(text ? { text } : { pdf: file }),
      parseResume,
    );
  } catch (error) {
    // The client uploads again on retry, so do not leave an orphaned file.
    await deps.store.removeFile(path);
    throw error;
  }
  if (!parsed.isResume) {
    throw await reject("not_a_resume", "That document does not look like a resume.");
  }
  if (!parsed.skills.length && !parsed.projects.length && !parsed.experience.length) {
    throw await reject("nothing_found", "Nothing useful could be read from that resume.");
  }
  return {
    resume: await deps.store.saveResume(deps.userId, {
      file_name: cleanText(body.file_name, 200) || "Resume.pdf",
      storage_path: path,
      file_size_bytes: file.length,
      role_target: cleanText(body.role_target, 100),
      status: "ready",
      summary: parsed.summary,
      skills: parsed.skills,
      projects: parsed.projects,
      education: parsed.education,
      experience: parsed.experience,
      error_code: null,
    }),
  };
}

async function deleteResume(deps: Deps, body: Body) {
  const resume = await deps.store.getResume(deps.userId, uuid(body, "resume_id"));
  if (resume) await deps.store.deleteResume(deps.userId, resume);
  return { ok: true };
}

async function analyzeRepository(deps: Deps, body: Body) {
  const { owner, name } = parseRepositoryUrl(body.url);
  const source = await deps.readRepository(owner, name);
  const parsed = await ask(
    deps,
    repositoryRequest(`${owner}/${name}`, source.paths, source.files),
    (value) => parseRepository(value, source.paths),
  );
  if (parsed.talking_points.length === 0) throw invalidAi();
  return {
    repository: await deps.store.saveRepository(deps.userId, {
      owner,
      name,
      url: `https://github.com/${owner}/${name}`,
      default_branch: source.branch,
      commit_sha: source.commit,
      files_read: source.files.map((f) => f.path),
      ...parsed,
    }),
  };
}

/** Sets the next question, or repeats an earlier one with `retry_of`. */
async function startPractice(deps: Deps, body: Body) {
  const requestId = uuid(body, "request_id");
  const existing = await deps.store.findPractice(deps.userId, requestId);
  if (existing) return { attempt: existing };

  const retryOf = optionalUuid(body, "retry_of");
  if (retryOf) {
    const earlier = await deps.store.getPractice(deps.userId, retryOf);
    if (!earlier) throw new ApiError(404, "question_not_found", "That question was not found.");
    const { topic, difficulty, prompt, hint } = earlier;
    return {
      attempt: await deps.store.addPractice({
        user_id: deps.userId,
        request_id: requestId,
        topic,
        difficulty,
        prompt,
        hint,
      }),
    };
  }

  const topic = cleanText(body.topic, 120);
  if (!topic) throw badRequest("topic is required");
  const difficulty = oneOf(body, "difficulty", ["foundational", "intermediate", "rigorous"]);
  const question = await ask(
    deps,
    practiceQuestionRequest(
      topic,
      difficulty,
      await deps.store.recentPracticePrompts(deps.userId, topic),
    ),
    parseQuestion,
  );
  return {
    attempt: await deps.store.addPractice({
      user_id: deps.userId,
      request_id: requestId,
      topic,
      difficulty,
      prompt: question.prompt,
      hint: question.hint,
    }),
  };
}

async function answerPractice(deps: Deps, body: Body) {
  const id = uuid(body, "attempt_id");
  const attempt = await deps.store.getPractice(deps.userId, id);
  if (!attempt) throw new ApiError(404, "question_not_found", "That question was not found.");
  if (attempt.answered_at) return { attempt };
  const answer = cleanText(body.answer, 8000);
  if (!answer) throw new ApiError(400, "empty_answer", "Say or type an answer first.");
  const marking = await ask(
    deps,
    markingRequest(attempt.topic, attempt.prompt, answer),
    parseMarking,
  );
  await deps.store.markPractice(deps.userId, id, {
    ...marking,
    answer,
    answered_at: deps.now().toISOString(),
  });
  return { attempt: await deps.store.getPractice(deps.userId, id) };
}

async function deleteAccount(deps: Deps, body: Body) {
  if (body.confirm !== "DELETE") throw badRequest("confirm is required");
  await deps.store.deleteAccount(deps.userId);
  return { ok: true };
}

const ACTIONS: Record<string, (deps: Deps, body: Body) => Promise<unknown>> = {
  start_session: startSession,
  submit_answer: submitAnswer,
  // Loads an interrupted interview, generating its next question if needed.
  resume_session: async (deps, body) =>
    advance(deps, await ownSession(deps, uuid(body, "session_id"))),
  finish_session: finishSession,
  abandon_session: abandonSession,
  analyze_resume: analyzeResume,
  delete_resume: deleteResume,
  analyze_repository: analyzeRepository,
  start_practice: startPractice,
  answer_practice: answerPractice,
  delete_account: deleteAccount,
};

export function handle(deps: Deps, payload: unknown): Promise<unknown> {
  const body = asObject(payload);
  const action = typeof body.action === "string" && Object.hasOwn(ACTIONS, body.action)
    ? ACTIONS[body.action]
    : undefined;
  if (!action) throw badRequest("Unknown action");
  return action(deps, body);
}

export { readRepository };
