class Resume < ApplicationRecord
  belongs_to :user
  has_many :applications, dependent: :destroy
  has_one_attached :file
  validate :file_presence_and_type

  DEFAULT_KEYWORDS = %w[
    ruby rails javascript react sql postgresql api git docker testing agile leadership
  ].freeze

  TARGET_COMPETENCIES = {
    backend: %w[ruby rails api backend microservices restful graphql postgresql mysql redis sidekiq],
    frontend: %w[javascript typescript react nextjs css html tailwind ui frontend],
    data: %w[python sql pandas analytics dashboard tableau powerbi etl excel],
    devops: %w[docker kubernetes aws gcp azure ci/cd terraform linux monitoring],
    testing: %w[rspec minitest testing test automation qa cucumber selenium],
    product: %w[stakeholder roadmap strategy experimentation metrics growth agile scrum]
  }.freeze

  ACTION_VERBS = %w[
    built delivered designed led optimized improved reduced increased automated implemented
    managed created developed launched collaborated analyzed maintained
  ].freeze

  IMPACT_TERMS = %w[
    increased reduced improved optimized automated delivered scaled launched saved accelerated
    boosted grew cut streamlined migrated modernized shipped led owned achieved
  ].freeze

  SECTION_KEYWORDS = {
    summary: %w[summary profile objective],
    experience: [ "experience", "work experience", "employment history", "professional experience" ],
    education: [ "education", "academic background", "qualifications" ],
    skills: [ "skills", "technical skills", "core skills", "technologies" ],
    projects: %w[projects portfolio],
    certifications: %w[certification certifications]
  }.freeze

  EXTRACTION_ERROR_PREFIXES = [
    "could not extract resume text",
    "extraction failed:",
    "unsupported file type"
  ].freeze

  def analysis(target_keywords: [])
    text = extracted_text.to_s
    return empty_analysis if text.blank?

    normalized = text.downcase
    words = normalized.scan(/\b[a-z0-9\+#]+\b/)
    word_count = words.size

    section_hits = detect_sections(normalized)

    target_profile = build_target_profile(target_keywords)
    action_verb_hits = ACTION_VERBS.count { |verb| normalized.include?(verb) }
    impact_hits = IMPACT_TERMS.count { |term| normalized.include?(term) }
    metric_mentions = normalized.scan(/(\d+%|\$\s?\d+|\d+\+|\d+\s?(users|customers|clients|projects|years|months)|\b\d{2,}\b)/).size
    unique_skill_hits = detected_skills(normalized)
    repeated_term_ratio = repeated_term_ratio(words)
    email_present = normalized.match?(/\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b/i)
    phone_present = normalized.match?(/(\+?\d[\d\-\s]{8,}\d)/)
    linkedin_present = normalized.include?("linkedin.com")
    bullets_count = text.lines.count { |line| line.match?(/^\s*[-*]/) }

    structure_score = ((section_hits.values.count(true).to_f / SECTION_KEYWORDS.size) * 100).round
    depth_score = [ [ ((word_count - 120) / 5.5).round, 100 ].min, 0 ].max
    contact_score = [ email_present, phone_present, linkedin_present ].count(true) * 33
    impact_score = [ [ (action_verb_hits * 8) + (impact_hits * 7) + (metric_mentions * 10), 100 ].min, 0 ].max
    skills_score = [ [ (unique_skill_hits.size * 8), 100 ].min, 0 ].max
    clarity_score = 100
    clarity_score -= 18 if bullets_count < 4
    clarity_score -= 20 if word_count < 180
    clarity_score -= 15 if repeated_term_ratio > 0.22
    clarity_score -= 10 unless section_hits[:experience]
    clarity_score = [ [ clarity_score, 100 ].min, 0 ].max
    alignment = alignment_report(normalized, target_profile)

    quality_score = (
      (structure_score * 0.20) +
      (depth_score * 0.15) +
      (contact_score * 0.15) +
      (impact_score * 0.20) +
      (skills_score * 0.15) +
      (clarity_score * 0.15)
    ).round

    overall_score = ((quality_score * 0.65) + (alignment[:score] * 0.35)).round
    resume_signal_score = resume_signal_score(
      word_count: word_count,
      section_hits: section_hits,
      unique_skill_hits: unique_skill_hits,
      email_present: email_present,
      phone_present: phone_present,
      linkedin_present: linkedin_present,
      action_verb_hits: action_verb_hits
    )
    contact_present = email_present || phone_present || linkedin_present

    if unusable_resume_text?(word_count: word_count, resume_signal_score: resume_signal_score, contact_present: contact_present, section_hits: section_hits, skill_hits: unique_skill_hits)
      quality_score = [ quality_score, 20 ].min
      overall_score = [ overall_score, 20 ].min
      alignment = { score: 0, matched_terms: [], missing_terms: [], focus_areas: [] }
    end

    result = {
      overall_score: overall_score,
      quality_score: quality_score,
      keyword_score: alignment[:score],
      keyword_hits: alignment[:matched_terms],
      missing_keywords: alignment[:missing_terms],
      analysis_mode: "rubric",
      quality_checks: {
        word_count: word_count,
        sections_found: section_hits,
        action_verb_hits: action_verb_hits,
        impact_hits: impact_hits,
        metric_mentions: metric_mentions,
        detected_skills: unique_skill_hits,
        bullets_count: bullets_count,
        clarity_score: clarity_score,
        impact_score: impact_score,
        skills_score: skills_score,
        resume_signal_score: resume_signal_score,
        alignment_focus: alignment[:focus_areas],
        email_present: email_present,
        phone_present: phone_present,
        linkedin_present: linkedin_present
      },
      suggestions: suggestions_for(
        section_hits: section_hits,
        missing_keywords: alignment[:missing_terms],
        word_count: word_count,
        bullets_count: bullets_count,
        impact_hits: impact_hits,
        metric_mentions: metric_mentions,
        repeated_term_ratio: repeated_term_ratio,
        target_profile: target_profile,
        contact_flags: {
          email_present: email_present,
          phone_present: phone_present,
          linkedin_present: linkedin_present
        }
      )
    }

    if unusable_resume_text?(word_count: word_count, resume_signal_score: resume_signal_score, contact_present: contact_present, section_hits: section_hits, skill_hits: unique_skill_hits)
      result[:suggestions].unshift("This file does not look like a resume. Upload a resume with contact details, skills, and experience sections.")
      result[:suggestions] = result[:suggestions].uniq.first(6)
    end

    result
  end

  def resume_rating
    return { score: 0, skills: [], suggestions: [ "Upload a PDF or DOCX resume with readable text." ] } unless searchable_for_jobs?

    text = extracted_text.downcase

    skills_keywords = [ "java", "python", "react", "sql", "ruby" ]
    skills_found = skills_keywords.select { |skill| text.include?(skill) }

    score = 30
    score += skills_found.size * 10

    score += 20 if text.include?("project")
    score += 20 if text.include?("experience") || text.include?("intern")

    score = 100 if score > 100

    suggestions = []
    suggestions << "Add technical skills" if skills_found.empty?
    suggestions << "Include project experience" unless text.include?("project")
    suggestions << "Add internship or experience" unless text.include?("experience") || text.include?("intern")
    suggestions << "Expand resume content" if text.length < 300

    {
      score: score,
      skills: skills_found,
      suggestions: suggestions
    }
  end

  def matched_jobs
    return [] unless searchable_for_jobs?

    terms = Job.extract_terms(extracted_text, min_len: 3, limit: 60)
    return [] if terms.empty?

    jobs = user.jobs

    scored_jobs = jobs.map do |job|
      job_text = [ job.title, job.company, job.description, job.notes ].join(" ").downcase
      match_count = terms.count { |term| job_text.include?(term) }

      { job: job, score: match_count }
    end

    scored_jobs
      .sort_by { |j| -j[:score] }
      .select { |j| j[:score] > 0 }
      .first(5)
      .map { |j| j[:job] }
  end

  def job_search_keywords(limit: 8)
    return [] unless searchable_for_jobs?

    normalized = extracted_text.downcase
    prioritized_terms = DEFAULT_KEYWORDS.select { |keyword| normalized.include?(keyword) }
    extracted_terms = Job.extract_terms(extracted_text, min_len: 3, limit: limit * 3)

    (prioritized_terms + extracted_terms).uniq.first(limit)
  end

  private

  def empty_analysis
    {
      overall_score: 0,
      quality_score: 0,
      keyword_score: 0,
      keyword_hits: [],
      missing_keywords: [],
      analysis_mode: "rubric",
      quality_checks: {
        word_count: 0,
        sections_found: SECTION_KEYWORDS.keys.index_with(false),
        action_verb_hits: 0,
        impact_hits: 0,
        metric_mentions: 0,
        detected_skills: [],
        bullets_count: 0,
        clarity_score: 0,
        impact_score: 0,
        skills_score: 0,
        resume_signal_score: 0,
        alignment_focus: [],
        email_present: false,
        phone_present: false,
        linkedin_present: false
      },
      suggestions: [ "Upload a PDF or DOCX resume with readable text." ]
    }
  end

  public

  def searchable_for_jobs?
    return false if extracted_text.blank?

    normalized = extracted_text.to_s.downcase.strip
    return false if extraction_error_text?(normalized)

    words = normalized.scan(/\b[a-z0-9\+#]+\b/)
    section_hits = detect_sections(normalized)
    skill_hits = detected_skills(normalized)
    contact_present = normalized.match?(/\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b/i) ||
      normalized.match?(/(\+?\d[\d\-\s]{8,}\d)/) ||
      normalized.include?("linkedin.com")
    signal_score = resume_signal_score(
      word_count: words.size,
      section_hits: section_hits,
      unique_skill_hits: skill_hits,
      email_present: normalized.match?(/\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b/i),
      phone_present: normalized.match?(/(\+?\d[\d\-\s]{8,}\d)/),
      linkedin_present: normalized.include?("linkedin.com"),
      action_verb_hits: ACTION_VERBS.count { |verb| normalized.include?(verb) }
    )

    !unusable_resume_text?(word_count: words.size, resume_signal_score: signal_score, contact_present: contact_present, section_hits: section_hits, skill_hits: skill_hits)
  end

  private

  def normalize_keywords(target_keywords)
    selected = target_keywords.presence || DEFAULT_KEYWORDS
    selected
      .flat_map { |keyword| keyword.to_s.split(",") }
      .map { |keyword| keyword.strip.downcase }
      .reject(&:blank?)
      .uniq
  end

  def build_target_profile(target_keywords)
    requested_terms = normalize_keywords(target_keywords)
    inferred_terms = requested_terms.presence || job_search_keywords(limit: 12)

    focus_areas = TARGET_COMPETENCIES.filter_map do |area, terms|
      area if inferred_terms.any? { |term| terms.include?(term) }
    end

    expanded_terms = inferred_terms.dup
    focus_areas.each { |area| expanded_terms.concat(TARGET_COMPETENCIES[area].first(8)) }

    {
      terms: expanded_terms.uniq.first(20),
      requested_terms: requested_terms,
      focus_areas: focus_areas
    }
  end

  def alignment_report(normalized_text, target_profile)
    terms = target_profile[:terms]
    matched_terms = terms.select { |term| normalized_text.include?(term) }
    missing_terms = terms - matched_terms

    focus_coverage = target_profile[:focus_areas].count do |area|
      TARGET_COMPETENCIES[area].any? { |term| matched_terms.include?(term) }
    end
    requested_coverage = if target_profile[:requested_terms].any?
      (target_profile[:requested_terms].count { |term| matched_terms.include?(term) }.to_f / target_profile[:requested_terms].size)
    else
      0
    end

    base_score = if terms.empty?
      0
    else
      ((matched_terms.size.to_f / terms.size) * 70).round
    end

    score = base_score + (focus_coverage * 10) + (requested_coverage * 20).round
    {
      score: [ score, 100 ].min,
      matched_terms: matched_terms.first(12),
      missing_terms: missing_terms.first(12),
      focus_areas: target_profile[:focus_areas]
    }
  end

  def detected_skills(normalized_text)
    TARGET_COMPETENCIES.values.flatten.uniq.select { |term| normalized_text.include?(term) }
  end

  def repeated_term_ratio(words)
    return 0 if words.empty?

    meaningful_words = words.reject { |word| word.length < 4 }
    return 0 if meaningful_words.empty?

    repeated_count = meaningful_words.tally.count { |_, count| count >= 4 }
    repeated_count.to_f / meaningful_words.uniq.size
  end

  def suggestions_for(section_hits:, missing_keywords:, word_count:, bullets_count:, impact_hits:, metric_mentions:, repeated_term_ratio:, target_profile:, contact_flags:)
    ideas = []
    ideas << "Add a short professional summary to set context quickly." unless section_hits[:summary]
    ideas << "Strengthen the experience section with measurable impact and outcomes." unless section_hits[:experience]
    ideas << "Create a skills section tailored to the job posting." unless section_hits[:skills]
    ideas << "Add a projects section to showcase practical work." unless section_hits[:projects]
    ideas << "Show business impact with metrics like percentages, time saved, scale, or delivery outcomes." if metric_mentions.zero?
    ideas << "Use stronger accomplishment language to explain what changed because of your work." if impact_hits < 2
    ideas << "Reduce repeated generic wording and make each bullet more specific." if repeated_term_ratio > 0.22
    ideas << "Strengthen alignment for #{target_profile[:focus_areas].join(', ')} roles." if target_profile[:focus_areas].any? && missing_keywords.any?
    ideas << "Add role-specific evidence such as #{missing_keywords.first(6).join(', ')} if it reflects real experience." if missing_keywords.any?
    ideas << "Resume is short (#{word_count} words). Target roughly 350-900 words for stronger depth." if word_count < 300
    ideas << "Use bullet points for readability and scannability." if bullets_count < 5
    ideas << "Add a professional email address." unless contact_flags[:email_present]
    ideas << "Add a phone number." unless contact_flags[:phone_present]
    ideas << "Add a LinkedIn profile URL." unless contact_flags[:linkedin_present]
    ideas.first(6)
  end

  def detect_sections(normalized_text)
    SECTION_KEYWORDS.each_with_object({}) do |(section, terms), acc|
      acc[section] = terms.any? { |term| section_heading_present?(normalized_text, term) }
    end
  end

  def section_heading_present?(normalized_text, term)
    pattern = /
      (^|\n)\s*
      #{Regexp.escape(term)}
      \s*[:\-]?\s*
      ($|\n)
    /x

    normalized_text.match?(pattern)
  end

  def extraction_error_text?(normalized_text)
    EXTRACTION_ERROR_PREFIXES.any? { |prefix| normalized_text.start_with?(prefix) }
  end

  def resume_signal_score(word_count:, section_hits:, unique_skill_hits:, email_present:, phone_present:, linkedin_present:, action_verb_hits:)
    score = 0
    score += 1 if word_count.between?(60, 2200)
    score += 1 if [ email_present, phone_present, linkedin_present ].any?
    score += 1 if section_hits.values.count(true) >= 2
    score += 1 if section_hits[:experience] || section_hits[:skills] || section_hits[:education]
    score += 1 if unique_skill_hits.size >= 2
    score += 1 if action_verb_hits >= 2
    score
  end

  def unusable_resume_text?(word_count:, resume_signal_score:, contact_present: false, section_hits: {}, skill_hits: [])
    core_sections = [ section_hits[:experience], section_hits[:education], section_hits[:skills], section_hits[:projects] ].count(true)

    word_count < 30 ||
      word_count > 2500 ||
      resume_signal_score < 4 ||
      (!contact_present && core_sections < 2) ||
      (core_sections.zero? && skill_hits.size < 2)
  end

  def file_presence_and_type
    unless file.attached?
      errors.add(:file, "must be attached")
      return
    end

    ext = File.extname(file.filename.to_s).downcase
    return if [ ".pdf", ".docx" ].include?(ext)

    errors.add(:file, "must be a PDF or DOCX")
  end
end
