# frozen_string_literal: true

require 'rails_helper'

# boyeodon
RSpec.describe Boyeodon::ServerStats do
  subject(:server_stats) { described_class.new(proc_root: proc_root, disk_path: Dir.tmpdir, cache: cache, between_cpu_samples: second_cpu_sample) }

  let(:cache) { ActiveSupport::Cache::MemoryStore.new }

  let(:proc_root) { Dir.mktmpdir }
  # The CPU is sampled twice; simulate time passing in between
  let(:second_cpu_sample) { -> { File.write(File.join(proc_root, 'stat'), "cpu  250 0 150 1250 150 0 0 0 0 0\n") } }

  before do
    File.write(File.join(proc_root, 'loadavg'), "0.52 0.48 0.40 2/345 12345\n")
    File.write(File.join(proc_root, 'uptime'), "93784.12 180000.00\n")
    File.write(File.join(proc_root, 'meminfo'), <<~MEMINFO)
      MemTotal:        4000000 kB
      MemFree:          500000 kB
      MemAvailable:    3000000 kB
      SwapTotal:       2000000 kB
      SwapFree:        1500000 kB
    MEMINFO
    # cpu user nice system idle iowait irq softirq steal
    File.write(File.join(proc_root, 'stat'), "cpu  100 0 100 700 100 0 0 0 0 0\n")
  end

  after { FileUtils.remove_entry(proc_root) }

  describe '#to_h' do
    it 'reports the machine usage' do
      expect(server_stats.to_h).to include(
        uptime_seconds: 93_784,
        load_average: [0.52, 0.48, 0.4],
        # 800 jiffies elapsed, 600 of them idle (idle + iowait)
        cpu: include(usage_percent: 25.0, cores: be_positive),
        memory: { total_bytes: 4_096_000_000, used_bytes: 1_024_000_000, used_percent: 25.0 },
        swap: { total_bytes: 2_048_000_000, used_bytes: 512_000_000, used_percent: 25.0 },
        disk: include(total_bytes: be_positive, used_percent: be_between(0, 100)),
        database_bytes: be_positive
      )
    end

    it 'reports the job queue' do
      expect(server_stats.to_h[:sidekiq]).to include(:processes, :enqueued, :retries, :dead, :processed, :processed_per_minute)
    end

    context 'when polled again' do
      before { server_stats.to_h }

      it 'measures the CPU since the previous call, without pausing' do
        File.write(File.join(proc_root, 'stat'), "cpu  450 0 150 1250 150 0 0 0 0 0\n")
        no_pause = described_class.new(proc_root: proc_root, disk_path: Dir.tmpdir, cache: cache, between_cpu_samples: -> { raise 'should not pause' })

        # since the previous sample: 200 jiffies, all busy
        expect(no_pause.to_h[:cpu]).to include(usage_percent: 100.0)
      end

      it 'reuses the slow numbers for a while' do
        allow(ActiveRecord::Base.connection).to receive(:select_value).and_call_original

        server_stats.to_h

        expect(ActiveRecord::Base.connection).to_not have_received(:select_value)
      end
    end

    context 'when /proc is not available' do
      let(:proc_root) { Dir.mktmpdir }

      before { FileUtils.rm(Dir.glob(File.join(proc_root, '*'))) }

      it 'returns nil for what it cannot read instead of failing' do
        expect(server_stats.to_h).to include(cpu: nil, memory: nil, load_average: nil, uptime_seconds: nil)
      end
    end
  end

  describe '#processed_per_minute' do
    it 'is unknown until there is an earlier reading' do
      expect(server_stats.send(:processed_per_minute, 1000, now: 0.0)).to be_nil
    end

    it 'counts the jobs finished per minute since the earlier reading' do
      server_stats.send(:processed_per_minute, 1000, now: 0.0)

      # 210 jobs in 30 seconds
      expect(server_stats.send(:processed_per_minute, 1210, now: 30.0)).to eq 420
    end

    it 'ignores a reading that is too old' do
      server_stats.send(:processed_per_minute, 1000, now: 0.0)

      expect(server_stats.send(:processed_per_minute, 5000, now: 11.minutes.to_f)).to be_nil
    end

    it 'ignores a counter that went back (e.g. after Sidekiq stats were reset)' do
      server_stats.send(:processed_per_minute, 1000, now: 0.0)

      expect(server_stats.send(:processed_per_minute, 10, now: 30.0)).to be_nil
    end
  end
end
