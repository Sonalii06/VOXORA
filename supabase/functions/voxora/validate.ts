import { RUBRIC } from "./prompts.ts";
import {
  type Answer,
  ApiError,
  type Education,
  type Evaluation,
  type Experience,
  type PracticeMarking,
  type Project,
  type Question,
} from "./types.ts";

type Json = Record<string, unknown>;

export const invalidAi = () =>
  new ApiError(502, "ai_invalid", "The AI service returned an incomplete reply. Try again.", true);

export const asObject = (value: unknown): Json =>
  value !== null && typeof value === "object" && !Array.isArray(value) ? value as Json : {};

const asArray = (value: unknown): unknown[] => Array.isArray(value) ? value : [];

export const cleanText = (value: unknown, max: number): string =>
  typeof value === "string" ? value.trim().slice(0, max) : "";

/** Trimmed, unique (ignoring case), and limited in length and count. */
export function cleanList(value: unknown, maxItems: number, maxLength: number): string[] {
  const seen = new Set<string>();
  const result: string[] = [];
  for (const item of asArray(value)) {
    const text = cleanText(item, maxLength);
    if (!text || seen.has(text.toLowerCase())) continue;
    seen.add(text.toLowerCase());
    result.push(text);
    if (result.length === maxItems) break;
  }
  return result;
}

const asScore = (value: unknown): number | null =>
  typeof value === "number" && Number.isFinite(value) && value >= 0 && value <= 100
    ? Math.round(value)
    : null;

export function parseQuestion(value: unknown) {
  const json = asObject(value);
  const prompt = cleanText(json.question, 2000);
  if (!prompt) throw invalidAi();
  return {
    prompt,
    kind: json.kind === "follow_up" ? "follow_up" as const : "primary" as const,
    hint: cleanText(json.hint, 400),
  };
}

/** Rejects anything that is not a complete rubric; never fills in a score. */
export function parseEvaluation(
  value: unknown,
  questions: Question[],
  answers: Answer[],
  model: string,
): Evaluation {
  const json = asObject(value);
  const scored = new Map<string, { score: number; rationale: string }>();
  for (const item of asArray(json.rubric).map(asObject)) {
    const score = asScore(item.score);
    const rationale = cleanText(item.rationale, 1000);
    const dimension = String(item.dimension);
    if (score !== null && rationale && !scored.has(dimension)) {
      scored.set(dimension, { score, rationale });
    }
  }
  const rubric = RUBRIC.map((dimension) => {
    const result = scored.get(dimension);
    if (!result) throw invalidAi();
    return { dimension, ...result };
  });
  const summary = cleanText(json.summary, 1500);
  if (!summary) throw invalidAi();

  const answered = new Set(
    answers.filter((a) => a.input_mode !== "skipped").map((a) => a.question_id),
  );
  const feedback = new Map<string, Evaluation["answers"][number]>();
  for (const item of asArray(json.answers).map(asObject)) {
    const question = questions.find((q) => q.position === item.number);
    const score = asScore(item.score);
    const text = cleanText(item.feedback, 2000);
    if (!question || !answered.has(question.id) || score === null || !text) continue;
    if (feedback.has(question.id)) continue;
    feedback.set(question.id, {
      question_id: question.id,
      score,
      feedback: text,
      stronger_answer: cleanText(item.stronger_answer, 3000),
      missing_concepts: cleanList(item.missing_concepts, 5, 120),
    });
  }

  return {
    overall_score: Math.round(rubric.reduce((sum, r) => sum + r.score, 0) / rubric.length),
    summary,
    strengths: cleanList(json.strengths, 4, 500),
    improvements: cleanList(json.improvements, 4, 500),
    model,
    rubric,
    answers: [...feedback.values()],
  };
}

export function parseMarking(value: unknown): PracticeMarking {
  const json = asObject(value);
  const score = asScore(json.score);
  const feedback = cleanText(json.feedback, 2000);
  if (score === null || !feedback) throw invalidAi();
  return {
    score,
    feedback,
    stronger_answer: cleanText(json.stronger_answer, 3000),
    missing_concepts: cleanList(json.missing_concepts, 5, 120),
  };
}

export function parseResume(value: unknown) {
  const json = asObject(value);
  if (typeof json.is_resume !== "boolean") throw invalidAi();
  const projects: Project[] = asArray(json.projects).map(asObject).flatMap((p) => {
    const title = cleanText(p.title, 120);
    return title
      ? [{ title, stack: cleanText(p.stack, 200), summary: cleanText(p.summary, 600) }]
      : [];
  }).slice(0, 8);
  const education: Education[] = asArray(json.education).map(asObject).flatMap((e) => {
    const institution = cleanText(e.institution, 160);
    return institution
      ? [{
        institution,
        qualification: cleanText(e.qualification, 160),
        period: cleanText(e.period, 60),
      }]
      : [];
  }).slice(0, 6);
  const experience: Experience[] = asArray(json.experience).map(asObject).flatMap((e) => {
    const organisation = cleanText(e.organisation, 160);
    return organisation
      ? [{
        organisation,
        role: cleanText(e.role, 120),
        period: cleanText(e.period, 60),
        summary: cleanText(e.summary, 600),
      }]
      : [];
  }).slice(0, 8);
  return {
    isResume: json.is_resume,
    summary: cleanText(json.summary, 1000),
    skills: cleanList(json.skills, 40, 60),
    projects,
    education,
    experience,
  };
}

export function parseRepository(value: unknown, paths: string[]) {
  const json = asObject(value);
  const summary = cleanText(json.summary, 1500);
  if (!summary) throw invalidAi();
  // Directories count, but a path that is not in the repository is dropped.
  const exists = (path: string) =>
    paths.some((p) => p === path || p.startsWith(path.replace(/\/*$/, "/")));
  return {
    summary,
    stack: cleanList(json.stack, 15, 60),
    components: asArray(json.components).map(asObject).flatMap((c) => {
      const path = cleanText(c.path, 300);
      const purpose = cleanText(c.purpose, 500);
      return path && purpose && exists(path) ? [{ path, purpose }] : [];
    }).slice(0, 8),
    talking_points: cleanList(json.talking_points, 8, 400),
  };
}
