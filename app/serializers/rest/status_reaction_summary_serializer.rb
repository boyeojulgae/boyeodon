# frozen_string_literal: true

# boyeodon: see StatusReactionSummary.
# Please update `app/javascript/mastodon/api_types/statuses.ts` when making changes to the attributes
class REST::StatusReactionSummarySerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :name, :count

  attribute :url, if: :custom?
  attribute :static_url, if: :custom?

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
