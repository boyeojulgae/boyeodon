# frozen_string_literal: true

require 'rails_helper'

# boyeodon
RSpec.describe 'Boyeodon reactions', :inline_jobs do
  let(:user)    { Fabricate(:user) }
  let(:scopes)  { 'write:favourites' }
  let(:token)   { Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: scopes) }
  let(:headers) { { 'Authorization' => "Bearer #{token.token}" } }
  let(:status)  { Fabricate(:status) }

  describe 'POST /api/v1/statuses/:status_id/react' do
    subject { post "/api/v1/statuses/#{status.id}/react", headers: headers, params: { name: name } }

    let(:name) { '🎉' }

    it_behaves_like 'forbidden for wrong scope', 'read read:favourites'

    it 'reacts and returns the status with the reaction' do
      subject

      expect(response).to have_http_status(200)
      expect(response.parsed_body).to include(
        id: status.id.to_s,
        favourited: true,
        favourites_count: 1,
        my_reaction: { name: '🎉' },
        reactions: [{ name: '🎉', count: 1 }]
      )
    end

    context 'with something that is not an emoji' do
      let(:name) { 'not an emoji' }

      it 'returns http unprocessable entity' do
        subject

        expect(response).to have_http_status(422)
        expect(user.account.favourited?(status)).to be false
      end
    end

    context 'without a name' do
      subject { post "/api/v1/statuses/#{status.id}/react", headers: headers }

      it 'returns http bad request' do
        subject

        expect(response).to have_http_status(400)
      end
    end

    context 'with a private status of an account that is not followed' do
      let(:status) { Fabricate(:status, visibility: :private) }

      it 'returns http not found' do
        subject

        expect(response).to have_http_status(404)
      end
    end
  end

  describe 'POST /api/v1/statuses/:status_id/unfavourite after reacting' do
    before { Boyeodon::ReactService.new.call(user.account, status, '🎉') }

    it 'takes the reaction back' do
      post "/api/v1/statuses/#{status.id}/unfavourite", headers: headers

      expect(response).to have_http_status(200)
      expect(response.parsed_body).to include(favourited: false, my_reaction: nil)
      expect(FavouriteReaction.count).to eq 0
    end
  end

  describe 'GET /api/v1/statuses/:id' do
    let(:scopes) { 'read:statuses' }

    it 'shows no reaction of mine for a plain favourite' do
      FavouriteService.new.call(user.account, status)
      get "/api/v1/statuses/#{status.id}", headers: headers

      expect(response.parsed_body).to include(favourited: true, my_reaction: nil)
    end
  end
end
