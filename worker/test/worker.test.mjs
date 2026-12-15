import assert from "node:assert/strict";
import test from "node:test";

import worker from "../src/index.js";
import { createLimiter, handle, parseRssItems } from "../src/logic.js";

const token = "test-token";
const env = { WORKER_AUTH_TOKEN: token };

function request(path, { method = "GET", headers = {}, body = null } = {}) {
  return new Request(`https://worker.test${path}`, {
    method,
    headers: { Authorization: `Bearer ${token}`, ...headers },
    body,
  });
}

test("host fora da allowlist não é buscado", async () => {
  const calls = [];
  const fetch = async (url) => {
    calls.push(String(url));
    return new Response(null, {
      status: 302,
      headers: { location: "https://evil.example/steal" },
    });
  };
  const response = await handle(request("/v1/quote?symbol=PETR4.SA"), env, {
    fetch,
    limiter: createLimiter(),
  });
  assert.equal(response.status, 502);
  assert.equal(calls.length, 1);
  assert.equal(calls.some((url) => url.includes("evil.example")), false);
  assert.equal(calls[0].includes("query1.finance.yahoo.com"), true);
});

test("POST com corpo de snapshot recebe 405 e GET com positions recebe 400", async () => {
  const calls = [];
  const fetch = async (url) => {
    calls.push(String(url));
    return new Response("nope");
  };
  const post = await handle(
    request("/v1/ipe?year=2026", {
      method: "POST",
      body: JSON.stringify({ positions: [{ ticker: "PETR4" }] }),
    }),
    env,
    { fetch },
  );
  assert.equal(post.status, 405);
  const posted = new Request("https://worker.test/v1/quote?symbol=PETR4.SA", {
    method: "POST",
    headers: { Authorization: `Bearer ${token}`, "content-type": "application/json" },
    body: JSON.stringify({ positions: [] }),
  });
  // Request rejects GET bodies. Keep native methods bound to the real request.
  const get = {
    method: "GET",
    url: posted.url,
    headers: posted.headers,
    clone: () => posted.clone(),
  };
  const snapshotBody = await handle(get, env, { fetch });
  assert.equal(snapshotBody.status, 400);
  assert.equal(calls.length, 0);
});

test("símbolo com vírgula é recusado", async () => {
  const calls = [];
  const response = await handle(
    request("/v1/quote?symbol=PETR4.SA,VALE3.SA"),
    env,
    {
      fetch: async (url) => {
        calls.push(String(url));
        return new Response("{}");
      },
      limiter: createLimiter(),
    },
  );
  assert.equal(response.status, 400);
  assert.equal(calls.length, 0);
});

test("IPE recusa cnpj e não interpreta o ZIP", async () => {
  const calls = [];
  const bytes = new Uint8Array([1, 2, 3, 4]);
  const denied = await handle(request("/v1/ipe?year=2026&cnpj=33000167000101"), env, {
    fetch: async () => {
      calls.push("no");
      return new Response(bytes);
    },
  });
  assert.equal(denied.status, 400);
  const ok = await handle(request("/v1/ipe?year=2026"), env, {
    fetch: async (url) => {
      calls.push(String(url));
      return new Response(bytes, {
        status: 200,
        headers: { etag: '"zip"', "content-type": "application/zip" },
      });
    },
    limiter: createLimiter(),
  });
  assert.equal(ok.status, 200);
  assert.equal(ok.headers.get("content-type"), "application/zip");
  assert.equal(calls.length, 1);
  assert.equal(calls[0].includes("dados.cvm.gov.br"), true);
  assert.equal(calls[0].includes("cnpj"), false);
});

test("403 do Yahoo de notícia devolve a lista do Google", async () => {
  const response = await handle(request("/v1/news?ticker=PETR4&name=Petrobras"), env, {
    fetch: async (url) => {
      const target = String(url);
      if (target.includes("news.google.com")) {
        return new Response(
          "<rss><channel></channel></rss>",
          { status: 200, headers: { "content-type": "application/xml" } },
        );
      }
      return new Response("nope", { status: 403 });
    },
    limiter: createLimiter(),
  });
  assert.equal(response.status, 200);
  const payload = await response.json();
  assert.deepEqual(payload.items, []);
});

test("extrato não aceita cnpj e o limite responde 429", async () => {
  const limiter = {
    take() {
      return false;
    },
  };
  const blocked = await handle(request("/v1/fii-extract"), env, { limiter });
  assert.equal(blocked.status, 429);
  const denied = await handle(request("/v1/fii-extract?cnpj=1"), env, {
    limiter: createLimiter(),
  });
  assert.equal(denied.status, 400);
});

test("parse de RSS lê um item", () => {
  const items = parseRssItems(
    "<rss><channel><item><title>PETR4 paga</title><link>https://news.google.com/a</link><description>PETR4</description><source>Valor</source></item></channel></rss>",
  );
  assert.equal(items[0].title, "PETR4 paga");
  assert.equal(items[0].source, "Valor");
});

test("sem bearer responde 401", async () => {
  const response = await handle(
    new Request("https://worker.test/v1/quote?symbol=PETR4.SA"),
    env,
    { limiter: createLimiter() },
  );
  assert.equal(response.status, 401);
});

test("entrypoint injeta o cache de borda e mantém o cache entre requests", async () => {
  const entries = new Map();
  const calls = [];
  const previousCaches = Object.getOwnPropertyDescriptor(globalThis, "caches");
  const previousFetch = globalThis.fetch;
  globalThis.fetch = async (url) => {
    calls.push(String(url));
    return new Response('{"chart":{"result":[]}}', {
      status: 200,
      headers: { "content-type": "application/json" },
    });
  };
  Object.defineProperty(globalThis, "caches", {
    configurable: true,
    writable: true,
    value: {
    default: {
      async match(key) {
        return entries.get(key.url)?.clone() ?? null;
      },
      async put(key, response) {
        entries.set(key.url, response.clone());
      },
    },
    },
  });
  try {
    const first = await worker.fetch(
      request("/v1/quote?symbol=PETR4.SA", { headers: { "x-test-ip": "entrypoint-cache-test" } }),
      env,
      {},
    );
    const second = await worker.fetch(
      request("/v1/quote?symbol=PETR4.SA", { headers: { "x-test-ip": "entrypoint-cache-test" } }),
      env,
      {},
    );
    assert.equal(first.status, 200);
    assert.equal(second.status, 200);
    assert.equal(calls.length, 1);
  } finally {
    globalThis.fetch = previousFetch;
    if (previousCaches === undefined) delete globalThis.caches;
    else Object.defineProperty(globalThis, "caches", previousCaches);
  }
});

test("entrypoint preserva o rate limit entre requests no mesmo isolate", async () => {
  const ip = "entrypoint-rate-limit-test";
  let last;
  for (let i = 0; i < 31; i += 1) {
    last = await worker.fetch(
      request("/v1/fii-extract", { headers: { "x-test-ip": ip } }),
      env,
      {},
    );
  }
  assert.equal(last.status, 429);
});
