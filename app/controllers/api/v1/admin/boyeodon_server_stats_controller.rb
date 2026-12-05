# frozen_string_literal: true

# boyeodon: CPU / memory / disk usage of this server, for the admin panel in the web UI
class Api::V1::Admin::BoyeodonServerStatsController < Api::BaseController
  include Authorization

  before_action -> { authorize_if_got_token! :'admin:read' }

  after_action :verify_authorized

  def show
    authorize :dashboard, :index?

    expires_now
    render json: Boyeodon::ServerStats.new.to_h
  end
end
