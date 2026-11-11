interface Env {
  USER_AGENT: string;
}

interface TorrentResult {
  title: string;
  infoHash: string;
  magnet: string;
  size: string;
  sizeBytes: number;
  seeders: number;
  leechers: number;
  downloads: number;
  link: string;
  publishedAt?: string;
}

export async function handleNyaaSearch(
  url: URL,
  env: Env,
): Promise<Response> {
  const query = url.searchParams.get("q")?.trim() ?? "";
  if (query.length === 0) {
    return new Response(
      JSON.stringify({ error: "Missing ?q= query parameter" }),
      { status: 400, headers: { "content-type": "application/json" } },
    );
  }

  const rssUrl = `https://nyaa.si/?page=rss&q=${encodeURIComponent(query)}&c=3_1&f=0`;
  const res = await fetch(rssUrl, {
    headers: { "User-Agent": env.USER_AGENT },
  });

  if (!res.ok) {
    return new Response(
      JSON.stringify({
        error: `Nyaa RSS failed: ${res.status} ${res.statusText}`,
      }),
      { status: 502, headers: { "content-type": "application/json" } },
    );
  }

  const xml = await res.text();
  const results = parseRss(xml);

  return new Response(JSON.stringify({ results }, null, 2), {
    headers: { "content-type": "application/json" },
  });
}

function parseRss(xml: string): TorrentResult[] {
  const items: TorrentResult[] = [];
  const itemRegex = /<item>([\s\S]*?)<\/item>/g;
  let match: RegExpExecArray | null;

  while ((match = itemRegex.exec(xml)) !== null) {
    const item = match[1];

    const title = extractTag(item, "title");
    const infoHash = extractTag(item, "nyaa:infoHash");
    if (!title || !infoHash) continue;

    const size = extractTag(item, "nyaa:size") ?? "?";
    items.push({
      title: decodeHtml(title),
      infoHash,
      magnet: buildMagnet(infoHash, title),
      size,
      sizeBytes: parseSizeToBytes(size),
      seeders: parseInt(extractTag(item, "nyaa:seeders") ?? "0", 10),
      leechers: parseInt(extractTag(item, "nyaa:leechers") ?? "0", 10),
      downloads: parseInt(extractTag(item, "nyaa:downloads") ?? "0", 10),
      link: extractTag(item, "guid") ?? extractTag(item, "link") ?? "",
      publishedAt: extractTag(item, "pubDate"),
    });
  }

  return items;
}

function extractTag(xml: string, tag: string): string | undefined {
  const escaped = tag.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  // Try CDATA first
  const cdataRe = new RegExp(
    `<${escaped}>\\s*<!\\[CDATA\\[([\\s\\S]*?)\\]\\]>\\s*</${escaped}>`,
    "i",
  );
  const cdataMatch = xml.match(cdataRe);
  if (cdataMatch) return cdataMatch[1].trim();

  // Plain text
  const plainRe = new RegExp(`<${escaped}>([^<]*)</${escaped}>`, "i");
  return xml.match(plainRe)?.[1].trim();
}

function decodeHtml(s: string): string {
  return s
    .replace(/&#34;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/&quot;/g, '"')
    .replace(/&apos;/g, "'")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&amp;/g, "&");
}

function parseSizeToBytes(sizeStr: string): number {
  const m = sizeStr.match(/^([\d.]+)\s*(B|KiB|MiB|GiB|TiB)$/i);
  if (!m) return 0;
  const value = parseFloat(m[1]);
  const unit = m[2].toLowerCase();
  const multipliers: Record<string, number> = {
    b: 1,
    kib: 1024,
    mib: 1024 ** 2,
    gib: 1024 ** 3,
    tib: 1024 ** 4,
  };
  return Math.round(value * (multipliers[unit] ?? 0));
}

function buildMagnet(infoHash: string, displayName: string): string {
  const trackers = [
    "udp://tracker.opentrackr.org:1337/announce",
    "udp://open.stealth.si:80/announce",
    "udp://tracker.torrent.eu.org:451/announce",
    "udp://exodus.desync.com:6969/announce",
    "udp://tracker.moeking.me:6969/announce",
  ];
  const dn = encodeURIComponent(displayName);
  const tr = trackers.map((t) => `&tr=${encodeURIComponent(t)}`).join("");
  return `magnet:?xt=urn:btih:${infoHash}&dn=${dn}${tr}`;
}