require "json"
require "net/http"

class ResumeJobSearchService
  API_ENDPOINT = "https://www.arbeitnow.com/api/job-board-api".freeze
  DEFAULT_PAGE_LIMIT = 2
  DEFAULT_RESULT_LIMIT = 12
  GENERIC_RESUME_TERMS = %w[
    developer developers developing development engineer engineers engineering
    experience experienced year years role roles worked working work team teams
    project projects professional professionals strong skills skill remote
    applications application technology technologies tools tool
  ].freeze
  TECH_ROLE_TERMS = (
    Resume::TARGET_COMPETENCIES.values.flatten +
    %w[java spring kotlin android software programmer coding fullstack qa sdet]
  ).uniq.freeze

  def initialize(resume:, page_limit: DEFAULT_PAGE_LIMIT, result_limit: DEFAULT_RESULT_LIMIT)
    @resume = resume
    @page_limit = page_limit
    @result_limit = result_limit
  end

  def call
    keywords = resume.job_search_keywords(limit: 12)
    return { jobs: [], keywords: keywords, error: "Resume text is required before searching live jobs." } if resume.extracted_text.blank?
    return { jobs: [], keywords: keywords, error: "Upload a real resume with readable skills and experience before searching jobs." } unless resume.searchable_for_jobs?

    ranked_jobs = rank_jobs(fetch_jobs, keywords)
    error = "No live job matches found for this resume right now." if ranked_jobs.empty?

    {
      jobs: ranked_jobs.first(result_limit),
      keywords: keywords,
      error: error
    }
  rescue StandardError => e
    Rails.logger.warn("ResumeJobSearchService failed for resume #{resume.id}: #{e.class} #{e.message}")

    {
      jobs: [],
      keywords: keywords || [],
      error: "Live job search is temporarily unavailable."
    }
  end

  private

  attr_reader :resume, :page_limit, :result_limit

  def fetch_jobs
    jobs = []

    1.upto(page_limit) do |page|
      payload = get_page(page)
      page_jobs = Array(payload["data"])
      break if page_jobs.empty?

      jobs.concat(page_jobs)
      break unless next_page?(payload)
    end

    jobs
  end

  def get_page(page)
    uri = URI(API_ENDPOINT)
    uri.query = URI.encode_www_form(page: page, remote: true)

    response = Net::HTTP.get_response(uri)
    raise "Unexpected API response: #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)
  end

  def next_page?(payload)
    payload.dig("links", "next").present?
  end

  def rank_jobs(jobs, keywords)
    resume_terms = build_resume_terms(keywords)
    technical_resume_terms = resume_terms & TECH_ROLE_TERMS
    location_terms = Job.extract_terms(resume.user.city, min_len: 3, limit: 3)

    jobs.filter_map do |job|
      normalized_job = normalize_job(job)
      title_matches = matched_terms(normalized_job[:title], resume_terms)
      description_matches = matched_terms(normalized_job[:description], resume_terms)
      tag_matches = matched_terms(normalized_job[:tags].join(" "), resume_terms)
      location_matches = matched_terms(normalized_job[:location], location_terms)
      matched_keywords = (title_matches + description_matches + tag_matches).uniq
      technical_job_matches = matched_terms(technical_job_text(normalized_job), TECH_ROLE_TERMS)
      technical_overlap = matched_keywords & technical_job_matches

      next if matched_keywords.empty?
      next if weak_match?(title_matches, description_matches, tag_matches, matched_keywords)
      next if mismatched_technical_job?(technical_job_matches, technical_resume_terms, technical_overlap)

      score = (title_matches.size * 5) + (tag_matches.size * 4) + (description_matches.size * 2) + location_matches.size

      normalized_job.merge(score: score, matched_keywords: matched_keywords.first(6))
    end.sort_by { |job| [ -job[:score], -job[:matched_keywords].size, job[:title] ] }
  end

  def normalize_job(job)
    {
      title: job["title"].to_s,
      company_name: job["company_name"].to_s,
      location: job["location"].presence || "Remote",
      remote: job["remote"],
      url: job["url"].to_s,
      tags: Array(job["tags"]).map(&:to_s),
      description: plain_text(job["description"] || job["description_text"] || job["body"]),
      posted_at: job["created_at"].presence || job["published_at"].presence || job["date"].presence
    }
  end

  def build_resume_terms(keywords)
    extracted_terms = Job.extract_terms(resume.extracted_text, min_len: 3, limit: 40)

    (keywords + extracted_terms)
      .map { |term| term.to_s.downcase.strip }
      .reject { |term| term.blank? || GENERIC_RESUME_TERMS.include?(term) }
      .uniq
  end

  def matched_terms(text, terms)
    normalized_text = text.to_s.downcase
    terms.select { |term| normalized_text.include?(term) }
  end

  def weak_match?(title_matches, description_matches, tag_matches, matched_keywords)
    return false if title_matches.any?
    return false if tag_matches.any?

    description_matches.size < 2 || matched_keywords.size < 2
  end

  def technical_job_text(job)
    [ job[:title], job[:tags].join(" "), job[:description] ].join(" ").downcase
  end

  def mismatched_technical_job?(technical_job_matches, technical_resume_terms, technical_overlap)
    return false if technical_job_matches.empty?
    return false if technical_overlap.any?

    technical_resume_terms.empty?
  end

  def plain_text(text)
    ActionController::Base.helpers.strip_tags(text.to_s).squish
  end
end
