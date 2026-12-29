# frozen_string_literal: true

require 'etc'
require 'open3'

# boyeodon: a snapshot of how the machine running this server is doing (CPU,
# memory, disk) plus a few Mastodon-specific numbers, for the admin panel.
#
# Linux only: values that cannot be read (e.g. no /proc) are returned as nil
# instead of failing the whole snapshot.
class Boyeodon::ServerStats
  include Redisable

  # Only used when there is no recent previous sample to compare with
  CPU_SAMPLE_SECONDS = 0.25
  # Older than this, the previous CPU sample is not used
  CPU_SAMPLE_MAX_AGE = 1.minute
  # Disk, database, Redis and Sidekiq numbers change slowly and cost more to read
  SLOW_STATS_TTL = 30.seconds

  CPU_SAMPLE_CACHE_KEY = 'boyeodon:server_stats:cpu_sample'
  SLOW_STATS_CACHE_KEY = 'boyeodon:server_stats:slow'
  PROCESSED_SAMPLE_CACHE_KEY = 'boyeodon:server_stats:processed_sample'
  # Jobs per minute are worked out from two readings of Sidekiq's processed
  # counter; readings further apart than this are too old to compare
  PROCESSED_SAMPLE_MAX_AGE = 10.minutes

  def initialize(proc_root: '/proc', disk_path: Rails.root.to_s, cache: Rails.cache, between_cpu_samples: -> { sleep CPU_SAMPLE_SECONDS })
    @proc_root = proc_root
    @disk_path = disk_path
    @cache = cache
    @between_cpu_samples = between_cpu_samples
  end

  def to_h
    {
      sampled_at: Time.now.utc.iso8601,
      uptime_seconds: safely { uptime_seconds },
      load_average: safely { load_average },
      cpu: safely { cpu },
      memory: safely { memory },
      swap: safely { swap },
    }.merge(slow_stats)
  end

  # Percentage of non-idle CPU time across all cores since the previous call
  # (shared between all web processes through the cache), so that frequent
  # polling gives a running figure without waiting. Without a recent previous
  # sample, measure over a short pause instead.
  def cpu
    previous = @cache.read(CPU_SAMPLE_CACHE_KEY)
    current = read_cpu_times.merge(at: Time.now.to_f)

    unless previous && current[:total] > previous[:total] && current[:at] - previous[:at] <= CPU_SAMPLE_MAX_AGE.to_f
      previous = current
      @between_cpu_samples.call
      current = read_cpu_times.merge(at: Time.now.to_f)
    end

    @cache.write(CPU_SAMPLE_CACHE_KEY, current, expires_in: CPU_SAMPLE_MAX_AGE)

    total = current[:total] - previous[:total]
    idle = current[:idle] - previous[:idle]

    {
      cores: Etc.nprocessors,
      usage_percent: total.positive? ? (100.0 * (total - idle) / total).round(1) : 0.0,
    }
  end

  def slow_stats
    @cache.fetch(SLOW_STATS_CACHE_KEY, expires_in: SLOW_STATS_TTL) do
      {
        disk: safely { disk },
        database_bytes: safely { database_bytes },
        redis_bytes: safely { redis.info('memory')['used_memory'].to_i },
        sidekiq: safely { sidekiq },
      }
    end
  end

  def memory
    info = meminfo
    total = info.fetch('MemTotal')
    available = info.fetch('MemAvailable')

    usage(total, total - available)
  end

  def swap
    info = meminfo
    total = info.fetch('SwapTotal')

    usage(total, total - info.fetch('SwapFree'))
  end

  def disk
    output, status = Open3.capture2('df', '-Pk', @disk_path)
    raise "df failed: #{status}" unless status.success?

    # Filesystem 1024-blocks Used Available Capacity Mounted-on
    fields = output.lines.last.split
    total = fields[1].to_i * 1024
    used = fields[2].to_i * 1024

    usage(total, used).merge(mount_point: fields[5])
  end

  def load_average
    read('loadavg').split.first(3).map(&:to_f)
  end

  def uptime_seconds
    read('uptime').split.first.to_f.round
  end

  private

  def read(name)
    File.read(File.join(@proc_root, name))
  end

  # Values in /proc/meminfo are in kB
  def meminfo
    @meminfo ||= read('meminfo').lines.to_h do |line|
      key, value = line.split(':', 2)
      [key, value.to_i * 1024]
    end
  end

  def read_cpu_times
    # cpu  user nice system idle iowait irq softirq steal guest guest_nice
    values = read('stat').lines.first.split.drop(1).map(&:to_i)
    idle = values[3] + values.fetch(4, 0)
    # guest time is already counted in user time
    { total: values.first(8).sum, idle: idle }
  end

  def usage(total, used)
    {
      total_bytes: total,
      used_bytes: used,
      used_percent: total.positive? ? (100.0 * used / total).round(1) : 0.0,
    }
  end

  def database_bytes
    ActiveRecord::Base.connection.select_value('SELECT pg_database_size(current_database())').to_i
  end

  def sidekiq
    stats = Sidekiq::Stats.new

    {
      processes: stats.processes_size,
      busy: stats.workers_size,
      enqueued: stats.enqueued,
      retries: stats.retry_size,
      dead: stats.dead_size,
      default_latency_seconds: Sidekiq::Queue.new('default').latency.round(1),
      processed: stats.processed,
      processed_per_minute: processed_per_minute(stats.processed),
    }
  end

  # Jobs finished per minute since the previous reading (at most every
  # SLOW_STATS_TTL, shared between processes through the cache), or nil until
  # there are two readings to compare.
  def processed_per_minute(processed, now: Time.now.to_f)
    previous = @cache.read(PROCESSED_SAMPLE_CACHE_KEY)
    @cache.write(PROCESSED_SAMPLE_CACHE_KEY, { processed: processed, at: now }, expires_in: PROCESSED_SAMPLE_MAX_AGE)

    return if previous.nil?

    elapsed = now - previous[:at]
    return unless elapsed.positive? && elapsed <= PROCESSED_SAMPLE_MAX_AGE.to_f && processed >= previous[:processed]

    ((processed - previous[:processed]) * 60 / elapsed).round
  end

  def safely
    yield
  rescue => e
    Rails.logger.debug { "Boyeodon::ServerStats: #{e.class}: #{e.message}" }
    nil
  end
end
