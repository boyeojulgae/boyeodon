# frozen_string_literal: true

# boyeodon: store still JPEG / PNG images as WebP, which is usually noticeably
# smaller at the same visual quality, to cut object storage costs (e.g. Wasabi).
#
# Set BOYEODON_WEBP in .env.production:
#   all    - convert uploads from local users and cached copies of remote media
#   remote - only cached copies of remote media, avatars, headers and link previews
#   off    - (default) keep the original formats, as upstream Mastodon does
#
# Only newly stored files are affected. Animated images (GIF) and images that
# are already WebP are left alone. Avatars and headers of local accounts are
# never converted, because their media type is advertised to other servers.
module Boyeodon::Webp
  CONVERTIBLE_CONTENT_TYPES = %w(image/jpeg image/png).freeze
  QUALITY = 85

  module_function

  def mode
    ENV.fetch('BOYEODON_WEBP', 'off')
  end

  def convert?(content_type, local:)
    return false unless CONVERTIBLE_CONTENT_TYPES.include?(content_type)

    case mode
    when 'all' then true
    when 'remote' then !local
    else false
    end
  end

  # Returns the Paperclip styles with the given ones saved as WebP
  def styles(styles, content_type:, local:, only: %i(original small))
    return styles unless convert?(content_type, local: local)

    styles.to_h do |name, style|
      next [name, style] unless only.include?(name)

      [name, style.merge(format: 'webp', content_type: 'image/webp')]
    end
  end
end
