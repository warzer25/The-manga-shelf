import type { ChapterWire, MangaWire, PageRefWire, Quality } from "../types";

/**
 * The contract every manga source must satisfy.
 *
 * Adding a new source = writing one file that implements this interface
 * and registering it in the adapter registry. Routes, caching logic, and
 * the Flutter app never change.
 */
export interface SourceAdapter {
  readonly sourceId: string;

  /** Search mangas by title. Empty query → trending / new (source-defined). */
  search(query: string): Promise<MangaWire[]>;

  /** Full manga info by source-specific ID. */
  getMangaInfo(mangaId: string): Promise<MangaWire>;

  /** All chapters of a manga, ordered by chapter number ascending. */
  getChapterList(mangaId: string): Promise<ChapterWire[]>;

  /**
   * Ordered page image URLs for a chapter.
   *
   * Returns SOURCE URLs (MangaDex CDN). The router wraps them in proxy
   * URLs before returning to the client — adapters don't know about the
   * Worker's own origin.
   */
  getPageUrls(chapterId: string, quality: Quality): Promise<PageRefWire[]>;
}