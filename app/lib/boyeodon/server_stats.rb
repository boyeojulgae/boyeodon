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

  CPU_SAMPLE_SECONDS = 0.25

  def initialize(proc_root: '/proc', disk_path: Rails.root.to_s, between_cpu_samples: -> { sleep CPU_SAMPLE_SECONDS })
    @proc_root = proc_root
    @disk_path = disk_path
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
      disk: safely { disk },
      database_bytes: safely { database_bytes },
      redis_bytes: safely { redis.info('memory')['used_memory'].to_i },
      sidekiq: safely { sidekiq },
    }
  end

  # Percentage of non-idle CPU time across all cores during a short sample
  def cpu
    first = read_cpu_times
    @between_cpu_samples.call
    second = read_cpu_times

    total = second[:total] - first[:total]
    idle = second[:idle] - first[:idle]

    {
      cores: Etc.nprocessors,
      usage_percent: total.positive? ? (100.0 * (total - idle) / total).round(1) : 0.0,
    }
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
    }
  end

  def safely
    yield
  rescue => e
    Rails.logger.debug { "Boyeodon::ServerStats: #{e.class}: #{e.message}" }
    nil
  end
end
