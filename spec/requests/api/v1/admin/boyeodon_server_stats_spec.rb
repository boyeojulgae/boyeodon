# frozen_string_literal: true

require 'rails_helper'

# boyeodon
RSpec.describe 'Admin Boyeodon server stats' do
  include_context 'with API authentication', user_fabricator: :admin_user

  before do
    allow(Boyeodon::ServerStats).to receive(:new).and_return(instance_double(Boyeodon::ServerStats, to_h: { cpu: { usage_percent: 12.5 } }))
  end

  describe 'GET /api/v1/admin/boyeodon/server_stats' do
    context 'without a token' do
      it 'returns http forbidden' do
        get '/api/v1/admin/boyeodon/server_stats'

        expect(response).to have_http_status(403)
      end
    end

    context 'with an admin and the admin:read scope' do
      let(:scopes) { 'admin:read' }

      it 'returns the stats' do
        get '/api/v1/admin/boyeodon/server_stats', headers: headers

        expect(response).to have_http_status(200)
        expect(response.parsed_body).to eq('cpu' => { 'usage_percent' => 12.5 })
      end
    end

    context 'with a regular user' do
      let(:user) { Fabricate(:user) }
      let(:scopes) { 'admin:read' }

      it 'returns http forbidden' do
        get '/api/v1/admin/boyeodon/server_stats', headers: headers

        expect(response).to have_http_status(403)
      end
    end
  end
end
