require "test_helper"

class ResumeJobSearchServiceTest < ActiveSupport::TestCase
  test "returns ranked jobs from api payload" do
    resume = resumes(:one)
    service = ResumeJobSearchService.new(resume: resume, page_limit: 1, result_limit: 5)

    payload = {
      "data" => [
        {
          "title" => "Senior Rails Engineer",
          "company_name" => "Acme",
          "location" => "Remote Europe",
          "remote" => true,
          "url" => "https://example.com/jobs/rails",
          "tags" => [ "ruby", "rails", "postgresql" ],
          "description" => "<p>Build Rails APIs with PostgreSQL and Docker.</p>"
        },
        {
          "title" => "Graphic Designer",
          "company_name" => "Studio",
          "location" => "Berlin",
          "remote" => true,
          "url" => "https://example.com/jobs/design",
          "tags" => [ "figma" ]
        }
      ],
      "links" => { "next" => nil }
    }

    response = Net::HTTPSuccess.new("1.1", "200", "OK")
    response.instance_variable_set(:@read, true)
    response.instance_variable_set(:@body, JSON.generate(payload))

    Net::HTTP.stub :get_response, response do
      result = service.call

      assert_nil result[:error]
      assert_includes result[:keywords], "ruby"
      assert_includes result[:keywords], "rails"
      assert_includes result[:keywords], "postgresql"
      assert_equal 1, result[:jobs].size
      assert_equal "Senior Rails Engineer", result[:jobs].first[:title]
      assert_operator result[:jobs].first[:score], :>, 0
      assert_includes result[:jobs].first[:matched_keywords], "rails"
      assert_includes result[:jobs].first[:matched_keywords], "postgresql"
    end
  end

  test "filters out weak generic matches" do
    resume = resumes(:one)
    service = ResumeJobSearchService.new(resume: resume, page_limit: 1, result_limit: 5)

    payload = {
      "data" => [
        {
          "title" => "Frontend Developer",
          "company_name" => "DesignCo",
          "location" => "Remote",
          "remote" => true,
          "url" => "https://example.com/jobs/frontend",
          "tags" => [ "design" ],
          "description" => "<p>Looking for a developer with strong teamwork and project ownership.</p>"
        },
        {
          "title" => "Platform Engineer",
          "company_name" => "Infra Labs",
          "location" => "Remote",
          "remote" => true,
          "url" => "https://example.com/jobs/platform",
          "tags" => [ "docker", "postgresql" ],
          "description" => "<p>Maintain APIs and Ruby services.</p>"
        }
      ],
      "links" => { "next" => nil }
    }

    response = Net::HTTPSuccess.new("1.1", "200", "OK")
    response.instance_variable_set(:@read, true)
    response.instance_variable_set(:@body, JSON.generate(payload))

    Net::HTTP.stub :get_response, response do
      result = service.call

      assert_equal 1, result[:jobs].size
      assert_equal "Platform Engineer", result[:jobs].first[:title]
      assert [ "docker", "postgresql", "ruby", "api" ].intersection(result[:jobs].first[:matched_keywords]).any?
    end
  end

  test "returns friendly message when resume text is missing" do
    resume = resumes(:one)
    resume.extracted_text = nil

    result = ResumeJobSearchService.new(resume: resume).call

    assert_equal [], result[:jobs]
    assert_match(/Resume text is required/, result[:error])
  end

  test "rejects non-resume documents before job search" do
    resume = resumes(:one)
    resume.extracted_text = <<~TEXT
      Annual library inventory report with shelving updates, budget requests, and committee approvals.
      This file tracks textbooks, furniture, and facility maintenance.
    TEXT

    result = ResumeJobSearchService.new(resume: resume).call

    assert_equal [], result[:jobs]
    assert_equal [], result[:keywords]
    assert_match(/Upload a real resume/, result[:error])
  end

  test "non-technical resume does not match technical developer jobs on generic wording" do
    resume = resumes(:one)
    resume.extracted_text = <<~TEXT
      Priya Sharma
      priya@example.com
      +91 9876543210

      Summary
      Customer support specialist with experience in client communication, scheduling, issue tracking, and operations reporting.

      Experience
      - Managed service desk requests and coordinated cross-team follow-up.
      - Improved customer response times and documented standard procedures.

      Skills
      Communication, CRM, scheduling, reporting, documentation
    TEXT

    service = ResumeJobSearchService.new(resume: resume, page_limit: 1, result_limit: 5)
    payload = {
      "data" => [
        {
          "title" => "Java Developer",
          "company_name" => "TechSoft",
          "location" => "Remote",
          "remote" => true,
          "url" => "https://example.com/jobs/java",
          "tags" => [ "java", "spring" ],
          "description" => "<p>Collaborate with teams, manage delivery, and document backend services.</p>"
        },
        {
          "title" => "Customer Support Specialist",
          "company_name" => "HelpDesk Co",
          "location" => "Remote",
          "remote" => true,
          "url" => "https://example.com/jobs/support",
          "tags" => [ "support", "operations" ],
          "description" => "<p>Handle client communication, issue tracking, scheduling, and reporting.</p>"
        }
      ],
      "links" => { "next" => nil }
    }

    response = Net::HTTPSuccess.new("1.1", "200", "OK")
    response.instance_variable_set(:@read, true)
    response.instance_variable_set(:@body, JSON.generate(payload))

    Net::HTTP.stub :get_response, response do
      result = service.call

      assert_equal 1, result[:jobs].size
      assert_equal "Customer Support Specialist", result[:jobs].first[:title]
    end
  end
end
