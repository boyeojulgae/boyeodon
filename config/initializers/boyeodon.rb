# frozen_string_literal: true

# boyeodon: load the Boyeodon string overrides after the upstream locale files,
# so that they win without editing config/locales (which would conflict on every upstream update).
Rails.application.configure do
  config.i18n.load_path += Rails.root.glob('config/boyeodon/locales/*.yml')
end
