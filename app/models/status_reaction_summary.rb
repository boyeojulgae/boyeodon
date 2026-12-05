# frozen_string_literal: true

# boyeodon: how many times each emoji reaction (see FavouriteReaction) was
# attached to a status, for display under the post.
class StatusReactionSummary < ActiveModelSerializers::Model
  attributes :name, :count, :custom_emoji

  def self.for_status(status)
    counts = FavouriteReaction
      .joins(:favourite)
      .where(favourites: { status_id: status.id })
      .group(:name, :custom_emoji_id)
      .count
    return [] if counts.empty?

    emojis = CustomEmoji.where(id: counts.keys.filter_map(&:last)).index_by(&:id)

    counts
      .map { |(name, custom_emoji_id), count| new(name: name, count: count, custom_emoji: emojis[custom_emoji_id]) }
      .sort_by { |summary| [-summary.count, summary.name] }
  end

  def custom?
    custom_emoji.present?
  end
end
