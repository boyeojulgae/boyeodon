# frozen_string_literal: true

class ActivityPub::LikeSerializer < ActivityPub::Serializer
  attributes :id, :type, :actor
  attribute :virtual_object, key: :object

  # boyeodon: a Like that carries an emoji reaction (see FavouriteReaction) is
  # sent the way Misskey sends one, so that Misskey and compatible software show
  # the emoji. Software that does not know about reactions sees a plain Like.
  context_extensions :misskey_reaction, :emoji
  attribute :reaction_content, key: :content, if: :reaction?
  attribute :reaction_content, key: :_misskey_reaction, if: :reaction?
  has_many :reaction_emojis, key: :tag, serializer: ActivityPub::EmojiSerializer, if: :custom_reaction?

  def id
    [ActivityPub::TagManager.instance.uri_for(object.account), '#likes/', object.id].join
  end

  def type
    'Like'
  end

  def actor
    ActivityPub::TagManager.instance.uri_for(object.account)
  end

  def virtual_object
    ActivityPub::TagManager.instance.uri_for(object.status)
  end

  # boyeodon
  def reaction?
    object.reaction.present?
  end

  def custom_reaction?
    reaction? && object.reaction.custom?
  end

  def reaction_content
    custom_reaction? ? ":#{object.reaction.name}:" : object.reaction.name
  end

  def reaction_emojis
    [object.reaction.custom_emoji]
  end
end
