// Fetch the IL time series from the backend. See raydium-il-backend's
// main.rs for the exact response shape - kept in sync by hand since this
// is a small, single-endpoint MVP.

export interface IlPoint {
  timestamp: number;
  holdValue: number;
  lpValue: number;
  ilPercent: number;
}

export interface IlSeriesResponse {
  poolId: string;
  poolLabel: string;
  entryPrice: number;
  depositUsd: number;
  points: IlPoint[];
}

const API_BASE = import.meta.env.PUBLIC_API_BASE ?? "http://localhost:3001";
const CACHE_PREFIX = "raydium-il-series:v1:";
// Keep a saved chart available across sessions; refresh it in the background
// so a returning user doesn't wait on the full historical RPC pull.
const CACHE_TTL_MS = 24 * 60 * 60 * 1000;
const inFlight = new Map<string, Promise<IlSeriesResponse>>();

interface CachedIlSeries {
  savedAt: number;
  data: IlSeriesResponse;
}

function isIlSeriesResponse(value: unknown): value is IlSeriesResponse {
  if (typeof value !== "object" || value === null) return false;
  const data = value as Partial<IlSeriesResponse>;
  return (
    typeof data.poolId === "string" &&
    typeof data.poolLabel === "string" &&
    typeof data.entryPrice === "number" &&
    Number.isFinite(data.entryPrice) &&
    typeof data.depositUsd === "number" &&
    Number.isFinite(data.depositUsd) &&
    Array.isArray(data.points) &&
    data.points.every(
      (point) =>
        typeof point === "object" &&
        point !== null &&
        Number.isFinite(point.timestamp) &&
        Number.isFinite(point.holdValue) &&
        Number.isFinite(point.lpValue) &&
        Number.isFinite(point.ilPercent)
    )
  );
}

function cacheKey(poolId: string, days: number, depositUsd?: number) {
  return `${CACHE_PREFIX}${poolId}:${days}:${depositUsd ?? "default"}`;
}

function readCachedSeries(key: string): IlSeriesResponse | undefined {
  try {
    const raw = localStorage.getItem(key);
    if (!raw) return;
    const cached = JSON.parse(raw) as Partial<CachedIlSeries>;
    if (
      typeof cached.savedAt !== "number" ||
      Date.now() - cached.savedAt > CACHE_TTL_MS ||
      !isIlSeriesResponse(cached.data)
    ) {
      localStorage.removeItem(key);
      return;
    }
    return cached.data;
  } catch {
    return;
  }
}

function saveCachedSeries(key: string, data: IlSeriesResponse) {
  try {
    localStorage.setItem(key, JSON.stringify({ savedAt: Date.now(), data }));
  } catch {
    // Storage may be unavailable or full; the network response still works.
  }
}

export async function fetchIlSeries(
  poolId: string,
  days: 7 | 30 | 90,
  depositUsd?: number,
  onRefresh?: (data: IlSeriesResponse) => void
): Promise<IlSeriesResponse> {
  const key = cacheKey(poolId, days, depositUsd);
  const cached = readCachedSeries(key);

  const url = new URL("/api/il-series", API_BASE);
  url.searchParams.set("pool", poolId);
  url.searchParams.set("days", String(days));
  if (depositUsd !== undefined) {
    url.searchParams.set("deposit_usd", String(depositUsd));
  }

  const refresh = () => {
    const existing = inFlight.get(key);
    if (existing) return existing;

    const request = (async () => {
      const res = await fetch(url.toString());
      if (!res.ok) {
        const body = await res.text().catch(() => "");
        throw new Error(`API error ${res.status}: ${body}`);
      }
      const data: unknown = await res.json();
      if (!isIlSeriesResponse(data)) {
        throw new Error("Invalid IL series response from API.");
      }
      saveCachedSeries(key, data);
      return data;
    })();
    inFlight.set(key, request);
    void request.finally(() => inFlight.delete(key)).catch(() => {});
    return request;
  };

  if (cached) {
    void refresh().then((data) => onRefresh?.(data)).catch(() => {});
    return cached;
  }
  return refresh();
}
