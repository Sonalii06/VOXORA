export type Mode = "viva" | "technical" | "placement" | "projectDefence";
export type Difficulty = "foundational" | "intermediate" | "rigorous";
export type InputMode = "voice" | "text" | "skipped";
export type SessionStatus =
  | "in_progress"
  | "awaiting_evaluation"
  | "evaluated"
  | "abandoned";

export interface Session {
  id: string;
  user_id: string;
  request_id: string;
  mode: Mode;
  topic: string;
  difficulty: Difficulty;
  target_questions: number;
  target_minutes: number;
  follow_up_probing: boolean;
  pressure_mode: boolean;
  allow_hints: boolean;
  resume_id: string | null;
  repository_id: string | null;
  status: SessionStatus;
  started_at: string;
  completed_at: string | null;
  duration_seconds: number;
}

export type NewSession = Omit<
  Session,
  "id" | "status" | "started_at" | "completed_at" | "duration_seconds"
>;

export interface Question {
  id: string;
  session_id: string;
  position: number;
  kind: "primary" | "follow_up";
  prompt: string;
  hint: string;
}

export interface Answer {
  question_id: string;
  answer: string;
  input_mode: InputMode;
  duration_ms: number;
}

export interface Project {
  title: string;
  stack: string;
  summary: string;
}

export interface Education {
  institution: string;
  qualification: string;
  period: string;
}

export interface Experience {
  organisation: string;
  role: string;
  period: string;
  summary: string;
}

export interface Resume {
  id: string;
  file_name: string;
  storage_path: string;
  file_size_bytes: number;
  role_target: string;
  status: "processing" | "ready" | "failed";
  summary: string;
  skills: string[];
  projects: Project[];
  education: Education[];
  experience: Experience[];
  error_code: string | null;
  created_at: string;
}

export interface Repository {
  id: string;
  owner: string;
  name: string;
  url: string;
  default_branch: string;
  commit_sha: string;
  summary: string;
  stack: string[];
  components: { path: string; purpose: string }[];
  talking_points: string[];
  files_read: string[];
  created_at: string;
}

export interface Evaluation {
  overall_score: number;
  summary: string;
  strengths: string[];
  improvements: string[];
  model: string;
  rubric: { dimension: string; score: number; rationale: string }[];
  answers: {
    question_id: string;
    score: number;
    feedback: string;
    stronger_answer: string;
    missing_concepts: string[];
  }[];
}

/** One practice question; the marking fields are empty until it is answered. */
export interface PracticeAttempt {
  id: string;
  user_id: string;
  request_id: string;
  topic: string;
  difficulty: Difficulty;
  prompt: string;
  hint: string;
  answer: string;
  score: number | null;
  feedback: string;
  stronger_answer: string;
  missing_concepts: string[];
  created_at: string;
  answered_at: string | null;
}

export type PracticeMarking = Pick<
  PracticeAttempt,
  "score" | "feedback" | "stronger_answer" | "missing_concepts"
>;

/** Persistence used by the handlers. Every method is scoped to one user. */
export interface Store {
  consumeQuota(userId: string, limit: number): Promise<boolean>;
  /** Returns the existing session when the request id was already used. */
  createSession(session: NewSession): Promise<Session>;
  getSession(userId: string, id: string): Promise<Session | null>;
  updateSession(
    userId: string,
    id: string,
    changes: Partial<Pick<Session, "status" | "completed_at" | "duration_seconds">>,
  ): Promise<void>;
  listQuestions(sessionId: string): Promise<Question[]>;
  listAnswers(sessionId: string): Promise<Answer[]>;
  /** Does nothing when the slot is already taken. */
  addQuestion(userId: string, question: Omit<Question, "id">): Promise<void>;
  /** Does nothing when the question was already answered. */
  addAnswer(userId: string, sessionId: string, answer: Answer): Promise<void>;
  saveEvaluation(userId: string, sessionId: string, value: Evaluation): Promise<void>;
  getResume(userId: string, id: string): Promise<Resume | null>;
  saveResume(
    userId: string,
    resume: Omit<Resume, "id" | "created_at">,
  ): Promise<Resume>;
  deleteResume(userId: string, resume: Resume): Promise<void>;
  downloadResume(path: string): Promise<Uint8Array | null>;
  removeFile(path: string): Promise<void>;
  getRepository(userId: string, id: string): Promise<Repository | null>;
  saveRepository(
    userId: string,
    repository: Omit<Repository, "id" | "created_at">,
  ): Promise<Repository>;
  findPractice(userId: string, requestId: string): Promise<PracticeAttempt | null>;
  getPractice(userId: string, id: string): Promise<PracticeAttempt | null>;
  /** Newest first. */
  recentPracticePrompts(userId: string, topic: string): Promise<string[]>;
  /** Returns the existing attempt when the request id was already used. */
  addPractice(
    attempt: Pick<
      PracticeAttempt,
      "user_id" | "request_id" | "topic" | "difficulty" | "prompt" | "hint"
    >,
  ): Promise<PracticeAttempt>;
  /** Does nothing when the attempt was already marked. */
  markPractice(
    userId: string,
    id: string,
    result: PracticeMarking & { answer: string; answered_at: string },
  ): Promise<void>;
  deleteAccount(userId: string): Promise<void>;
}

export type JsonSchema = Record<string, unknown>;

export interface AiRequest {
  system: string;
  prompt: string;
  schema: JsonSchema;
  pdf?: Uint8Array;
}

/** Replaceable AI boundary; Gemini is the current implementation. */
export interface AiProvider {
  readonly model: string;
  generateJson(request: AiRequest): Promise<unknown>;
}

export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message: string,
    readonly retryable = false,
  ) {
    super(message);
  }
}
