# frozen_string_literal: true

# == Schema Information
#
# Table name: favourite_reactions
#
#  id              :bigint(8)        not null, primary key
#  name            :string           default(""), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  custom_emoji_id :bigint(8)
#  favourite_id    :bigint(8)        not null
#

# boyeodon: the emoji attached to a Like received over ActivityPub.
#
# `name` is either a Unicode emoji (e.g. "👍") or the shortcode of a custom
# emoji without colons (e.g. "blobcat"). When the custom emoji's image could be
# fetched, `custom_emoji` points to it.
class FavouriteReaction < ApplicationRecord
  NAME_MAX_LENGTH = 100

  belongs_to :favourite, inverse_of: :reaction
  belongs_to :custom_emoji, optional: true

  validates :name, presence: true, length: { maximum: NAME_MAX_LENGTH }

  def custom?
    custom_emoji.present?
  end

  # The reaction `account_id` attached to their favourite of `status_id`, as
  # shown in the status JSON (`my_reaction`), or nil
  def self.json_for(account_id, status_id)
    reaction = includes(:custom_emoji).joins(:favourite).find_by(favourites: { account_id: account_id, status_id: status_id })
    return if reaction.nil?

    summary = StatusReactionSummary.new(name: reaction.name, count: 1, custom_emoji: reaction.custom_emoji)
    REST::StatusReactionSummarySerializer.new(summary).as_json.except(:count)
  end
end
