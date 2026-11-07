import type { ChapterWire, MangaWire, PageRefWire, Quality } from "../types";
import type { SourceAdapter } from "./base";

interface Env {
  USER_AGENT: string;
}

// ─── MangaDex response shapes (loosely typed) ──────────────────────
// The real API is huge; we only type what we read.

interface MdRelationship {
  id: string;
  type: string;
  attributes?: Record<string, unknown>;
}

interface MdMangaItem {
  id: string;
  attributes: {
    title: Record<string, string>;
    description: Record<string, string>;
    status: string;
  };
  relationships?: MdRelationship[];
}

// ─── Fallback cover for the rare manga missing a cover file ────────
// (Client should still be robust to this; it's a safety net, not the
// normal path. MangaDex has a cover for almost every title.)
const PLACEHOLDER_COVER = "https://placehold.co/256x384?text=No+Cover";

// ─── Localized-field helpers ───────────────────────────────────────

function pickLocalized(
  obj: Record<string, string> | undefined,
): string | undefined {
  if (!obj || Object.keys(obj).length === 0) return undefined;
  if (obj["en"]) return obj["en"];
  return obj[Object.keys(obj)[0]];
}

function pickAuthorName(
  rels: MdRelationship[] | undefined,
): string | undefined {
  const rel = rels?.find((r) => r.type === "author");
  const name = rel?.attributes?.["name"];
  return typeof name === "string" ? name : undefined;
}

function pickCoverFileName(
  rels: MdRelationship[] | undefined,
): string | undefined {
  const rel = rels?.find((r) => r.type === "cover_art");
  const fileName = rel?.attributes?.["fileName"];
  return typeof fileName === "string" ? fileName : undefined;
}

// ─── The adapter ───────────────────────────────────────────────────

export class MangaDexAdapter implements SourceAdapter {
  readonly sourceId = "mangadex";

  constructor(private readonly env: Env) {}

  private async apiFetch(path: string): Promise<Response> {
    return fetch(`https://api.mangadex.org${path}`, {
      headers: { "User-Agent": this.env.USER_AGENT },
    });
  }

  /** Map one MangaDex manga item → our MangaWire shape. */
  private mapManga(item: MdMangaItem): MangaWire {
    const coverFile = pickCoverFileName(item.relationships);
    const coverUrl = coverFile
      ? `https://uploads.mangadex.org/covers/${item.id}/${coverFile}.256.jpg`
      : PLACEHOLDER_COVER;

    return {
      sourceId: this.sourceId,
      mangaId: item.id,
      title: pickLocalized(item.attributes.title) ?? "Untitled",
      coverUrl,
      author: pickAuthorName(item.relationships),
      status: item.attributes.status,
      description: pickLocalized(item.attributes.description),
    };
  }

  // ═══════════════════════════════════════════════════════════════
  // search — Step 5.3
  // ═══════════════════════════════════════════════════════════════
  async search(query: string): Promise<MangaWire[]> {
    const trimmed = query.trim();

    const params = new URLSearchParams();
    params.set("limit", "20");
    params.append("includes[]", "cover_art");
    params.append("includes[]", "author");
    // Content filter — mainstream manga only. Library-specific adult
    // content is excluded by default.
    params.append("contentRating[]", "safe");
    params.append("contentRating[]", "suggestive");

    if (trimmed.length === 0) {
      // Empty query → trending. Sorted by follows (most popular first).
      params.set("order[followedCount]", "desc");
    } else {
      params.set("title", trimmed);
      params.set("order[relevance]", "desc");
    }

    const res = await this.apiFetch(`/manga?${params.toString()}`);
    if (!res.ok) {
      throw new Error(
        `MangaDex search failed: ${res.status} ${res.statusText}`,
      );
    }
    const body = (await res.json()) as { data: MdMangaItem[] };
    return body.data.map((item) => this.mapManga(item));
  }

  // ═══════════════════════════════════════════════════════════════
  // getMangaInfo — single manga by ID
  // ═══════════════════════════════════════════════════════════════
  async getMangaInfo(mangaId: string): Promise<MangaWire> {
    const params = new URLSearchParams();
    params.append("includes[]", "cover_art");
    params.append("includes[]", "author");

    const res = await this.apiFetch(`/manga/${mangaId}?${params.toString()}`);
    if (!res.ok) {
      throw new Error(
        `MangaDex getMangaInfo failed: ${res.status} ${res.statusText}`,
      );
    }
    const body = (await res.json()) as { data: MdMangaItem };
    return this.mapManga(body.data);
  }

  // ═══════════════════════════════════════════════════════════════
  // getChapterList — all chapters of a manga
  // ═══════════════════════════════════════════════════════════════
  async getChapterList(mangaId: string): Promise<ChapterWire[]> {
    // The /feed endpoint returns chapters (the /manga/:id endpoint only
    // returns aggregate counts). limit=500 is the API max per page — for
    // long-running series we'd paginate, but 500 covers most.
    // Languages: "en" first; we could fan out to all languages but that
    // balloons the response. For learning scope: English only.
    const params = new URLSearchParams();
    params.set("limit", "500");
    params.append("translatedLanguage[]", "en");
    params.append("order[chapter]", "asc");
    params.append("contentRating[]", "safe");
    params.append("contentRating[]", "suggestive");

    const res = await this.apiFetch(
      `/manga/${mangaId}/feed?${params.toString()}`,
    );
    if (!res.ok) {
      throw new Error(
        `MangaDex getChapterList failed: ${res.status} ${res.statusText}`,
      );
    }

    const body = (await res.json()) as {
      data: Array<{
        id: string;
        attributes: {
          chapter: string | null;
          title: string | null;
          pages: number;
          publishAt: string;
        };
      }>;
    };

    // Filter out external chapters — they have no pages on MangaDex servers.
    // (MangaDex has "external" chapters that link to official sites; our
    // reader can't serve them.)
    const usable = body.data.filter((c) => c.attributes.pages > 0);

    const chapters: ChapterWire[] = usable.map((c) => ({
      chapterId: c.id,
      // chapter number can be "" or null — fall back to the volume or "?"
      number: c.attributes.chapter || "?",
      title: c.attributes.title ?? undefined,
      pageCount: c.attributes.pages,
      publishedAt: c.attributes.publishAt,
    }));

    // Sort numerically — MangaDex returns in publication order, which
    // puts "10" before "2" as strings. Parse as double; non-numeric
    // (oneshots, extras) go to the end.
    chapters.sort((a, b) => {
      const an = parseFloat(a.number);
      const bn = parseFloat(b.number);
      if (isNaN(an) && isNaN(bn)) return 0;
      if (isNaN(an)) return 1;
      if (isNaN(bn)) return -1;
            return an - bn;
    });

    return chapters;
  }

  // ═══════════════════════════════════════════════════════════════
  // getPageUrls — already implemented in 5.1
  // ═══════════════════════════════════════════════════════════════
  async getPageUrls(
    chapterId: string,
    quality: Quality,
  ): Promise<PageRefWire[]> {
    const res = await this.apiFetch(`/at-home/server/${chapterId}`);
    if (!res.ok) {
      throw new Error(
        `MangaDex at-home failed: ${res.status} ${res.statusText}`,
      );
    }

    const data = (await res.json()) as {
      baseUrl: string;
      chapter: { hash: string; data: string[]; dataSaver: string[] };
    };

    const files = quality === "data" ? data.chapter.data : data.chapter.dataSaver;
    const qualityPath = quality === "data" ? "data" : "data-saver";

    return files.map((filename, index) => ({
      index,
      url: `${data.baseUrl}/${qualityPath}/${data.chapter.hash}/${filename}`,
      quality,
    }));
  }
}
