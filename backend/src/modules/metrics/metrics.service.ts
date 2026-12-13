import { Injectable } from '@nestjs/common';

const DURATION_BUCKETS = [
  0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10,
];

interface Histogram {
  bucketCounts: number[];
  sum: number;
  count: number;
}

export type Labels = Record<string, string>;

export function escapeLabelValue(value: string): string {
  return value
    .replace(/\\/g, '\\\\')
    .replace(/"/g, '\\"')
    .replace(/\n/g, '\\n');
}

function formatLabels(labels: Labels, extra?: string): string {
  const entries = Object.keys(labels)
    .sort()
    .map((name) => `${name}="${escapeLabelValue(labels[name])}"`);
  if (extra) entries.push(extra);
  return entries.length > 0 ? `{${entries.join(',')}}` : '';
}

@Injectable()
export class MetricsService {
  private readonly startedAt = Date.now();
  private readonly requestCounters = new Map<string, number>();
  private readonly durations = new Map<string, Histogram>();
  private readonly counters = new Map<string, number>();

  observeRequest(
    method: string,
    route: string,
    status: number,
    durationSeconds: number,
  ): void {
    const safeRoute = route.startsWith('/') ? route : `/${route}`;
    const labels: Labels = {
      method: method.toUpperCase(),
      route: safeRoute,
      status: String(status),
    };
    const counterKey = JSON.stringify(labels);
    this.requestCounters.set(
      counterKey,
      (this.requestCounters.get(counterKey) ?? 0) + 1,
    );

    const durationKey = JSON.stringify({ method: labels.method, route: safeRoute });
    const histogram =
      this.durations.get(durationKey) ??
      ({
        bucketCounts: DURATION_BUCKETS.map(() => 0),
        sum: 0,
        count: 0,
      } satisfies Histogram);
    for (let index = 0; index < DURATION_BUCKETS.length; index += 1) {
      if (durationSeconds <= DURATION_BUCKETS[index]) {
        histogram.bucketCounts[index] += 1;
      }
    }
    histogram.sum += durationSeconds;
    histogram.count += 1;
    this.durations.set(durationKey, histogram);

    if (safeRoute.startsWith('/auth') && status === 401) {
      this.increment('auth_failures_total', { reason: 'unauthorized' });
    }
    if (safeRoute.startsWith('/auth') && status === 429) {
      this.increment('auth_failures_total', { reason: 'throttled' });
    }
  }

  increment(name: string, labels: Labels = {}, value = 1): void {
    const key = JSON.stringify({ name, labels });
    this.counters.set(key, (this.counters.get(key) ?? 0) + value);
  }

  render(now = Date.now()): string {
    const lines: string[] = [];
    const uptime = Math.max(0, (now - this.startedAt) / 1000);

    lines.push('# HELP process_uptime_seconds Process uptime in seconds.');
    lines.push('# TYPE process_uptime_seconds gauge');
    lines.push(`process_uptime_seconds ${uptime.toFixed(3)}`);

    lines.push('# HELP process_resident_memory_bytes Resident memory size.');
    lines.push('# TYPE process_resident_memory_bytes gauge');
    lines.push(`process_resident_memory_bytes ${process.memoryUsage().rss}`);

    lines.push('# HELP nodejs_version_info Node.js version.');
    lines.push('# TYPE nodejs_version_info gauge');
    lines.push(`nodejs_version_info{version="${process.version}"} 1`);

    lines.push('# HELP http_requests_total Total HTTP requests handled.');
    lines.push('# TYPE http_requests_total counter');
    for (const [key, value] of this.requestCounters) {
      lines.push(`http_requests_total${formatLabels(JSON.parse(key))} ${value}`);
    }

    lines.push(
      '# HELP http_request_duration_seconds HTTP request duration in seconds.',
    );
    lines.push('# TYPE http_request_duration_seconds histogram');
    for (const [key, histogram] of this.durations) {
      const labels = JSON.parse(key) as Labels;
      let cumulative = 0;
      DURATION_BUCKETS.forEach((bucket, index) => {
        cumulative = histogram.bucketCounts[index];
        lines.push(
          `http_request_duration_seconds_bucket${formatLabels(labels, `le="${bucket}"`)} ${cumulative}`,
        );
      });
      lines.push(
        `http_request_duration_seconds_bucket${formatLabels(labels, 'le="+Inf"')} ${histogram.count}`,
      );
      lines.push(
        `http_request_duration_seconds_sum${formatLabels(labels)} ${histogram.sum.toFixed(6)}`,
      );
      lines.push(
        `http_request_duration_seconds_count${formatLabels(labels)} ${histogram.count}`,
      );
    }

    lines.push('# HELP cache_operations_total Cache lookups by result.');
    lines.push('# TYPE cache_operations_total counter');
    for (const [key, value] of this.counters) {
      const parsed = JSON.parse(key) as { name: string; labels: Labels };
      if (parsed.name === 'cache_operations_total') {
        lines.push(`cache_operations_total${formatLabels(parsed.labels)} ${value}`);
      }
    }

    lines.push('# HELP auth_failures_total Authentication failures by reason.');
    lines.push('# TYPE auth_failures_total counter');
    for (const [key, value] of this.counters) {
      const parsed = JSON.parse(key) as { name: string; labels: Labels };
      if (parsed.name === 'auth_failures_total') {
        lines.push(`auth_failures_total${formatLabels(parsed.labels)} ${value}`);
      }
    }

    for (const [key, value] of this.counters) {
      const parsed = JSON.parse(key) as { name: string; labels: Labels };
      if (
        parsed.name === 'cache_operations_total' ||
        parsed.name === 'auth_failures_total'
      ) {
        continue;
      }
      lines.push(`${parsed.name}${formatLabels(parsed.labels)} ${value}`);
    }

    return `${lines.join('\n')}\n`;
  }
}
