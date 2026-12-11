import { MangaDexAdapter } from "./adapters/mangadex";
import type { SourceAdapter } from "./adapters/base";
import type { Quality } from "./types";

interface Env {
  USER_AGENT: string;
  UPSTASH_BLOB_TOKEN: string;
}

// ═══════════════════════════════════════════════════════════════════
// Adapter registry — add a new source by registering it here.
// Routes below look up by sourceId, never by hardcoded name.
// ═══════════════════════════════════════════════════════════════════
function getAdapter(sourceId: string, env: Env): SourceAdapter | null {
  switch (sourceId) {
    case "mangadex":
      return new MangaDexAdapter(env);
    default:
      return null;
  }
}

// ═══════════════════════════════════════════════════════════════════
// Helpers
// ═══════════════════════════════════════════════════════════════════
function jsonResponse(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data, null, 2), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" },
  });
}

function textResponse(text: string, status = 200): Response {
  return new Response(text, {
    status,
    headers: { "content-type": "text/plain; charset=utf-8" },
  });
}

/**
 * SSRF guard for /proxy — only allow MangaDex hosts.
 *
 * Why this matters: without it, anyone could call
 * /proxy?url=https://evil.com/... and use our Worker as a free relay.
 * That becomes an abuse vector (DDoS, phishing, illegal content serving)
 * and can get our Worker account flagged by Cloudflare.
 */
function isAllowedProxyHost(hostname: string): boolean {
  return (
    hostname.endsWith(".mangadex.network") ||
    hostname === "uploads.mangadex.org"
  );
}

function parseQuality(raw: string | null): Quality {
  return raw === "data" ? "data" : "data-saver";
}

// ═══════════════════════════════════════════════════════════════════
// Route handlers
// ═══════════════════════════════════════════════════════════════════

function handleStatus(): Response {
  return textResponse(
    "Manga App Worker\n\n" +
      "Routes:\n" +
      "  GET /                                                   this page\n" +
      "  GET /test?chapterId=UUID                                legacy spike test\n" +
      "  GET /source/mangadex/chapter/:id/pages?quality=...     page refs (proxied)\n" +
      "  GET /source/mangadex/search?q=...&sort=...&tags=...    search / trending\n" +"  GET /source/mangadex/manga/:id                          manga info\n" +
      "  GET /source/mangadex/tags                            tag list\n" +
      "  GET /source/mangadex/manga/:id/chapters                 chapter list\n" +
      "  GET /proxy?url=https://...                              image stream with edge cache\n",
  );
}

/**
 * Legacy spike endpoint — kept for regression testing.
 * Uploads the first page of a chapter to Upstash and returns the URL.
 */
async function handleTest(url: URL, env: Env): Promise<Response> {
  const chapterId = url.searchParams.get("chapterId");
  if (!chapterId) return textResponse("Missing ?chapterId", 400);

  const adapter = new MangaDexAdapter(env);
  const pages = await adapter.getPageUrls(chapterId, "data-saver");
  if (pages.length === 0) return textResponse("Chapter has no pages", 404);

  const first = pages[0];
  const res = await fetch(first.url, {
    headers: { "User-Agent": env.USER_AGENT },
  });
  if (!res.ok) {
    return textResponse(
      `CDN fetch failed: ${res.status} ${res.statusText}`,
      502,
    );
  }

  const bytes = await res.arrayBuffer();
  const contentType = (res.headers.get("content-type") ?? "image/jpeg")
    .split(";")[0]
    .trim();
  const imageBlob = new Blob([bytes], { type: contentType });

  const { Bucket } = await import("@upstash/blob");
  const bucket = new Bucket({ token: env.UPSTASH_BLOB_TOKEN });
  const filename = first.url.split("/").pop() ?? "page.jpg";
  const objectPath = `test/${chapterId}/${filename}`;
  const blob = await bucket.put(objectPath, imageBlob, {
    contentType,
    size: bytes.byteLength,
  });

  return jsonResponse({
    ok: true,
    sourceUrl: first.url,
    upstashPath: blob.path,
    upstashUrl: blob.url,
    bytes: bytes.byteLength,
    contentType,
  });
}

/**
 * Page refs for a chapter — wrapped in /proxy?url=... so the client
 * never sees a MangaDex CDN URL directly.
 */
async function handleChapterPages(
  sourceId: string,
  chapterId: string,
  url: URL,
  env: Env,
): Promise<Response> {
  const adapter = getAdapter(sourceId, env);
  if (!adapter) return jsonResponse({ error: "Unknown source" }, 404);

  const quality = parseQuality(url.searchParams.get("quality"));

  let pages;
  try {
    pages = await adapter.getPageUrls(chapterId, quality);
  } catch (e) {
    return jsonResponse(
      { error: e instanceof Error ? e.message : String(e) },
      502,
    );
  }

  const origin = url.origin;
  const proxied = pages.map((p) => ({
    index: p.index,
    url: `${origin}/proxy?url=${encodeURIComponent(p.url)}`,
    quality: p.quality,
  }));

  return jsonResponse({ pages: proxied });
}

/**
 * Search mangas by title (or trending if query is empty).
 */
async function handleSearch(
  sourceId: string,
  query: string,
  sort: string | null,
  tagsCsv: string | null,
  offsetStr: string | null,
  nsfwStr: string | null,
  env: Env,
): Promise<Response> {
  const adapter = getAdapter(sourceId, env);
  if (!adapter) return jsonResponse({ error: "Unknown source" }, 404);

  const tags = (tagsCsv ?? "")
    .split(",")
    .map((t) => t.trim())
    .filter((t) => t.length > 0);

  const offset = parseInt(offsetStr ?? "0", 10);
  const safeOffset = isNaN(offset) || offset < 0 ? 0 : offset;
  const nsfw = nsfwStr === "true";

  try {
    const mangas = await adapter.search(query, sort, tags, safeOffset, nsfw);
    return jsonResponse({ mangas });
  } catch (e) {
    return jsonResponse(
      { error: e instanceof Error ? e.message : String(e) },
      502,
    );
  }
}

async function handleTags(
  sourceId: string,
  env: Env,
): Promise<Response> {
  const adapter = getAdapter(sourceId, env);
  if (!adapter) return jsonResponse({ error: "Unknown source" }, 404);

  try {
    const tags = await adapter.getTags();
    return jsonResponse({ tags });
  } catch (e) {
    return jsonResponse(
      { error: e instanceof Error ? e.message : String(e) },
      502,
    );
  }
}

/**
 * Single manga info by ID.
 */
async function handleMangaInfo(
  sourceId: string,
  mangaId: string,
  env: Env,
): Promise<Response> {
  const adapter = getAdapter(sourceId, env);
  if (!adapter) return jsonResponse({ error: "Unknown source" }, 404);

  try {
    const manga = await adapter.getMangaInfo(mangaId);
    return jsonResponse({ manga });
  } catch (e) {
    return jsonResponse(
      { error: e instanceof Error ? e.message : String(e) },
      502,
    );
  }
}

/**
 * Chapter list for a manga.
 */
async function handleChapterList(
  sourceId: string,
  mangaId: string,
  env: Env,
): Promise<Response> {
  const adapter = getAdapter(sourceId, env);
  if (!adapter) return jsonResponse({ error: "Unknown source" }, 404);

  try {
    const chapters = await adapter.getChapterList(mangaId);
    return jsonResponse({ chapters });
  } catch (e) {
    return jsonResponse(
      { error: e instanceof Error ? e.message : String(e) },
      502,
    );
  }
}

/**
 * Streaming image proxy with Cloudflare edge cache.
 *
 * First request for a given URL:
 *   client → Worker → MangaDex CDN → cache.put → client
 *
 * Subsequent requests (within TTL):
 *   client → Worker → edge cache → client  (no MangaDex hit)
 *
 * The cache key includes the full target URL, so each page image is a
 * separate entry. 24-hour TTL — page images don't change.
 */
async function handleProxy(url: URL, env: Env): Promise<Response> {
  const raw = url.searchParams.get("url");
  if (!raw) return textResponse("Missing ?url", 400);

  let target: URL;
  try {
    target = new URL(raw);
  } catch {
    return textResponse("Invalid ?url", 400);
  }

  if (target.protocol !== "https:") {
    return textResponse("Proxy only allows https", 400);
  }
  if (!isAllowedProxyHost(target.hostname)) {
    return textResponse(`Proxy blocked: ${target.hostname}`, 403);
  }

  // Cloudflare edge cache lookup.
  const cache = (caches as unknown as { default: Cache }).default;
  const cacheKey = new Request(url.toString(), { method: "GET" });
  const cached = await cache.match(cacheKey);
  if (cached) {
    const hit = new Response(cached.body, cached);
    hit.headers.set("x-cache", "HIT");
    return hit;
  }

  // Cache miss — fetch from MangaDex CDN. NO auth header (CDN rejects them).
  const upstream = await fetch(target.toString(), {
    headers: { "User-Agent": env.USER_AGENT },
  });
  if (!upstream.ok) {
    return textResponse(
      `Upstream failed: ${upstream.status} ${upstream.statusText}`,
      502,
    );
  }

  const contentType = (upstream.headers.get("content-type") ?? "image/jpeg")
    .split(";")[0]
    .trim();

  const response = new Response(upstream.body, {
    status: 200,
    headers: {
      "content-type": contentType,
      "cache-control": "public, max-age=86400, immutable",
      "x-cache": "MISS",
    },
  });

  // Store in edge cache — non-blocking on failure.
  try {
    await cache.put(cacheKey, response.clone());
  } catch {
    // Ignore — best-effort caching.
  }

  return response;
}

// ═══════════════════════════════════════════════════════════════════
// Router
// ═══════════════════════════════════════════════════════════════════
export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    const path = url.pathname;
    const method = request.method;

    if (method !== "GET") {
      return textResponse("Method not allowed", 405);
    }

    if (path === "/") {
      return handleStatus();
    }
    if (path === "/version.json") {
      return new Response(
        JSON.stringify({
          version: "1.0.9",
          apkUrl:
            "https://github.com/warzer25/The-manga-shelf/releases/download/v1.0.9/app-release.apk",
        }),
        {
          headers: {
            "content-type": "application/json",
            "cache-control": "no-cache",
          },
        },
      );
    }

    if (path === "/test") {
      return handleTest(url, env);
    }

    if (path === "/proxy") {
      return handleProxy(url, env);
    }

    const searchMatch = path.match(/^\/source\/([^/]+)\/search$/);
    if (searchMatch) {
      const [, sourceId] = searchMatch;
      const q = url.searchParams.get("q") ?? "";
      const sort = url.searchParams.get("sort");
      const tags = url.searchParams.get("tags");
      const offset = url.searchParams.get("offset");
      const nsfw = url.searchParams.get("nsfw");
      return handleSearch(sourceId, q, sort, tags, offset, nsfw, env);
    }

    const tagsMatch = path.match(/^\/source\/([^/]+)\/tags$/);
    if (tagsMatch) {
      const [, sourceId] = tagsMatch;
      return handleTags(sourceId, env);
    }

    // /source/:sourceId/manga/:mangaId
    const mangaMatch = path.match(/^\/source\/([^/]+)\/manga\/([^/]+)$/);
    if (mangaMatch) {
      const [, sourceId, mangaId] = mangaMatch;
      return handleMangaInfo(sourceId, mangaId, env);
    }

    // /source/:sourceId/manga/:mangaId/chapters
    const chaptersMatch = path.match(
      /^\/source\/([^/]+)\/manga\/([^/]+)\/chapters$/,
    );
    if (chaptersMatch) {
      const [, sourceId, mangaId] = chaptersMatch;
      return handleChapterList(sourceId, mangaId, env);
    }

    // /source/:sourceId/chapter/:chapterId/pages
    const pagesMatch = path.match(
      /^\/source\/([^/]+)\/chapter\/([^/]+)\/pages$/,
    );
    if (pagesMatch) {
      const [, sourceId, chapterId] = pagesMatch;
      return handleChapterPages(sourceId, chapterId, url, env);
    }

    return textResponse("Not found", 404);
  },
};
