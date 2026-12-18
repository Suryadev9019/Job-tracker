class Job < ApplicationRecord
  belongs_to :user
  has_many :applications, dependent: :destroy

  validates :title, :company, :location,  presence: true

  def self.search(scope, query)
    normalized_query = query.to_s.strip.downcase
    return scope if normalized_query.blank?

    escaped_query = "%#{sanitize_sql_like(normalized_query)}%"

    scope.where(
      <<~SQL.squish,
        LOWER(title) LIKE :query
        OR LOWER(company) LIKE :query
        OR LOWER(location) LIKE :query
        OR LOWER(COALESCE(description, '')) LIKE :query
        OR LOWER(COALESCE(notes, '')) LIKE :query
        OR LOWER(COALESCE(status, '')) LIKE :query
      SQL
      query: escaped_query
    )
  end

  def self.rank_by_resume(scope, resume_text, search_query: nil)
    resume_terms = extract_terms(resume_text, min_len: 4, limit: 100)
    query_terms = extract_terms(search_query, min_len: 2, limit: 20)
    terms = (resume_terms + query_terms).uniq
    return scope.to_a if terms.empty?

    scope.to_a.map do |job|
      haystack = [ job.title, job.company, job.location, job.description, job.notes ].join(" ").downcase
      score = terms.count { |term| haystack.include?(term) }
      score += query_terms.count { |term| haystack.include?(term) } * 2
      job.define_singleton_method(:match_score) { score }
      job
    end.sort_by { |job| [ -job.match_score, -job.created_at.to_i ] }
  end

  def status_color
    case status&.downcase
    when "pending"
      "amber"
    when "interview"
      "green"
    when "rejected"
      "rose"
    else
      "gray"
    end
  end

  def self.extract_terms(text, min_len:, limit:)
    text.to_s.downcase
        .scan(/\b[a-z0-9\+#]+\b/)
        .reject { |word| word.length < min_len || STOP_WORDS.include?(word) }
        .tally
        .sort_by { |_, count| -count }
        .first(limit)
        .map(&:first)
  end

  STOP_WORDS = %w[
    and the for with from that this your have has been were about into over under across
    only just more most less very much many each both while where when than then also
    able role work works working using used use user users team teams skill skills
  ].freeze
end
