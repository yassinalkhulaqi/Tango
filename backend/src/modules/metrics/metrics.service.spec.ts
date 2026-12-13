import { escapeLabelValue, MetricsService } from './metrics.service';

describe('MetricsService', () => {
  it('renders process and runtime metrics', () => {
    const text = new MetricsService().render();

    expect(text).toContain('# TYPE process_uptime_seconds gauge');
    expect(text).toMatch(/process_uptime_seconds \d+\.\d{3}/);
    expect(text).toContain('# TYPE process_resident_memory_bytes gauge');
    expect(text).toMatch(/nodejs_version_info\{version="v\d+/);
    expect(text.endsWith('\n')).toBe(true);
  });

  it('records request totals with bounded labels', () => {
    const metrics = new MetricsService();
    metrics.observeRequest('GET', '/courses', 200, 0.01);
    metrics.observeRequest('GET', '/courses', 200, 0.02);
    metrics.observeRequest('POST', '/auth/login', 401, 0.3);

    const text = metrics.render();
    expect(text).toContain(
      'http_requests_total{method="GET",route="/courses",status="200"} 2',
    );
    expect(text).toContain(
      'http_requests_total{method="POST",route="/auth/login",status="401"} 1',
    );
  });

  it('buckets durations cumulatively', () => {
    const metrics = new MetricsService();
    metrics.observeRequest('GET', '/courses', 200, 0.02);
    metrics.observeRequest('GET', '/courses', 200, 0.3);

    const text = metrics.render();
    expect(text).toContain(
      'http_request_duration_seconds_bucket{method="GET",route="/courses",le="0.005"} 0',
    );
    expect(text).toContain(
      'http_request_duration_seconds_bucket{method="GET",route="/courses",le="0.025"} 1',
    );
    expect(text).toContain(
      'http_request_duration_seconds_bucket{method="GET",route="/courses",le="0.5"} 2',
    );
    expect(text).toContain(
      'http_request_duration_seconds_bucket{method="GET",route="/courses",le="+Inf"} 2',
    );
    expect(text).toContain(
      'http_request_duration_seconds_count{method="GET",route="/courses"} 2',
    );
    expect(text).toContain(
      'http_request_duration_seconds_sum{method="GET",route="/courses"} 0.320000',
    );
  });

  it('counts auth failures by reason', () => {
    const metrics = new MetricsService();
    metrics.observeRequest('POST', '/auth/login', 401, 0.01);
    metrics.observeRequest('POST', '/auth/login', 429, 0.01);
    metrics.observeRequest('GET', '/courses', 401, 0.01);

    const text = metrics.render();
    expect(text).toContain('auth_failures_total{reason="unauthorized"} 1');
    expect(text).toContain('auth_failures_total{reason="throttled"} 1');
  });

  it('renders arbitrary counters once and escapes label values', () => {
    const metrics = new MetricsService();
    metrics.increment('cache_operations_total', { result: 'hit' }, 2);
    metrics.increment('custom_total', { note: 'a"b\\c\nd' });

    const text = metrics.render();
    expect(text.match(/cache_operations_total\{result="hit"\} 2/g)).toHaveLength(1);
    expect(text).toContain('custom_total{note="a\\"b\\\\c\\nd"} 1');
  });

  it('escapes label values per the exposition format', () => {
    expect(escapeLabelValue('a"b\\c\nd')).toBe('a\\"b\\\\c\\nd');
  });

  it('normalizes routes without a leading slash and uppercases methods', () => {
    const metrics = new MetricsService();
    metrics.observeRequest('get', 'courses', 200, 0.01);

    expect(metrics.render()).toContain(
      'http_requests_total{method="GET",route="/courses",status="200"} 1',
    );
  });
});
