# frozen_string_literal: true

# boyeodon: when Elasticsearch is not set up, Mastodon cannot search posts at
# all. This searches the signed-in user's own posts directly in PostgreSQL.
#
# Every word must appear in the text or the content warning (case-insensitive,
# substring match, which also suits Japanese, where words are not separated by
# spaces). "Quoted phrases" are kept together.
class Boyeodon::OwnStatusesSearchService < BaseService
  MAX_TERMS = 5

  def call(query, account, limit:, offset: 0)
    terms = parse_terms(query)
    return [] if terms.empty? || account.nil?

    scope = Status.where(account_id: account.id).without_reblogs.kept

    terms.each do |term|
      pattern = "%#{Status.sanitize_sql_like(term)}%"
      scope = scope.where('statuses.text ILIKE :pattern OR statuses.spoiler_text ILIKE :pattern', pattern: pattern)
    end

    scope.reorder(id: :desc).limit(limit).offset(offset).to_a
  end

  private

  def parse_terms(query)
    return [] if query.blank?

    query.scan(/"([^"]+)"|(\S+)/).map { |phrase, word| (phrase || word).strip }.compact_blank.uniq.first(MAX_TERMS)
  end
end
