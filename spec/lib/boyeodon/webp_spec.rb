# frozen_string_literal: true

require 'rails_helper'

# boyeodon
RSpec.describe Boyeodon::Webp do
  describe '.convert?' do
    it 'is off by default, like upstream Mastodon' do
      expect(described_class.convert?('image/jpeg', local: false)).to be false
    end

    context 'with BOYEODON_WEBP=all' do
      before { allow(described_class).to receive(:mode).and_return('all') }

      it 'converts still JPEG and PNG images' do
        expect(described_class.convert?('image/jpeg', local: true)).to be true
        expect(described_class.convert?('image/png', local: false)).to be true
      end

      it 'leaves animations and WebP alone' do
        expect(described_class.convert?('image/gif', local: true)).to be false
        expect(described_class.convert?('image/webp', local: true)).to be false
      end
    end

    context 'with BOYEODON_WEBP=remote' do
      before { allow(described_class).to receive(:mode).and_return('remote') }

      it 'only converts remote media' do
        expect(described_class.convert?('image/jpeg', local: false)).to be true
        expect(described_class.convert?('image/jpeg', local: true)).to be false
      end
    end
  end

  describe '.styles' do
    let(:styles) { { original: { pixels: 100 }, small: { pixels: 10 }, static: { format: 'png' } } }

    before { allow(described_class).to receive(:mode).and_return('all') }

    it 'saves the chosen styles as WebP' do
      expect(described_class.styles(styles, content_type: 'image/jpeg', local: true, only: [:original])).to eq(
        original: { pixels: 100, format: 'webp', content_type: 'image/webp' },
        small: { pixels: 10 },
        static: { format: 'png' }
      )
    end

    it 'returns the styles unchanged when not converting' do
      expect(described_class.styles(styles, content_type: 'image/gif', local: true)).to eq styles
    end
  end

  describe 'storing images', :attachment_processing do
    def webp?(path)
      header = File.binread(path, 12)
      header.start_with?('RIFF') && header[8, 4] == 'WEBP'
    end

    context 'with BOYEODON_WEBP=all' do
      before { allow(described_class).to receive(:mode).and_return('all') }

      it 'stores uploaded JPEG media as WebP' do
        media = Fabricate(:media_attachment, file: attachment_fixture('600x400.jpeg'))

        expect(media).to have_attributes(file_content_type: 'image/webp', file_file_name: end_with('.webp'))
        expect(webp?(media.file.path(:original))).to be true
        expect(webp?(media.file.path(:small))).to be true
        expect(media.file.meta.deep_symbolize_keys).to include(original: include(width: 600, height: 400))
      end

      it 'keeps animated GIFs as they are handled upstream' do
        media = Fabricate(:media_attachment, file: attachment_fixture('avatar.gif'))

        expect(media.file_content_type).to eq 'video/mp4'
      end
    end

    context 'with BOYEODON_WEBP=remote' do
      before { allow(described_class).to receive(:mode).and_return('remote') }

      it 'keeps media uploaded by local users as they are' do
        media = Fabricate(:media_attachment, file: attachment_fixture('600x400.jpeg'))

        expect(media.file_content_type).to eq 'image/jpeg'
      end

      it 'stores link preview images as WebP' do
        card = Fabricate(:preview_card)

        expect(card).to have_attributes(image_content_type: 'image/webp', image_file_name: end_with('.webp'))
        expect(webp?(card.image.path(:original))).to be true
        expect(card.image.url(:original)).to end_with('.webp')
      end

      it 'stores avatars of remote accounts as WebP, but not of local ones' do
        remote = Fabricate(:account, domain: 'example.com', avatar: attachment_fixture('attachment.jpg'))
        local = Fabricate(:account, avatar: attachment_fixture('attachment.jpg'))

        expect(remote).to have_attributes(avatar_content_type: 'image/webp', avatar_file_name: end_with('.webp'))
        expect(webp?(remote.avatar.path(:original))).to be true
        expect(local.avatar_content_type).to eq 'image/jpeg'
      end
    end

    context 'when the setting is turned off afterwards' do
      it 'keeps serving the converted files under the same name' do
        allow(described_class).to receive(:mode).and_return('remote')
        card = Fabricate(:preview_card)
        url = card.image.url(:original)

        allow(described_class).to receive(:mode).and_return('off')

        expect(PreviewCard.find(card.id).image.url(:original)).to eq url
      end
    end
  end
end
