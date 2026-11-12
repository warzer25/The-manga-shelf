export interface MangaWire {
  sourceId: string;
  mangaId: string;
  title: string;
  coverUrl: string;
  author?: string;
  status?: string;
  description?: string;
  lastChapter?: string | null;
}

export interface ChapterWire {
  chapterId: string;
  number: string;
  title?: string;
  pageCount?: number;
  publishedAt?: string;
}

export interface PageRefWire {
  index: number;
  url: string;
  quality: string;
}

export interface TagWire {
  id: string;
  name: string;
  group: string;
}

export type Quality = "data" | "data-saver";