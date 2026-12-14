import { bundledExtract } from "./fii-extract.js";

const ALLOWED_HOSTS = new Set([
  "dados.cvm.gov.br",
  "news.google.com",
  "feeds.finance.yahoo.com",
  "query1.finance.yahoo.com",
  "query2.finance.yahoo.com",
]);

const LIMITS = {
  quote: { limit: 60, windowMs: 10 * 60 * 1000 },
  news: { limit: 30, windowMs: 10 * 60 * 1000 },
  ipe: { limit: 8, windowMs: 60 * 60 * 1000 },
  // ZIP de cadastro, no mesmo espírito do IPE.
  registro: { limit: 8, windowMs: 60 * 60 * 1000 },
  // JSON pequeno em cache, teto alinhado ao de notícia.
  extract: { limit: 30, windowMs: 10 * 60 * 1000 },
};

const CORS = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "Authorization",
  "access-control-allow-methods": "GET, OPTIONS",
};

export function createLimiter() {
  const buckets = new Map();
  return {
    take(key, limit, windowMs, now = Date.now()) {
      const row = buckets.get(key);
      if (!row || now - row.start >= windowMs) {
        buckets.set(key, { start: now, count: 1 });
        return true;
      }
      if (row.count >= limit) return false;
      row.count += 1;
      return true;
    },
  };
}

function json(status, payload, extra = {}) {
  return new Response(payload == null ? null : JSON.stringify(payload), {
    status,
    headers: {
      ...CORS,
      "content-type": "application/json; charset=utf-8",
      "cache-control": "no-store",
      ...extra,
    },
  });
}

function textResponse(status, body, contentType, extra = {}) {
  return new Response(body, {
    status,
    headers: {
      ...CORS,
      "content-type": contentType,
      ...extra,
    },
  });
}

function safeEqual(a, b) {
  const aa = new TextEncoder().encode(a);
  const bb = new TextEncoder().encode(b);
  if (aa.length !== bb.length) return false;
  let diff = 0;
  for (let i = 0; i < aa.length; i += 1) diff |= aa[i] ^ bb[i];
  return diff === 0;
}

function allowedHost(hostname) {
  return ALLOWED_HOSTS.has(hostname);
}

function clientIp(request) {
  return request.headers.get("CF-Connecting-IP") || request.headers.get("x-test-ip") || "local";
}

function singleToken(value) {
  if (!value || value.length > 40) return false;
  if (/[,/\s]/.test(value)) return false;
  return /^[A-Za-z0-9.=\-]+$/.test(value);
}

function tag(xml, name) {
  const match = new RegExp(`<${name}[^>]*>([\\s\\S]*?)</${name}>`, "i").exec(xml);
  if (!match) return "";
  return match[1].replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, "$1").trim();
}

function decodeXml(value) {
  return value
    .replace(/<[^>]+>/g, " ")
    .replace(/&amp;/g, "&")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/\s+/g, " ")
    .trim();
}

export function parseRssItems(xml) {
  const items = [];
  const chunks = String(xml).split(/<item\b/i).slice(1);
  for (const chunk of chunks) {
    const body = chunk.split(/<\/item>/i)[0];
    let title = decodeXml(tag(body, "title"));
    const sourceElement = decodeXml(tag(body, "source"));
    let source = sourceElement;
    if (source && title.endsWith(` - ${source}`)) {
      title = title.slice(0, -(` - ${source}`).length).trim();
    } else if (!source) {
      const index = title.lastIndexOf(" - ");
      if (index > 0) {
        source = title.slice(index + 3).trim();
        title = title.slice(0, index).trim();
      }
    }
    const url = decodeXml(tag(body, "link"));
    const summary = decodeXml(tag(body, "description"));
    const publishedAt = decodeXml(tag(body, "pubDate"));
    if (!title || !url) continue;
    items.push({ title, summary, url, publishedAt, source });
  }
  return items;
}

function googleNewsUrl(ticker, name) {
  const query = name ? `"${ticker}" OR "${name}"` : `"${ticker}"`;
  const url = new URL("https://news.google.com/rss/search");
  url.searchParams.set("q", query);
  url.searchParams.set("hl", "pt-BR");
  url.searchParams.set("gl", "BR");
  url.searchParams.set("ceid", "BR:pt-419");
  return url.toString();
}

async function fetchAllowed(url, fetchImpl, headers = {}) {
  const target = new URL(url);
  if (!allowedHost(target.hostname)) {
    return { blocked: true };
  }
  const response = await fetchImpl(url, {
    method: "GET",
    redirect: "manual",
    headers: {
      "User-Agent": "Mozilla/5.0 (Linux; Android 14) CompreiNoTopo/1.0",
      Accept: "*/*",
      ...headers,
    },
  });
  if (response.status >= 300 && response.status < 400) {
    const location = response.headers.get("location") || "";
    let nextHost = "";
    try {
      nextHost = new URL(location, url).hostname;
    } catch (_) {
      nextHost = "";
    }
    if (!allowedHost(nextHost)) return { blocked: true, status: response.status };
  }
  return { blocked: false, response };
}

function cacheControl(seconds) {
  return { "cache-control": `public, max-age=${seconds}` };
}

export async function handle(request, env = {}, deps = {}) {
  const method = request.method.toUpperCase();
  if (method === "OPTIONS") return new Response(null, { status: 204, headers: CORS });
  if (method !== "GET") return json(405, { error: "method" });

  const url = new URL(request.url);
  const bodyText = await request.clone().text();
  if (bodyText && bodyText.includes('"positions"')) {
    return json(400, { error: "snapshot" });
  }

  const expected = env.WORKER_AUTH_TOKEN || "";
  const header = request.headers.get("Authorization") || "";
  const bearer = /^Bearer\s+(\S+)\s*$/.exec(header);
  const token = bearer ? bearer[1] : "";
  if (!expected || !token || !safeEqual(token, expected)) {
    return json(401, { error: "unauthorized" });
  }

  const fetchImpl = deps.fetch || fetch;
  const limiter = deps.limiter || createLimiter();
  const cache = deps.cache || null;
  const extract = deps.extract || bundledExtract;
  const ip = clientIp(request);
  const path = url.pathname.replace(/\/+$/, "") || "/";

  const gate = (bucket) => {
    const rule = LIMITS[bucket];
    if (limiter.take(`${bucket}:${ip}`, rule.limit, rule.windowMs, deps.now || Date.now())) {
      return null;
    }
    return json(429, { error: "rate_limit" });
  };

  if (path === "/v1/ipe") {
    if (url.searchParams.has("cnpj") || url.searchParams.has("ticker")) {
      return json(400, { error: "cnpj" });
    }
    const year = url.searchParams.get("year") || "";
    if (!/^\d{4}$/.test(year)) return json(400, { error: "year" });
    const limited = gate("ipe");
    if (limited) return limited;
    const origin = `https://dados.cvm.gov.br/dados/CIA_ABERTA/DOC/IPE/DADOS/ipe_cia_aberta_${year}.zip`;
    return passThrough(origin, request, fetchImpl, cache, 12 * 60 * 60);
  }

  if (path === "/v1/quote") {
    const symbol = url.searchParams.get("symbol") || "";
    const symbols = url.searchParams.getAll("symbol");
    if (symbols.length !== 1 || !singleToken(symbol)) return json(400, { error: "symbol" });
    const limited = gate("quote");
    if (limited) return limited;
    const cacheKey = `https://quote.cache.internal/${encodeURIComponent(symbol)}`;
    if (cache) {
      const hit = await cache.match(new Request(cacheKey));
      if (hit) return withCors(hit);
    }
    let lastStatus = 502;
    for (const host of ["query1.finance.yahoo.com", "query2.finance.yahoo.com"]) {
      const origin = `https://${host}/v8/finance/chart/${encodeURIComponent(symbol)}?range=1d&interval=15m`;
      const fetched = await fetchAllowed(origin, fetchImpl);
      if (fetched.blocked) return json(502, { error: "redirect" });
      const response = fetched.response;
      lastStatus = response.status;
      if (response.status !== 200) continue;
      const body = await response.text();
      const headers = {
        ...CORS,
        "content-type": "application/json; charset=utf-8",
        "cache-control": "public, max-age=900",
      };
      const out = new Response(body, { status: 200, headers });
      if (cache) {
        await cache.put(new Request(cacheKey), out.clone());
      }
      return out;
    }
    return json(lastStatus === 200 ? 502 : lastStatus, { error: "quote" });
  }

  if (path === "/v1/news") {
    const ticker = url.searchParams.get("ticker") || "";
    const tickers = url.searchParams.getAll("ticker");
    if (tickers.length !== 1 || !singleToken(ticker)) return json(400, { error: "ticker" });
    const name = (url.searchParams.get("name") || "").trim().slice(0, 80);
    const symbol = url.searchParams.get("symbol") || "";
    if (symbol && !singleToken(symbol)) return json(400, { error: "symbol" });
    const limited = gate("news");
    if (limited) return limited;
    const googleUrl = googleNewsUrl(ticker, name);
    const cacheKey = `https://news.cache.internal/${encodeURIComponent(googleUrl)}`;
    if (cache) {
      const hit = await cache.match(new Request(cacheKey));
      if (hit) return withCors(hit);
    }
    const google = await fetchAllowed(googleUrl, fetchImpl);
    if (google.blocked) return json(502, { error: "redirect" });
    let items = [];
    if (google.response.status === 200) {
      items = parseRssItems(await google.response.text());
    }
    if (items.length === 0) {
      const yahooSymbol = symbol || `${ticker}.SA`;
      const yahooUrl = `https://feeds.finance.yahoo.com/rss/2.0/headline?s=${encodeURIComponent(yahooSymbol)}`;
      const yahoo = await fetchAllowed(yahooUrl, fetchImpl);
      if (!yahoo.blocked && yahoo.response.status === 200) {
        const yahooItems = parseRssItems(await yahoo.response.text());
        if (yahooItems.length > 0) items = yahooItems;
      }
      // 403 do Yahoo devolve a lista do Google, mesmo vazia.
    }
    const payload = JSON.stringify({ items });
    const out = new Response(payload, {
      status: 200,
      headers: {
        ...CORS,
        "content-type": "application/json; charset=utf-8",
        "cache-control": "public, max-age=3600",
      },
    });
    if (cache && items.length > 0) {
      await cache.put(new Request(cacheKey), out.clone());
    }
    return out;
  }

  if (path === "/v1/fii-extract") {
    if (url.searchParams.has("cnpj") || url.searchParams.has("ticker")) {
      return json(400, { error: "cnpj" });
    }
    const limited = gate("extract");
    if (limited) return limited;
    return json(200, extract, cacheControl(12 * 60 * 60));
  }

  if (path === "/v1/registro-fundo") {
    if (url.searchParams.has("cnpj") || url.searchParams.has("ticker")) {
      return json(400, { error: "cnpj" });
    }
    const limited = gate("registro");
    if (limited) return limited;
    const origin = "https://dados.cvm.gov.br/dados/FI/CAD/DADOS/registro_fundo_classe.zip";
    return passThrough(origin, request, fetchImpl, cache, 24 * 60 * 60);
  }

  return json(405, { error: "path" });
}

async function passThrough(origin, request, fetchImpl, cache, ttlSeconds) {
  const ifNone = request.headers.get("If-None-Match");
  const cacheKey = `https://origin.cache.internal/${origin}`;
  if (cache) {
    const hit = await cache.match(new Request(cacheKey));
    if (hit) {
      const etag = hit.headers.get("etag") || "";
      if (ifNone && etag && ifNone === etag) {
        return new Response(null, { status: 304, headers: { ...CORS, etag } });
      }
      return withCors(hit);
    }
  }
  const headers = {};
  if (ifNone) headers["If-None-Match"] = ifNone;
  const fetched = await fetchAllowed(origin, fetchImpl, headers);
  if (fetched.blocked) return json(502, { error: "redirect" });
  const response = fetched.response;
  if (response.status === 304) {
    return new Response(null, {
      status: 304,
      headers: { ...CORS, etag: response.headers.get("etag") || ifNone || "" },
    });
  }
  if (response.status !== 200) return json(response.status, { error: "origin" });
  const bytes = await response.arrayBuffer();
  const etag = response.headers.get("etag") || `"${bytes.byteLength}"`;
  const out = textResponse(200, bytes, "application/zip", {
    etag,
    ...cacheControl(ttlSeconds),
  });
  if (cache) {
    await cache.put(new Request(cacheKey), out.clone());
  }
  return out;
}

function withCors(response) {
  const headers = new Headers(response.headers);
  for (const [key, value] of Object.entries(CORS)) headers.set(key, value);
  return new Response(response.body, { status: response.status, headers });
}

export { ALLOWED_HOSTS, LIMITS };
