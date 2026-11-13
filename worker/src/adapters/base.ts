import type { ChapterWire, MangaWire, PageRefWire, Quality, TagWire } from "../types";

export interface SourceAdapter {
  readonly sourceId: string;

  search(
    query: string,
    sort?: string | null,
    tags?: string[],
    offset?: number,
    nsfw?: boolean,
  ): Promise<MangaWire[]>;

  getMangaInfo(mangaId: string): Promise<MangaWire>;
  getChapterList(mangaId: string): Promise<ChapterWire[]>;
  getPageUrls(chapterId: string, quality: Quality): Promise<PageRefWire[]>;
  getTags(): Promise<TagWire[]>;
}
