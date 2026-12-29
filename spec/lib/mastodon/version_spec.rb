# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Mastodon::Version do
  describe '.build_metadata' do
    before { allow(described_class).to receive(:version_configuration).and_return({ metadata: metadata }) }

    context 'when no metadata is configured' do
      let(:metadata) { nil }

      it 'uses the Boyeodon version' do
        expect(described_class.build_metadata).to eq "boyeodon.#{described_class.boyeodon}"
        expect(described_class.to_s).to eq "#{described_class.to_a.join('.')}+boyeodon.#{described_class.boyeodon}"
      end
    end

    context 'when the legacy "boyeodon" metadata is configured' do
      let(:metadata) { 'boyeodon' }

      it 'uses the Boyeodon version' do
        expect(described_class.build_metadata).to eq "boyeodon.#{described_class.boyeodon}"
      end
    end

    context 'when extra metadata is configured' do
      let(:metadata) { 'abc123' }

      it 'appends it after the Boyeodon version' do
        expect(described_class.build_metadata).to eq "boyeodon.#{described_class.boyeodon}.abc123"
      end
    end
  end

  describe '.gem_version' do
    it 'reports the upstream Mastodon version' do
      expect(described_class.gem_version.to_s).to eq described_class.to_a.join('.')
    end
  end
end
