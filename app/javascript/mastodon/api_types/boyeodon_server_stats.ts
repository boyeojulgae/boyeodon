// boyeodon: see app/lib/boyeodon/server_stats.rb

export interface ApiUsageJSON {
  total_bytes: number;
  used_bytes: number;
  used_percent: number;
}

export interface ApiBoyeodonServerStatsJSON {
  sampled_at: string;
  uptime_seconds: number | null;
  load_average: [number, number, number] | null;
  cpu: { cores: number; usage_percent: number } | null;
  memory: ApiUsageJSON | null;
  swap: ApiUsageJSON | null;
  disk: (ApiUsageJSON & { mount_point: string }) | null;
  database_bytes: number | null;
  redis_bytes: number | null;
  sidekiq: {
    processes: number;
    busy: number;
    enqueued: number;
    retries: number;
    dead: number;
    default_latency_seconds: number;
    processed: number;
    processed_per_minute: number | null; // null until there are two readings to compare
  } | null;
}
