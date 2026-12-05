# frozen_string_literal: true

# boyeodon: stores the emoji a remote user (e.g. Misskey) attached to a Like,
# so that it can be shown instead of a plain favourite.
class CreateFavouriteReactions < ActiveRecord::Migration[8.1]
  def change
    create_table :favourite_reactions do |t|
      t.references :favourite, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true }
      t.string :name, null: false, default: ''
      t.references :custom_emoji, null: true, foreign_key: { on_delete: :nullify }, index: true
      t.timestamps
    end
  end
end
