import type {
  ChapterWire,
  MangaWire,
  PageRefWire,
  Quality,
  TagWire,
} from "../types";
import type { SourceAdapter } from "./base";

interface Env {
  USER_AGENT: string;
}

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
    lastChapter: string | null;
  };
  relationships?: MdRelationship[];
}

interface MdTagItem {
  id: string;
  attributes: {
    name: Record<string, string>;
    group: string;
  };
}

const PLACEHOLDER_COVER = "https://placehold.co/256x384?text=No+Cover";

function pickLocalized(
  obj: Record<string, string> | undefined,
): string | undefined {
  if (!obj || Object.keys(obj).length === 0) return undefined;
  if (obj["en"]) return obj["en"];
  return obj[Object.keys(obj)[0]];
}

function pickAuthorName(rels: MdRelationship[] | undefined): string | undefined {
  const rel = rels?.find((r) => r.type === "author");
  const name = rel?.attributes?.["name"];
  return typeof name === "string" ? name : undefined;
}

function pickCoverFileName(rels: MdRelationship[] | undefined): string | undefined {
  const rel = rels?.find((r) => r.type === "cover_art");
  const fileName = rel?.attributes?.["fileName"];
  return typeof fileName === "string" ? fileName : undefined;
}

export class MangaDexAdapter implements SourceAdapter {
  readonly sourceId = "mangadex";

  constructor(private readonly env: Env) {}

  private async apiFetch(path: string): Promise<Response> {
    return fetch(`https://api.mangadex.org${path}`, {
      headers: { "User-Agent": this.env.USER_AGENT },
    });
  }

  private mapManga(item: MdMangaItem): MangaWire {
    const coverFile = pickCoverFileName(item.relationships);
    const coverUrl = coverFile
      ? `https://uploads.mangadex.org/covers/${item.id}/${coverFile}.256.jpg`
      : PLACEHOLDER_COVER;

    const lastChapter = item.attributes.lastChapter;

    return {
      sourceId: this.sourceId,
      mangaId: item.id,
      title: pickLocalized(item.attributes.title) ?? "Untitled",
      coverUrl,
      author: pickAuthorName(item.relationships),
      status: item.attributes.status,
      description: pickLocalized(item.attributes.description),
      lastChapter:
        lastChapter && lastChapter.trim().length > 0 ? lastChapter : null,
    };
  }

  async search(
    query: string,
    sort?: string | null,
    tags?: string[],
    offset: number = 0,
    nsfw: boolean = false,
  ): Promise<MangaWire[]> {
    const trimmed = query.trim();
    const trimmedSort = (sort ?? "").trim().toLowerCase();
    const tagList = tags ?? [];

    const params = new URLSearchParams();
    params.set("limit", "20");
    params.set("offset", String(offset));
    params.append("includes[]", "cover_art");
    params.append("includes[]", "author");

    params.append("contentRating[]", "safe");
    params.append("contentRating[]", "suggestive");
    if (nsfw) {
      params.append("contentRating[]", "erotica");
      params.append("contentRating[]", "pornographic");
    }

    if (tagList.length > 0) {
      for (const tag of tagList) {
        params.append("includedTags[]", tag);
      }
      params.set("includedTagsMode", "AND");
    }

    if (trimmedSort.length > 0) {
      switch (trimmedSort) {
        case "trending":
          params.set("order[followedCount]", "desc");
          break;
        case "new":
          params.set("order[latestUploadedChapter]", "desc");
          params.set("hasAvailableChapters", "true");
          break;
        case "top":
          params.set("order[rating]", "desc");
          params.set("hasAvailableChapters", "true");
          break;
        case "recent":
          params.set("order[createdAt]", "desc");
          params.set("hasAvailableChapters", "true");
          break;
      }
    } else if (trimmed.length > 0) {
      params.set("title", trimmed);
      params.set("order[relevance]", "desc");
    } else {
      params.set("order[followedCount]", "desc");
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

  async getChapterList(mangaId: string): Promise<ChapterWire[]> {
    const params = new URLSearchParams();
    params.set("limit", "500");
    params.append("translatedLanguage[]", "en");
    params.append("order[chapter]", "asc");
    params.append("contentRating[]", "safe");
    params.append("contentRating[]", "suggestive");
    params.append("contentRating[]", "erotica");
    params.append("contentRating[]", "pornographic");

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

    const usable = body.data.filter((c) => c.attributes.pages > 0);

    const chapters: ChapterWire[] = usable.map((c) => ({
      chapterId: c.id,
      number: c.attributes.chapter || "?",
      title: c.attributes.title ?? undefined,
      pageCount: c.attributes.pages,
      publishedAt: c.attributes.publishAt,
    }));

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

  async getTags(): Promise<TagWire[]> {
    const res = await this.apiFetch("/manga/tag");
    if (!res.ok) {
      throw new Error(
        `MangaDex getTags failed: ${res.status} ${res.statusText}`,
      );
    }
    const body = (await res.json()) as { data: MdTagItem[] };
    return body.data.map((t) => ({
      id: t.id,
      name: pickLocalized(t.attributes.name) ?? "Unknown",
      group: t.attributes.group,
    }));
  }
}
