# frozen_string_literal: true

require 'rails_helper'

# boyeodon
RSpec.describe I18n, 'with the Boyeodon overrides' do
  it 'overrides upstream strings' do
    expect(I18n.t('settings.back', locale: :en)).to eq 'Back to Boyeodon'
    expect(I18n.t('settings.back', locale: :ja)).to eq 'Boyeodonに戻る'
    expect(I18n.t('user_mailer.welcome.subject', locale: :ja)).to eq 'Boyeodonへようこそ'
  end

  it 'keeps interpolations working' do
    expect(I18n.t('about.hosted_on', domain: 'example.com', locale: :en)).to eq 'Boyeodon hosted on example.com'
  end

  it 'leaves other strings untouched' do
    expect(I18n.t('auth.logout', locale: :en)).to eq 'Logout'
  end
end
