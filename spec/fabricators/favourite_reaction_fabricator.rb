# frozen_string_literal: true

# boyeodon
Fabricator(:favourite_reaction) do
  favourite { Fabricate.build(:favourite) }
  name '👍'
end
