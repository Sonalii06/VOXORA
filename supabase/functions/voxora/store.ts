import type { SupabaseClient } from "npm:@supabase/supabase-js@2";
import type {
  Answer,
  Evaluation,
  NewSession,
  PracticeAttempt,
  PracticeMarking,
  Question,
  Repository,
  Resume,
  Session,
  Store,
} from "./types.ts";

const BUCKET = "resumes";

function check<T>(result: { data: T; error: { message: string } | null }): T {
  if (result.error) throw new Error(`database: ${result.error.message}`);
  return result.data;
}

/**
 * Store backed by Supabase with the service role. Row security does not apply
 * to that role, so every query filters by the authenticated user's id.
 */
export class SupabaseStore implements Store {
  constructor(private readonly db: SupabaseClient) {}

  async consumeQuota(userId: string, limit: number): Promise<boolean> {
    return check(await this.db.rpc("consume_ai_quota", { p_user: userId, p_limit: limit })) === true;
  }

  async createSession(session: NewSession): Promise<Session> {
    check(
      await this.db.from("interview_sessions")
        .upsert(session, { onConflict: "user_id,request_id", ignoreDuplicates: true }),
    );
    return check(
      await this.db.from("interview_sessions").select()
        .eq("user_id", session.user_id).eq("request_id", session.request_id).single(),
    ) as Session;
  }

  async getSession(userId: string, id: string): Promise<Session | null> {
    return check(
      await this.db.from("interview_sessions").select()
        .eq("user_id", userId).eq("id", id).maybeSingle(),
    ) as Session | null;
  }

  async updateSession(userId: string, id: string, changes: Partial<Session>): Promise<void> {
    check(
      await this.db.from("interview_sessions").update(changes)
        .eq("user_id", userId).eq("id", id),
    );
  }

  async listQuestions(sessionId: string): Promise<Question[]> {
    return check(
      await this.db.from("session_questions")
        .select("id, session_id, position, kind, prompt, hint")
        .eq("session_id", sessionId).order("position"),
    ) as Question[];
  }

  async listAnswers(sessionId: string): Promise<Answer[]> {
    return check(
      await this.db.from("session_answers")
        .select("question_id, answer, input_mode, duration_ms")
        .eq("session_id", sessionId),
    ) as Answer[];
  }

  async addQuestion(userId: string, question: Omit<Question, "id">): Promise<void> {
    check(
      await this.db.from("session_questions").upsert(
        { ...question, user_id: userId },
        { onConflict: "session_id,position", ignoreDuplicates: true },
      ),
    );
  }

  async addAnswer(userId: string, sessionId: string, answer: Answer): Promise<void> {
    check(
      await this.db.from("session_answers").upsert(
        { ...answer, session_id: sessionId, user_id: userId },
        { onConflict: "question_id", ignoreDuplicates: true },
      ),
    );
    check(
      await this.db.from("interview_sessions")
        .update({ last_activity_at: new Date().toISOString() })
        .eq("user_id", userId).eq("id", sessionId),
    );
  }

  async saveEvaluation(userId: string, sessionId: string, value: Evaluation): Promise<void> {
    check(
      await this.db.rpc("save_evaluation", {
        p_session: sessionId,
        p_user: userId,
        p_evaluation: value,
      }),
    );
  }

  async getResume(userId: string, id: string): Promise<Resume | null> {
    return check(
      await this.db.from("resumes").select().eq("user_id", userId).eq("id", id).maybeSingle(),
    ) as Resume | null;
  }

  async saveResume(userId: string, resume: Omit<Resume, "id" | "created_at">): Promise<Resume> {
    const saved = check(
      await this.db.from("resumes").insert({ ...resume, user_id: userId }).select().single(),
    ) as Resume;
    // Only the newest resume is kept, so replaced files do not linger.
    const old = check(
      await this.db.from("resumes").select().eq("user_id", userId).neq("id", saved.id),
    ) as Resume[];
    for (const previous of old) await this.deleteResume(userId, previous);
    return saved;
  }

  async deleteResume(userId: string, resume: Resume): Promise<void> {
    await this.removeFile(resume.storage_path);
    check(await this.db.from("resumes").delete().eq("user_id", userId).eq("id", resume.id));
  }

  async downloadResume(path: string): Promise<Uint8Array | null> {
    const { data, error } = await this.db.storage.from(BUCKET).download(path);
    if (error || !data) return null;
    return new Uint8Array(await data.arrayBuffer());
  }

  async removeFile(path: string): Promise<void> {
    check(await this.db.storage.from(BUCKET).remove([path]));
  }

  async getRepository(userId: string, id: string): Promise<Repository | null> {
    return check(
      await this.db.from("repository_analyses").select()
        .eq("user_id", userId).eq("id", id).maybeSingle(),
    ) as Repository | null;
  }

  async saveRepository(
    userId: string,
    repository: Omit<Repository, "id" | "created_at">,
  ): Promise<Repository> {
    return check(
      await this.db.from("repository_analyses")
        .insert({ ...repository, user_id: userId }).select().single(),
    ) as Repository;
  }

  async findPractice(userId: string, requestId: string): Promise<PracticeAttempt | null> {
    return check(
      await this.db.from("practice_attempts").select()
        .eq("user_id", userId).eq("request_id", requestId).maybeSingle(),
    ) as PracticeAttempt | null;
  }

  async getPractice(userId: string, id: string): Promise<PracticeAttempt | null> {
    return check(
      await this.db.from("practice_attempts").select()
        .eq("user_id", userId).eq("id", id).maybeSingle(),
    ) as PracticeAttempt | null;
  }

  async recentPracticePrompts(userId: string, topic: string): Promise<string[]> {
    const rows = check(
      await this.db.from("practice_attempts").select("prompt")
        .eq("user_id", userId).eq("topic", topic)
        .order("created_at", { ascending: false }).limit(20),
    ) as { prompt: string }[];
    return rows.map((row) => row.prompt);
  }

  async addPractice(
    attempt: Parameters<Store["addPractice"]>[0],
  ): Promise<PracticeAttempt> {
    check(
      await this.db.from("practice_attempts")
        .upsert(attempt, { onConflict: "user_id,request_id", ignoreDuplicates: true }),
    );
    return (await this.findPractice(attempt.user_id, attempt.request_id))!;
  }

  async markPractice(
    userId: string,
    id: string,
    result: PracticeMarking & { answer: string; answered_at: string },
  ): Promise<void> {
    check(
      await this.db.from("practice_attempts").update(result)
        .eq("user_id", userId).eq("id", id).is("answered_at", null),
    );
  }

  async deleteAccount(userId: string): Promise<void> {
    // Files first: once the user is gone nothing else would remove them.
    for (;;) {
      const files = check(await this.db.storage.from(BUCKET).list(userId, { limit: 100 })) ?? [];
      if (files.length === 0) break;
      check(await this.db.storage.from(BUCKET).remove(files.map((f) => `${userId}/${f.name}`)));
    }
    const { error } = await this.db.auth.admin.deleteUser(userId);
    if (error) throw new Error(`auth: ${error.message}`);
  }
}
