import { act } from '@testing-library/react';

// boyeodon
import { render, screen, waitFor } from '@/testing/rendering';
import type { ApiBoyeodonServerStatsJSON } from 'mastodon/api_types/boyeodon_server_stats';

import { Clock, formatBytes, ServerStats } from './server_stats';

const GB = 1024 ** 3;

const stats: ApiBoyeodonServerStatsJSON = {
  sampled_at: '2026-12-05T13:00:00Z',
  uptime_seconds: 3600,
  load_average: [0.5, 0.4, 0.3],
  cpu: { cores: 4, usage_percent: 12.3 },
  memory: { total_bytes: 4 * GB, used_bytes: 3.8 * GB, used_percent: 95 },
  swap: null,
  disk: {
    total_bytes: 50 * GB,
    used_bytes: 4 * GB,
    used_percent: 8,
    mount_point: '/',
  },
  database_bytes: 512 * 1024 ** 2,
  redis_bytes: null,
  sidekiq: {
    processes: 1,
    busy: 0,
    enqueued: 3,
    retries: 0,
    dead: 0,
    default_latency_seconds: 0,
    processed: 1000,
    processed_per_minute: 12,
  },
};

const get = vi.fn();

vi.mock('mastodon/api', () => ({
  default: (withAuthorization: boolean) => {
    // The admin API must be called with the session cookie, not the app token
    expect(withAuthorization).toBe(false);
    return { get };
  },
}));

describe('formatBytes', () => {
  it('uses binary units', () => {
    expect(formatBytes(512)).toBe('512 B');
    expect(formatBytes(1.5 * 1024 ** 2)).toBe('1.5 MB');
    expect(formatBytes(50 * GB)).toBe('50 GB');
  });
});

describe('<ServerStats />', () => {
  beforeEach(() => {
    get.mockReset();
  });

  it('shows usage bars and details', async () => {
    get.mockResolvedValue({ data: stats });
    render(<ServerStats />);

    await waitFor(() => {
      expect(screen.getAllByRole('meter')).toHaveLength(3);
    });
    expect(get).toHaveBeenCalledWith('/api/v1/admin/boyeodon/server_stats');

    const [cpu, memory, disk] = screen.getAllByRole('meter');
    expect(cpu?.getAttribute('aria-valuenow')).toBe('12');
    expect(memory?.getAttribute('aria-valuenow')).toBe('95');
    expect(disk?.getAttribute('aria-valuenow')).toBe('8');
    expect(screen.getByText('512 MB')).toBeTruthy();
    // Redis is not shown when unknown
    expect(screen.queryByText('Redis')).toBeNull();
  });

  it('explains when CPU and memory cannot be read', async () => {
    get.mockResolvedValue({ data: { ...stats, cpu: null, memory: null } });
    render(<ServerStats />);

    await waitFor(() => {
      expect(screen.getAllByRole('meter')).toHaveLength(1);
    });
    expect(
      screen.getByText(/CPU and memory usage cannot be read/),
    ).toBeTruthy();
  });

  it('refreshes every second without stacking requests', async () => {
    vi.useFakeTimers();
    let finishRequest: (value: {
      data: ApiBoyeodonServerStatsJSON;
    }) => void = () => undefined;
    get.mockImplementation(
      () =>
        new Promise((resolve) => {
          finishRequest = resolve;
        }),
    );
    render(<ServerStats />);
    expect(get).toHaveBeenCalledTimes(1);

    // The first request is still running: no new one
    await act(async () => {
      await vi.advanceTimersByTimeAsync(3000);
    });
    expect(get).toHaveBeenCalledTimes(1);

    await act(async () => {
      finishRequest({ data: stats });
      await vi.advanceTimersByTimeAsync(1000);
    });
    expect(get).toHaveBeenCalledTimes(2);

    vi.useRealTimers();
  });

  it('says so when the stats cannot be loaded', async () => {
    get.mockRejectedValue(new Error('403'));
    render(<ServerStats />);

    await waitFor(() => {
      expect(screen.getByText('Unavailable')).toBeTruthy();
    });
  });
});

describe('<Clock />', () => {
  beforeEach(() => {
    vi.useFakeTimers();
    vi.setSystemTime(new Date(2026, 11, 5, 22, 59, 58, 500));
  });

  afterEach(() => {
    vi.useRealTimers();
  });

  it('shows the date and ticks every second', () => {
    render(<Clock />);

    expect(screen.getByText('22:59:58')).toBeTruthy();
    expect(screen.getByText(/2026/)).toBeTruthy();

    act(() => {
      vi.advanceTimersByTime(500);
    });
    expect(screen.getByText('22:59:59')).toBeTruthy();

    act(() => {
      vi.advanceTimersByTime(1000);
    });
    expect(screen.getByText('23:00:00')).toBeTruthy();
  });
});
