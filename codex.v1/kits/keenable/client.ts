// Keenable: one web search. Uses fetch (Node 18+): nothing to install. Official SDK: npm i keenable
export type SearchResult = { title: string; url: string; snippet: string; published_at?: string };

export async function keenableSearch(query: string, maxResults = 5): Promise<SearchResult[]> {
  const key = process.env.KEENABLE_API_KEY;
  if (!key) throw new Error("KEENABLE_API_KEY is not set: add it to .env.local (key: https://app.keenable.ai/console/api-keys)");
  const res = await fetch("https://api.keenable.ai/v1/search", {
    method: "POST",
    headers: { "x-api-key": key, "content-type": "application/json" },
    body: JSON.stringify({ query, max_results: maxResults }),
    signal: AbortSignal.timeout(15_000),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`Keenable ${res.status}: ${data?.error?.message ?? data?.message ?? res.statusText}`);
  return data.results ?? [];
}
