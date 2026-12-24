import { ApiError } from "./types.ts";

const MAX_FILES = 14;
const MAX_FILE_BYTES = 40_000;
const MAX_FILE_CHARS = 9_000;
const MAX_LISTED_PATHS = 600;

export interface RepositorySource {
  owner: string;
  name: string;
  branch: string;
  commit: string;
  paths: string[];
  files: { path: string; content: string }[];
}

export function parseRepositoryUrl(input: unknown): { owner: string; name: string } {
  const text = typeof input === "string" ? input.trim() : "";
  const match = text.match(
    /^(?:https?:\/\/)?(?:www\.)?github\.com\/([A-Za-z0-9](?:[A-Za-z0-9-]{0,38}))\/([A-Za-z0-9._-]{1,100}?)(?:\.git)?(?:[\/?#].*)?$/,
  );
  if (!match || match[2] === "." || match[2] === "..") {
    throw new ApiError(400, "invalid_repository", "Enter a link like https://github.com/owner/project.");
  }
  return { owner: match[1], name: match[2] };
}

const SKIP =
  /(^|\/)(node_modules|vendor|dist|build|\.git|\.idea|Pods|__pycache__|coverage|generated)\/|(\.lock|lock\.json|\.min\.\w+|\.g\.dart|\.freezed\.dart|\.map|\.svg)$|(^|\/)\.env/i;
const MANIFEST =
  /(^|\/)(package\.json|pubspec\.yaml|requirements\.txt|pyproject\.toml|go\.mod|Cargo\.toml|pom\.xml|build\.gradle(\.kts)?|Dockerfile|docker-compose\.ya?ml|schema\.prisma|composer\.json|Gemfile)$/i;
const SOURCE =
  /\.(dart|ts|tsx|js|jsx|py|go|rs|java|kt|swift|c|cc|cpp|h|cs|rb|php|sql|scala|vue|svelte)$/i;
const ENTRY = /(^|\/)(main|index|app|server|routes?|router|models?|schema|api|service|controller)\w*\.\w+$/i;

export function chooseFiles(entries: { path: string; size: number }[]): string[] {
  const rank = (path: string): number => {
    if (/^readme(\.\w+)?$/i.test(path)) return 0;
    if (MANIFEST.test(path)) return 1 + path.split("/").length;
    if (/(^|\/)(tests?|__tests__|spec)\//i.test(path)) return 40;
    if (ENTRY.test(path)) return 10 + path.split("/").length;
    return 25 + path.split("/").length;
  };
  return entries
    .filter((e) => e.size > 0 && e.size <= MAX_FILE_BYTES && !SKIP.test(e.path))
    .filter((e) => /^readme(\.\w+)?$/i.test(e.path) || MANIFEST.test(e.path) || SOURCE.test(e.path))
    .sort((a, b) => rank(a.path) - rank(b.path) || b.size - a.size || a.path.localeCompare(b.path))
    .slice(0, MAX_FILES)
    .map((e) => e.path);
}

export async function readRepository(
  owner: string,
  name: string,
  token: string | undefined,
  fetcher: typeof fetch = fetch,
): Promise<RepositorySource> {
  const get = async (path: string, accept = "application/vnd.github+json") => {
    let response: Response;
    try {
      response = await fetcher(`https://api.github.com/repos/${owner}/${name}${path}`, {
        headers: {
          Accept: accept,
          "User-Agent": "voxora",
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
        signal: AbortSignal.timeout(15_000),
      });
    } catch {
      throw new ApiError(504, "github_unreachable", "GitHub did not respond. Try again.", true);
    }
    if (response.ok) return response;
    await response.body?.cancel();
    if (response.status === 403 || response.status === 429) {
      throw new ApiError(429, "github_busy", "GitHub's request limit was reached. Try again later.", true);
    }
    if (response.status === 404) {
      throw new ApiError(404, "repository_not_found", "That repository was not found. Only public repositories can be analysed.");
    }
    if (response.status === 409) {
      throw new ApiError(422, "repository_empty", "That repository has no files yet.");
    }
    throw new ApiError(502, "github_failed", "GitHub could not be read. Try again.", true);
  };

  const info = await (await get("")).json();
  // A server token could otherwise expose a private repository it can read.
  if (info.private) {
    throw new ApiError(404, "repository_not_found", "That repository was not found. Only public repositories can be analysed.");
  }
  const branch = String(info.default_branch);
  const tree = await (await get(`/git/trees/${encodeURIComponent(branch)}?recursive=1`)).json();
  const blobs: { path: string; size: number }[] = (tree.tree ?? [])
    .filter((e: { type: string }) => e.type === "blob")
    .map((e: { path: string; size?: number }) => ({ path: e.path, size: e.size ?? 0 }));
  const chosen = chooseFiles(blobs);
  if (chosen.length === 0) {
    throw new ApiError(422, "repository_unreadable", "No readable source files were found in that repository.");
  }
  const files = await Promise.all(chosen.map(async (path) => {
    const encoded = path.split("/").map(encodeURIComponent).join("/");
    const response = await get(
      `/contents/${encoded}?ref=${encodeURIComponent(branch)}`,
      "application/vnd.github.raw+json",
    );
    return { path, content: (await response.text()).slice(0, MAX_FILE_CHARS) };
  }));
  return {
    owner,
    name,
    branch,
    commit: String(tree.sha ?? ""),
    paths: blobs.map((b) => b.path).filter((p) => !SKIP.test(p)).slice(0, MAX_LISTED_PATHS),
    files,
  };
}
