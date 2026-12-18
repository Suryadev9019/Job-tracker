require "test_helper"

class GeminiAiServiceTest < ActiveSupport::TestCase
  test "returns clear error when GEMINI_API_KEY is missing" do
    service = GeminiAiService.new(api_key: "")
    result = service.analyze_resume(resume_text: "Ruby on Rails developer")

    assert_equal false, result[:ok]
    assert_match(/GEMINI_API_KEY/, result[:error])
  end

  test "parses structured JSON for analyze_resume" do
    fake_payload = {
      "candidates" => [
        {
          "content" => {
            "parts" => [
              {
                "text" => JSON.generate({
                  "summary" => "Strong backend fundamentals.",
                  "strengths" => [ "Rails 8", "PostgreSQL" ],
                  "gaps" => [ "Add deployment metrics" ],
                  "bullet_rewrites" => [ { "before" => "Built app", "after" => "Shipped Rails 8 app with Kamal" } ],
                  "recommended_roles" => [ "Junior Rails Engineer" ]
                })
              }
            ]
          }
        }
      ]
    }

    fake_response = Net::HTTPSuccess.new("1.1", "200", "OK")
    fake_response.instance_variable_set(:@read, true)
    fake_response.instance_variable_set(:@body, JSON.generate(fake_payload))

    fake_http = Object.new
    fake_http.define_singleton_method(:use_ssl=) { |_| }
    fake_http.define_singleton_method(:open_timeout=) { |_| }
    fake_http.define_singleton_method(:read_timeout=) { |_| }
    fake_http.define_singleton_method(:request) { |_| fake_response }

    Net::HTTP.stub :new, ->(*_args) { fake_http } do
      service = GeminiAiService.new(api_key: "test-key")
      result = service.analyze_resume(resume_text: resumes(:one).extracted_text)

      assert_equal true, result[:ok]
      assert_equal "Strong backend fundamentals.", result[:data]["summary"]
      assert_equal [ "Rails 8", "PostgreSQL" ], result[:data]["strengths"]
    end
  end

  test "parses structured JSON for analyze_job_fit" do
    fake_payload = {
      "candidates" => [
        {
          "content" => {
            "parts" => [
              {
                "text" => JSON.generate({
                  "match_score" => 84,
                  "verdict" => "Good match for a junior Rails role.",
                  "matching_skills" => [ "Ruby", "Rails", "PostgreSQL" ],
                  "missing_skills" => [ "Kubernetes" ],
                  "interview_questions" => [ "Explain N+1 queries in ActiveRecord." ],
                  "cover_letter" => "Dear Hiring Team, ..."
                })
              }
            ]
          }
        }
      ]
    }

    fake_response = Net::HTTPSuccess.new("1.1", "200", "OK")
    fake_response.instance_variable_set(:@read, true)
    fake_response.instance_variable_set(:@body, JSON.generate(fake_payload))

    fake_http = Object.new
    fake_http.define_singleton_method(:use_ssl=) { |_| }
    fake_http.define_singleton_method(:open_timeout=) { |_| }
    fake_http.define_singleton_method(:read_timeout=) { |_| }
    fake_http.define_singleton_method(:request) { |_| fake_response }

    Net::HTTP.stub :new, ->(*_args) { fake_http } do
      service = GeminiAiService.new(api_key: "test-key")
      result = service.analyze_job_fit(resume_text: resumes(:one).extracted_text, job: jobs(:one))

      assert_equal true, result[:ok]
      assert_equal 84, result[:data]["match_score"]
      assert_includes result[:data]["matching_skills"], "Rails"
    end
  end

  test "parses structured JSON for extract_job_details" do
    fake_payload = {
      "candidates" => [
        {
          "content" => {
            "parts" => [
              {
                "text" => JSON.generate({
                  "title" => "Junior Rails Developer",
                  "company" => "Midmint",
                  "location" => "Bengaluru",
                  "description" => "Build Rails 8 apps with Gemini AI and Kamal."
                })
              }
            ]
          }
        }
      ]
    }

    fake_response = Net::HTTPSuccess.new("1.1", "200", "OK")
    fake_response.instance_variable_set(:@read, true)
    fake_response.instance_variable_set(:@body, JSON.generate(fake_payload))

    fake_http = Object.new
    fake_http.define_singleton_method(:use_ssl=) { |_| }
    fake_http.define_singleton_method(:open_timeout=) { |_| }
    fake_http.define_singleton_method(:read_timeout=) { |_| }
    fake_http.define_singleton_method(:request) { |_| fake_response }

    Net::HTTP.stub :new, ->(*_args) { fake_http } do
      service = GeminiAiService.new(api_key: "test-key")
      result = service.extract_job_details(raw_text: "Hiring Junior Rails Developer at Midmint in Bengaluru...")

      assert_equal true, result[:ok]
      assert_equal "Junior Rails Developer", result[:data]["title"]
      assert_equal "Midmint", result[:data]["company"]
    end
  end
end
