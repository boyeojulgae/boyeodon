// boyeodon: CPU / memory / disk usage of the server, shown to admins under the moderation link

import { useEffect, useState } from 'react';

import { defineMessages, FormattedMessage, useIntl } from 'react-intl';

import classNames from 'classnames';

import api from 'mastodon/api';
import type { ApiBoyeodonServerStatsJSON } from 'mastodon/api_types/boyeodon_server_stats';

import classes from './server_stats.module.scss';

const REFRESH_INTERVAL = 1000;

const messages = defineMessages({
  cpu: { id: 'boyeodon.server_stats.cpu', defaultMessage: 'CPU' },
  memory: { id: 'boyeodon.server_stats.memory', defaultMessage: 'Memory' },
  disk: { id: 'boyeodon.server_stats.disk', defaultMessage: 'Disk' },
});

export const formatBytes = (bytes: number) => {
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  let value = bytes;
  let unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit += 1;
  }
  return `${value >= 10 || unit === 0 ? Math.round(value) : value.toFixed(1)} ${units[unit]}`;
};

// Ticks on each second boundary, so the seconds never skip
const useNow = () => {
  const [now, setNow] = useState(() => new Date());

  useEffect(() => {
    let timer: ReturnType<typeof setTimeout>;

    const tick = () => {
      const current = new Date();
      setNow(current);
      timer = setTimeout(tick, 1000 - current.getMilliseconds());
    };

    timer = setTimeout(tick, 1000 - new Date().getMilliseconds());
    return () => {
      clearTimeout(timer);
    };
  }, []);

  return now;
};

export const Clock: React.FC = () => {
  const intl = useIntl();
  const now = useNow();

  return (
    <div className={classes.clock}>
      <time dateTime={now.toISOString()} className={classes.time}>
        {intl.formatTime(now, {
          hour: '2-digit',
          minute: '2-digit',
          second: '2-digit',
          hourCycle: 'h23',
        })}
      </time>
      <span className={classes.date}>
        {intl.formatDate(now, {
          year: 'numeric',
          month: 'long',
          day: 'numeric',
          weekday: 'short',
        })}
      </span>
    </div>
  );
};

const level = (percent: number) => {
  if (percent >= 90) return classes.critical;
  if (percent >= 70) return classes.warning;
  return undefined;
};

const UsageBar: React.FC<{
  label: string;
  percent: number;
  detail?: string;
}> = ({ label, percent, detail }) => (
  <div className={classes.metric}>
    <div className={classes.metricHeader}>
      <span>{label}</span>
      <span className={classes.value}>
        {percent.toFixed(0)}%{detail && <small> {detail}</small>}
      </span>
    </div>
    <div
      className={classes.bar}
      role='meter'
      aria-label={label}
      aria-valuemin={0}
      aria-valuemax={100}
      aria-valuenow={Math.round(percent)}
    >
      <div
        className={classNames(classes.fill, level(percent))}
        style={{ width: `${Math.min(100, percent)}%` }}
      />
    </div>
  </div>
);

export const ServerStats: React.FC = () => {
  const intl = useIntl();
  const [stats, setStats] = useState<ApiBoyeodonServerStatsJSON | null>(null);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    let cancelled = false;
    let inFlight = false;

    const load = () => {
      // Skip while hidden, and never stack requests if the server is slow
      if (document.visibilityState === 'hidden' || inFlight) return;
      inFlight = true;

      // Cookie session only: the web app token has no admin scope
      api(false)
        .get<ApiBoyeodonServerStatsJSON>('/api/v1/admin/boyeodon/server_stats')
        .then(({ data }) => {
          if (cancelled) return;
          setStats(data);
          setFailed(false);
        })
        .catch(() => {
          if (!cancelled) setFailed(true);
        })
        .finally(() => {
          inFlight = false;
        });
    };

    load();
    const timer = setInterval(load, REFRESH_INTERVAL);
    document.addEventListener('visibilitychange', load);

    return () => {
      cancelled = true;
      clearInterval(timer);
      document.removeEventListener('visibilitychange', load);
    };
  }, []);

  return (
    <section className={classes.root}>
      <Clock />

      <h2 className={classes.heading}>
        <FormattedMessage
          id='boyeodon.server_stats.title'
          defaultMessage='Server status'
        />
      </h2>

      {failed && !stats && (
        <p className={classes.note}>
          <FormattedMessage
            id='boyeodon.server_stats.unavailable'
            defaultMessage='Unavailable'
          />
        </p>
      )}

      {stats && (
        <>
          {stats.cpu && (
            <UsageBar
              label={intl.formatMessage(messages.cpu)}
              percent={stats.cpu.usage_percent}
              detail={
                stats.load_average
                  ? stats.load_average.map((l) => l.toFixed(2)).join(' ')
                  : undefined
              }
            />
          )}
          {stats.memory && (
            <UsageBar
              label={intl.formatMessage(messages.memory)}
              percent={stats.memory.used_percent}
              detail={`${formatBytes(stats.memory.used_bytes)} / ${formatBytes(stats.memory.total_bytes)}`}
            />
          )}
          {(!stats.cpu || !stats.memory) && (
            <p className={classes.note}>
              <FormattedMessage
                id='boyeodon.server_stats.proc_hidden'
                defaultMessage='CPU and memory usage cannot be read. See dist/boyeodon/mastodon-web-server-stats.conf.'
              />
            </p>
          )}
          {stats.disk && (
            <UsageBar
              label={intl.formatMessage(messages.disk)}
              percent={stats.disk.used_percent}
              detail={`${formatBytes(stats.disk.used_bytes)} / ${formatBytes(stats.disk.total_bytes)}`}
            />
          )}

          <dl className={classes.details}>
            {stats.database_bytes !== null && (
              <>
                <dt>
                  <FormattedMessage
                    id='boyeodon.server_stats.database'
                    defaultMessage='Database'
                  />
                </dt>
                <dd>{formatBytes(stats.database_bytes)}</dd>
              </>
            )}
            {stats.redis_bytes !== null && (
              <>
                <dt>Redis</dt>
                <dd>{formatBytes(stats.redis_bytes)}</dd>
              </>
            )}
            {stats.sidekiq && (
              <>
                <dt>
                  <FormattedMessage
                    id='boyeodon.server_stats.queued_jobs'
                    defaultMessage='Queued jobs'
                  />
                </dt>
                <dd
                  className={classNames(
                    stats.sidekiq.enqueued >= 1000 && classes.warningText,
                  )}
                >
                  {stats.sidekiq.enqueued.toLocaleString()}
                </dd>
              </>
            )}
          </dl>
        </>
      )}
    </section>
  );
};
