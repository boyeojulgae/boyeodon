# frozen_string_literal: true

require 'rails_helper'

# boyeodon
RSpec.describe Boyeodon::OwnStatusesSearchService do
  subject(:service) { described_class.new }

  let(:account) { Fabricate(:account) }
  let(:other_account) { Fabricate(:account) }

  def search(query, limit: 20, offset: 0)
    service.call(query, account, limit: limit, offset: offset)
  end

  describe '#call' do
    let!(:sushi) { Fabricate(:status, account: account, text: '今日はお寿司を食べました') }
    let!(:ramen) { Fabricate(:status, account: account, text: 'Ramen is great') }
    let!(:hidden_cw) { Fabricate(:status, account: account, text: 'spoilers inside', spoiler_text: 'お寿司の話') }

    before do
      Fabricate(:status, account: other_account, text: 'お寿司 from someone else')
    end

    it 'finds Japanese words inside sentences, newest first' do
      expect(search('寿司')).to eq [hidden_cw, sushi]
    end

    it 'ignores case' do
      expect(search('RAMEN')).to eq [ramen]
    end

    it 'requires every word' do
      expect(search('寿司 食べました')).to eq [sushi]
      expect(search('寿司 ramen')).to be_empty
    end

    it 'keeps quoted phrases together' do
      expect(search('"is great"')).to eq [ramen]
      expect(search('"great is"')).to be_empty
    end

    it 'treats % and _ literally' do
      percent = Fabricate(:status, account: account, text: '100% done')

      expect(search('%')).to eq [percent]
      expect(search('_')).to be_empty
    end

    it 'does not return boosts or deleted posts' do
      Fabricate(:status, account: account, reblog: Fabricate(:status, account: other_account, text: 'お寿司 boosted'))
      sushi.discard

      expect(search('寿司')).to eq [hidden_cw]
    end

    it 'pages through the results' do
      expect(search('寿司', limit: 1)).to eq [hidden_cw]
      expect(search('寿司', limit: 1, offset: 1)).to eq [sushi]
    end

    it 'returns nothing for a blank query or without an account' do
      expect(search('  ')).to be_empty
      expect(service.call('寿司', nil, limit: 20)).to be_empty
    end
  end
end
