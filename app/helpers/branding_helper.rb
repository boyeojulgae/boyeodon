# frozen_string_literal: true

module BrandingHelper
  # boyeodon: the logo images are the Boyeodon ones (app/javascript/images/logo*.svg)
  def render_logo
    image_tag(frontend_asset_path('images/logo.svg'), alt: 'Boyeodon', class: 'logo logo--icon')
  end

  def logo_as_symbol_icon
    inline_svg_tag 'logo-symbol-icon.svg', class: 'logo logo--icon', view_box: '0 0 79 79'
  end

  def logo_as_symbol_wordmark
    inline_svg_tag 'logo-symbol-wordmark.svg', class: 'logo logo--wordmark', title: 'Boyeodon'
  end
end
