# frozen_string_literal: true

# boyeodon: favourite a status with an emoji reaction (see Boyeodon::ReactService).
#
#   POST /api/v1/statuses/:status_id/react  name=👍  (or name=blobcat for a local custom emoji)
#
# To take the reaction back, use the usual POST /api/v1/statuses/:status_id/unfavourite.
class Api::V1::Statuses::BoyeodonReactionsController < Api::V1::Statuses::BaseController
  before_action -> { doorkeeper_authorize! :write, :'write:favourites' }
  before_action :require_user!

  def create
    Boyeodon::ReactService.new.call(current_account, @status, params.require(:name))
    render json: @status.reload, serializer: REST::StatusSerializer
  rescue Boyeodon::ReactService::InvalidReactionError => e
    render json: { error: e.message }, status: 422
  end
end
