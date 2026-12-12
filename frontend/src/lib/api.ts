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
const inFlight = new Map<string, Promise<IlSeriesResponse>>();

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

export async function fetchIlSeries(
  poolId: string,
  days: 7 | 30 | 90,
  depositUsd?: number
): Promise<IlSeriesResponse> {
  const key = `${API_BASE}:${poolId}:${days}:${depositUsd ?? "default"}`;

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
      if (data.poolId !== poolId || data.depositUsd !== (depositUsd ?? 10_000)) {
        throw new Error("API returned chart data for a different pool or deposit.");
      }
      return data;
    })();
    inFlight.set(key, request);
    void request.finally(() => inFlight.delete(key)).catch(() => {});
    return request;
  };

  return refresh();
}
