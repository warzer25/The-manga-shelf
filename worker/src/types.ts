/**
 * Wire types — the JSON shape every adapter returns.
 *
 * These are deliberately source-agnostic: any manga source can produce
 * these shapes. The Flutter client never sees MangaDex-specific fields
 * (relationships arrays, localized title objects, etc.) — only these.
 *
 * Field names use camelCase to match Dart conventions. When Flutter
 * deserializes, `json['coverUrl']` maps cleanly to a Dart field.
 */

export interface MangaWire {
  sourceId: string;
  mangaId: string;
  title: string;
  coverUrl: string;
  author?: string;
  status?: string;
  description?: string;
}

export interface ChapterWire {
  chapterId: string;
  number: string;      // string, not number — chapters can be "12.5"
  title?: string;
  pageCount?: number;
  publishedAt?: string; // ISO 8601, parsed by Flutter into DateTime
}

export interface PageRefWire {
  index: number;
  url: string;
  quality: string;     // "data" | "data-saver"
}

export type Quality = "data" | "data-saver";