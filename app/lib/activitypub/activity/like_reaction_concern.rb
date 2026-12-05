# frozen_string_literal: true

# boyeodon: keep the emoji that Misskey (and compatible software) attaches to a
# Like activity, instead of discarding it.
#
# Misskey sends reactions as:
#
#   { "type": "Like", "content": ":blobcat:", "_misskey_reaction": ":blobcat:",
#     "tag": [{ "type": "Emoji", "name": ":blobcat:", "icon": { "url": "..." } }] }
#
# or with a Unicode emoji in `content` / `_misskey_reaction`. A Like without
# any recognisable emoji is stored as a plain favourite, as before.
module ActivityPub::Activity::LikeReactionConcern
  extend ActiveSupport::Concern

  # :shortcode: or :shortcode@host: (the latter is a third-party emoji, sent without an image)
  CUSTOM_EMOJI_REACTION_RE = /\A:(?<shortcode>[a-zA-Z0-9_]+)(?:@(?<host>[^:\s]+))?:\z/
  VARIATION_SELECTOR = "\u{FE0F}"

  private

  def store_reaction(favourite)
    raw = raw_reaction
    return if raw.nil?

    if (match = CUSTOM_EMOJI_REACTION_RE.match(raw))
      shortcode = match[:shortcode]
      FavouriteReaction.create(favourite: favourite, name: shortcode, custom_emoji: reaction_custom_emoji(shortcode, match[:host]))
    elsif (name = supported_unicode_emoji(raw))
      FavouriteReaction.create(favourite: favourite, name: name)
    end
  rescue => e
    # A broken reaction must never prevent the favourite itself from being recorded
    Rails.logger.warn "Error storing reaction for favourite #{favourite.id}: #{e.class}: #{e.message}"
    nil
  end

  def raw_reaction
    value = @json['_misskey_reaction'].presence || @json['content'].presence
    return unless value.is_a?(String)

    value = value.strip
    value if value.present? && value.length <= FavouriteReaction::NAME_MAX_LENGTH
  end

  def supported_unicode_emoji(value)
    candidates = [value, "#{value}#{VARIATION_SELECTOR}", value.delete(VARIATION_SELECTOR)]
    candidates.find { |candidate| ReactionValidator::SUPPORTED_EMOJIS.include?(candidate) }
  end

  def reaction_custom_emoji(shortcode, host)
    # Third-party emoji (":name@other.host:") come without an image; use it only if we already know it
    return CustomEmoji.find_by(shortcode: shortcode, domain: host, disabled: false) if host.present? && host != '.'

    tag = reaction_emoji_tag(shortcode)
    emoji = CustomEmoji.find_by(shortcode: shortcode, domain: @account.domain)
    emoji = fetch_reaction_emoji(tag, emoji) if tag.present? && !DomainBlock.reject_media?(@account.domain)
    emoji unless emoji.nil? || emoji.disabled?
  end

  def reaction_emoji_tag(shortcode)
    as_array(@json['tag']).find do |tag|
      tag.is_a?(Hash) && equals_or_includes?(tag['type'], 'Emoji') && tag['name']&.delete(':') == shortcode
    end
  end

  # Same rules as ActivityPub::Activity::Create#process_emoji
  def fetch_reaction_emoji(tag, emoji)
    parser = ActivityPub::Parser::CustomEmojiParser.new(tag)
    return emoji if parser.shortcode.blank? || parser.image_remote_url.blank?
    return emoji unless emoji.nil? || parser.image_remote_url != emoji.image_remote_url || (parser.updated_at && parser.updated_at >= emoji.updated_at)

    emoji ||= CustomEmoji.new(domain: @account.domain, shortcode: parser.shortcode, uri: parser.uri)
    emoji.image_remote_url = parser.image_remote_url
    return emoji if emoji.save

    emoji.persisted? ? emoji.reload : nil
  rescue Seahorse::Client::NetworkingError => e
    Rails.logger.warn "Error storing reaction emoji: #{e}"
    emoji&.persisted? ? emoji : nil
  end
end
