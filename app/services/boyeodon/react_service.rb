# frozen_string_literal: true

# boyeodon: favourite a status with an emoji reaction attached.
#
# A reaction is a favourite plus a FavouriteReaction, the same way reactions
# received from Misskey are stored. Remote servers get a Like carrying the
# emoji (see ActivityPub::LikeSerializer): Misskey shows the emoji, Mastodon and
# other software count it as a favourite.
#
# Each account has at most one reaction per status, like on Misskey. Reacting
# again with another emoji replaces the previous one (or the plain favourite).
class Boyeodon::ReactService < FavouriteService
  class InvalidReactionError < StandardError; end

  VARIATION_SELECTOR = "\u{FE0F}"

  # When replacing an existing favourite, the Undo for it is delivered first;
  # wait a little before sending the new Like so that it does not overtake the
  # Undo (Misskey undoes reactions by account and note, not by activity id).
  REPLACE_DELIVERY_DELAY = 30.seconds

  # @param [Account] account
  # @param [Status] status
  # @param [String] name Unicode emoji ("👍") or shortcode of a local custom emoji ("blobcat" or ":blobcat:")
  # @return [Favourite]
  def call(account, status, name)
    authorize_with account, status, :favourite?

    emoji_name, custom_emoji = resolve(name)
    existing = Favourite.find_by(account: account, status: status)

    return existing if existing && same_reaction?(existing, emoji_name, custom_emoji)

    @replacing = existing.present?
    if @replacing
      UnfavouriteService.new.call(account, status)
      # The counters were changed through another copy of the status; read them again
      # so that the new favourite does not write back the old count
      status.reload
    end

    favourite = ApplicationRecord.transaction do
      Favourite.create!(account: account, status: status).tap do |fav|
        fav.create_reaction!(name: emoji_name, custom_emoji: custom_emoji)
      end
    end

    Trends.statuses.register(status)
    create_notification(favourite)
    increment_statistics

    favourite
  end

  private

  def resolve(name)
    value = name.to_s.strip
    raise InvalidReactionError, 'Reaction is empty' if value.empty?

    shortcode = value.delete_prefix(':').delete_suffix(':')

    if shortcode.match?(/\A[a-zA-Z0-9_]+\z/)
      emoji = CustomEmoji.local.enabled.find_by(shortcode: shortcode)
      raise InvalidReactionError, "Unknown custom emoji: #{shortcode}" if emoji.nil?

      return [emoji.shortcode, emoji]
    end

    unicode = [value, "#{value}#{VARIATION_SELECTOR}", value.delete(VARIATION_SELECTOR)].find { |candidate| ReactionValidator::SUPPORTED_EMOJIS.include?(candidate) }
    raise InvalidReactionError, "Unsupported emoji: #{value}" if unicode.nil?

    [unicode, nil]
  end

  def same_reaction?(favourite, emoji_name, custom_emoji)
    reaction = favourite.reaction
    reaction.present? && reaction.name == emoji_name && reaction.custom_emoji_id == custom_emoji&.id
  end

  def create_notification(favourite)
    status = favourite.status

    if status.account.local?
      LocalNotificationWorker.perform_async(status.account_id, favourite.id, 'Favourite', 'favourite')
    elsif status.account.activitypub?
      json = build_json(favourite)

      if @replacing
        ActivityPub::DeliveryWorker.perform_in(REPLACE_DELIVERY_DELAY, json, favourite.account_id, status.account.inbox_url)
      else
        ActivityPub::DeliveryWorker.perform_async(json, favourite.account_id, status.account.inbox_url)
      end
    end
  end
end
