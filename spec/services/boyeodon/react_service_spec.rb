# frozen_string_literal: true

require 'rails_helper'

# boyeodon
RSpec.describe Boyeodon::ReactService do
  subject { described_class.new }

  let(:sender) { Fabricate(:account, username: 'alice') }

  describe 'on a local status' do
    let(:status) { Fabricate(:status, account: Fabricate(:account)) }

    it 'favourites the status with the emoji attached' do
      favourite = subject.call(sender, status, '👍')

      expect(favourite).to be_persisted
      expect(favourite.reaction).to have_attributes(name: '👍', custom_emoji: nil)
      expect(StatusReactionSummary.for_status(status).map { |s| [s.name, s.count] }).to eq [['👍', 1]]
    end

    it 'refuses a Unicode character that is not an emoji' do
      expect { subject.call(sender, status, 'あ') }.to raise_error(described_class::InvalidReactionError)
    end

    it 'accepts a local custom emoji, with or without colons' do
      emoji = Fabricate(:custom_emoji, shortcode: 'blobcat')

      expect(subject.call(sender, status, ':blobcat:').reaction).to have_attributes(name: 'blobcat', custom_emoji: emoji)
    end

    it 'refuses an unknown custom emoji' do
      expect { subject.call(sender, status, 'nosuchemoji') }.to raise_error(described_class::InvalidReactionError)
      expect(sender.favourited?(status)).to be false
    end

    it 'refuses something that is not an emoji' do
      expect { subject.call(sender, status, 'hello world') }.to raise_error(described_class::InvalidReactionError)
    end

    it 'does nothing when the same reaction is sent again' do
      first = subject.call(sender, status, '👍')

      expect(subject.call(sender, status, '👍')).to eq first
      expect(status.favourites.count).to eq 1
    end

    it 'replaces an earlier reaction' do
      subject.call(sender, status, '👍')
      subject.call(sender, status, '🎉')

      expect(status.favourites.count).to eq 1
      expect(status.favourites.first.reaction.name).to eq '🎉'
      expect(status.reload.favourites_count).to eq 1
    end

    it 'turns a plain favourite into a reaction' do
      FavouriteService.new.call(sender, status)
      subject.call(sender, status, '🎉')

      expect(status.favourites.sole.reaction.name).to eq '🎉'
    end
  end

  describe 'on a remote ActivityPub status' do
    let(:bob) { Fabricate(:account, protocol: :activitypub, username: 'bob', domain: 'example.com', inbox_url: 'http://example.com/inbox') }
    let(:status) { Fabricate(:status, account: bob) }

    before do
      stub_request(:post, 'http://example.com/inbox').to_return(status: 200, body: '', headers: {})
    end

    it 'sends a Like that carries the emoji the way Misskey does', :inline_jobs do
      subject.call(sender, status, '👍')

      expect(a_request(:post, 'http://example.com/inbox').with do |request|
        json = JSON.parse(request.body)
        json['type'] == 'Like' && json['content'] == '👍' && json['_misskey_reaction'] == '👍'
      end).to have_been_made.once
    end

    it 'sends the custom emoji image along with a custom emoji reaction', :inline_jobs do
      Fabricate(:custom_emoji, shortcode: 'blobcat')
      subject.call(sender, status, 'blobcat')

      expect(a_request(:post, 'http://example.com/inbox').with do |request|
        json = JSON.parse(request.body)
        json['content'] == ':blobcat:' && json['tag'].first['type'] == 'Emoji' && json['tag'].first['name'] == ':blobcat:'
      end).to have_been_made.once
    end

    it 'undoes the earlier reaction first and sends the new one a little later' do
      freeze_time
      subject.call(sender, status, '👍')

      expect { subject.call(sender, status, '🎉') }
        .to enqueue_sidekiq_job(ActivityPub::DeliveryWorker).with(include('"type":"Undo"'), sender.id, 'http://example.com/inbox')
        .and enqueue_sidekiq_job(ActivityPub::DeliveryWorker).with(include('"content":"🎉"'), sender.id, 'http://example.com/inbox').in(described_class::REPLACE_DELIVERY_DELAY)
    end
  end
end
