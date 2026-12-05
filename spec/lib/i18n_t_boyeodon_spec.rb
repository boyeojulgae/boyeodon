# frozen_string_literal: true

require 'rails_helper'

# boyeodon
RSpec.describe I18n, '.t' do
  it 'returns the Boyeodon overrides for upstream strings' do
    expect(described_class.t('settings.back', locale: :en)).to eq 'Back to Boyeodon'
    expect(described_class.t('settings.back', locale: :ja)).to eq 'Boyeodonに戻る'
    expect(described_class.t('user_mailer.welcome.subject', locale: :ja)).to eq 'Boyeodonへようこそ'
  end

  it 'keeps interpolations working' do
    expect(described_class.t('about.hosted_on', domain: 'example.com', locale: :en)).to eq 'Boyeodon hosted on example.com'
  end

  it 'leaves other strings untouched' do
    expect(described_class.t('auth.logout', locale: :en)).to eq 'Logout'
  end
end
