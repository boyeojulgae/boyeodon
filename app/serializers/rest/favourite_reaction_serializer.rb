# frozen_string_literal: true

# boyeodon: an emoji reaction attached to a favourite (see FavouriteReaction).
# Please update `app/javascript/mastodon/api_types/notifications.ts` when making changes to the attributes
class REST::FavouriteReactionSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :account_id, :name

  attribute :url, if: :custom?
  attribute :static_url, if: :custom?

  def account_id
    object.favourite.account_id.to_s
  end

  def url
    full_asset_url(object.custom_emoji.image.url)
  end

  def static_url
    full_asset_url(object.custom_emoji.image.url(:static))
  end

  def custom?
    object.custom?
  end
end
