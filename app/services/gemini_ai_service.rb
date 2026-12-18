require "json"
require "net/http"

class GeminiAiService
  DEFAULT_MODEL = "gemini-3.5-flash-lite".freeze
  BASE_URL = "https://generativelanguage.googleapis.com/v1beta/models".freeze

  def initialize(api_key: ENV["GEMINI_API_KEY"], model: ENV.fetch("GEMINI_MODEL", DEFAULT_MODEL))
    @api_key = api_key.to_s.strip
    @model = model.to_s.strip.presence || DEFAULT_MODEL
  end

  def configured?
    @api_key.present?
  end

  def analyze_resume(resume_text:)
    return missing_key_result unless configured?
    return { ok: false, error: "Resume text is empty. Upload a readable PDF or DOCX first." } if resume_text.to_s.strip.blank?

    prompt = <<~PROMPT
      You are a strict senior technical recruiter and engineering hiring manager.
      Analyze the following resume and return ONLY valid JSON matching this exact structure:
      {
        "summary": "2-sentence direct assessment of candidate readiness",
        "strengths": ["specific strength 1", "specific strength 2", "specific strength 3"],
        "gaps": ["specific gap 1", "specific gap 2", "specific gap 3"],
        "bullet_rewrites": [
          { "before": "weak line or idea from resume", "after": "stronger impact-driven rewrite" }
        ],
        "recommended_roles": ["Role 1", "Role 2", "Role 3"]
      }

      Rules:
      - Be concise, direct, and honest. No generic fluff.
      - Include 2 to 3 bullet_rewrites grounded in the candidate's actual projects or experience.
      - Never invent fake metrics; use placeholders like [X%] only if suggesting where to add numbers.

      RESUME:
      #{resume_text.to_s.truncate(8000)}
    PROMPT

    request_json(prompt)
  end

  def analyze_job_fit(resume_text:, job:)
    return missing_key_result unless configured?
    return { ok: false, error: "Selected resume has no readable text." } if resume_text.to_s.strip.blank?

    prompt = <<~PROMPT
      You are a strict technical hiring manager evaluating a candidate for a specific role.
      Compare the resume against the job details and return ONLY valid JSON matching this exact structure:
      {
        "match_score": 78,
        "verdict": "1-2 sentence honest fit assessment",
        "matching_skills": ["skill 1", "skill 2"],
        "missing_skills": ["gap 1", "gap 2"],
        "interview_questions": ["question 1", "question 2", "question 3", "question 4", "question 5"],
        "study_topics": [
          { "topic": "Core concept to revise", "why": "Why this company/role tests it", "practice_tip": "Concrete 30-min drill or doc to review" }
        ],
        "cover_letter": "Concise, natural 3-paragraph cover letter tailored to this role and company. Avoid clichés like 'I am thrilled to apply'."
      }

      Rules:
      - match_score must be an integer from 0 to 100.
      - Provide 5 practical, role-specific interview questions (mix of technical and project deep-dive).
      - Provide 3 to 4 focused study_topics tailored to the role's tech stack and missing skills.
      - Keep everything grounded in the actual resume and job description.

      JOB:
      Title: #{job.title}
      Company: #{job.company}
      Location: #{job.location}
      Description: #{job.description.to_s.truncate(3000)}
      Notes: #{job.notes.to_s.truncate(1000)}

      RESUME:
      #{resume_text.to_s.truncate(6000)}
    PROMPT

    request_json(prompt)
  end

  def extract_job_details(raw_text:)
    return missing_key_result unless configured?
    return { ok: false, error: "Paste a job description or posting text first." } if raw_text.to_s.strip.blank?

    prompt = <<~PROMPT
      Extract structured job application details from the raw text below (which may be copied from LinkedIn, Naukri, email, or a message).
      Return ONLY valid JSON matching this exact structure:
      {
        "title": "Job title (concise, no extra symbols)",
        "company": "Company name (empty string if unknown)",
        "location": "City / Remote / Hybrid (empty string if unknown)",
        "description": "Clean 3-5 line summary of key responsibilities, required tech stack, and any compensation/URL mentioned"
      }

      RAW TEXT:
      #{raw_text.to_s.truncate(8000)}
    PROMPT

    request_json(prompt)
  end

  private

  attr_reader :api_key, :model

  def missing_key_result
    {
      ok: false,
      error: "GEMINI_API_KEY is not configured yet. Add it to your environment to run live AI analysis."
    }
  end

  def request_json(prompt)
    uri = URI("#{BASE_URL}/#{model}:generateContent")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = 10
    http.read_timeout = 30

    request = Net::HTTP::Post.new(uri)
    request["Content-Type"] = "application/json"
    request["x-goog-api-key"] = api_key
    request.body = JSON.generate({
      contents: [ { parts: [ { text: prompt } ] } ],
      generationConfig: {
        temperature: 0.3,
        responseMimeType: "application/json"
      }
    })

    response = http.request(request)
    unless response.is_a?(Net::HTTPSuccess)
      Rails.logger.warn("GeminiAiService HTTP #{response.code}: #{response.body.to_s.truncate(300)}")
      return { ok: false, error: "Gemini API returned HTTP #{response.code}. Check your API key or quota." }
    end

    parsed = JSON.parse(response.body)
    raw_text = parsed.dig("candidates", 0, "content", "parts", 0, "text").to_s
    data = JSON.parse(strip_code_fences(raw_text))

    { ok: true, data: data }
  rescue JSON::ParserError => e
    Rails.logger.warn("GeminiAiService JSON parse error: #{e.message}")
    { ok: false, error: "AI returned an unreadable response. Please try again." }
  rescue StandardError => e
    Rails.logger.warn("GeminiAiService error: #{e.class} #{e.message}")
    { ok: false, error: "AI service is temporarily unavailable (#{e.class.name})." }
  end

  def strip_code_fences(text)
    text.strip.sub(/\A```(?:json)?\s*/i, "").sub(/\s*```\z/, "")
  end
end
