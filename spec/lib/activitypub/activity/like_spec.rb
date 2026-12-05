# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ActivityPub::Activity::Like do
  let(:sender)    { Fabricate(:account, domain: 'misskey.example') }
  let(:recipient) { Fabricate(:account) }
  let(:status)    { Fabricate(:status, account: recipient) }

  let(:json) do
    {
      '@context': 'https://www.w3.org/ns/activitystreams',
      id: 'foo',
      type: 'Like',
      actor: ActivityPub::TagManager.instance.uri_for(sender),
      object: ActivityPub::TagManager.instance.uri_for(status),
    }.with_indifferent_access
  end

  describe '#perform' do
    subject { described_class.new(json, sender) }

    let(:favourite) { status.favourites.find_by(account: sender) }

    before do
      stub_request(:get, 'https://misskey.example/files/blobcat.png').to_return(body: attachment_fixture('emojo.png'))
      subject.perform
    end

    it 'creates a favourite from sender to status' do
      expect(sender.favourited?(status)).to be true
    end

    it 'does not create a reaction for a plain Like' do
      expect(favourite.reaction).to be_nil
    end

    # boyeodon: Misskey emoji reactions
    context 'with a Misskey Unicode emoji reaction' do
      let(:json) { super().merge(content: '👍', _misskey_reaction: '👍') }

      it 'stores the emoji with the favourite' do
        expect(favourite.reaction).to have_attributes(name: '👍', custom_emoji: nil)
      end
    end

    context 'with a Unicode emoji only in content' do
      let(:json) { super().merge(content: '🍮') }

      it 'stores the emoji with the favourite' do
        expect(favourite.reaction).to have_attributes(name: '🍮')
      end
    end

    context 'with text that is not an emoji' do
      let(:json) { super().merge(content: 'hello', _misskey_reaction: 'hello') }

      it 'records a plain favourite' do
        expect(sender.favourited?(status)).to be true
        expect(favourite.reaction).to be_nil
      end
    end

    context 'with a Misskey custom emoji reaction' do
      let(:json) do
        super().merge(
          content: ':blobcat:',
          _misskey_reaction: ':blobcat:',
          tag: [
            {
              id: 'https://misskey.example/emojis/blobcat',
              type: 'Emoji',
              name: ':blobcat:',
              updated: '2026-01-01T00:00:00.000Z',
              icon: { type: 'Image', mediaType: 'image/png', url: 'https://misskey.example/files/blobcat.png' },
            },
          ]
        )
      end

      before do
        # A second reaction with the same emoji, from another account of the same server
        other = Fabricate(:account, domain: 'misskey.example')
        described_class.new(json.merge(id: 'bar', actor: ActivityPub::TagManager.instance.uri_for(other)), other).perform
      end

      it 'stores the emoji and fetches its image' do
        expect(favourite.reaction)
          .to have_attributes(name: 'blobcat', custom_emoji: have_attributes(shortcode: 'blobcat', domain: 'misskey.example'))
      end

      it 'reuses the already fetched emoji' do
        expect(CustomEmoji.where(shortcode: 'blobcat', domain: 'misskey.example').count).to eq 1
      end
    end

    context 'with a third-party custom emoji we do not know' do
      let(:json) { super().merge(content: ':neko@other.example:', _misskey_reaction: ':neko@other.example:') }

      it 'stores the shortcode without an image' do
        expect(favourite.reaction).to have_attributes(name: 'neko', custom_emoji: nil)
      end
    end
  end

  describe 'undoing a reaction' do
    let(:json) { super().merge(content: '👍', _misskey_reaction: '👍') }

    it 'removes the reaction together with the favourite' do
      described_class.new(json, sender).perform
      favourite = status.favourites.find_by(account: sender)

      expect { favourite.destroy! }
        .to change(FavouriteReaction, :count).by(-1)
    end
  end
end
