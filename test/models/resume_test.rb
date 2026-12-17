require "test_helper"

class ResumeTest < ActiveSupport::TestCase
  test "analysis returns rubric scores and target alignment insights" do
    resume = resumes(:one)
    resume.extracted_text = <<~TEXT
      John Doe
      john@example.com
      +1 555 123 4567
      linkedin.com/in/johndoe

      Summary
      Experienced Ruby on Rails developer.

      Experience
      - Built APIs and optimized SQL queries.
      - Led testing improvements in agile teams.

      Skills
      Ruby, Rails, PostgreSQL, Docker
    TEXT

    result = resume.analysis(target_keywords: %w[ruby rails docker graphql])

    assert result[:overall_score].between?(0, 100)
    assert_equal "rubric", result[:analysis_mode]
    assert result[:keyword_score] >= 50
    assert_includes result[:keyword_hits], "ruby"
    assert_includes result[:missing_keywords], "graphql"
    assert_operator result[:quality_checks][:metric_mentions], :>=, 1
    assert_includes result[:quality_checks][:detected_skills], "postgresql"
    assert result[:quality_checks][:email_present]
    assert result[:quality_checks][:phone_present]
  end

  test "analysis adds improvement suggestions for weak resume text" do
    resume = resumes(:one)
    resume.extracted_text = "Short profile without details."

    result = resume.analysis(target_keywords: %w[ruby rails api])

    assert result[:suggestions].any?
    assert result[:quality_score].between?(0, 100)
    assert result[:keyword_score].between?(0, 100)
    assert_includes result[:suggestions].join(" "), "metrics"
  end

  test "non-resume text is flagged and excluded from matching" do
    resume = resumes(:one)
    resume.extracted_text = <<~TEXT
      Quarterly procurement report for campus facilities and budget approvals.
      This document summarizes vendor invoices, furniture replacement, and committee notes.
      The board reviewed maintenance schedules and classroom equipment purchases.
    TEXT

    result = resume.analysis

    assert_operator result[:overall_score], :<=, 20
    assert_equal 0, result[:keyword_score]
    assert_includes result[:suggestions].first, "does not look like a resume"
    assert_equal 0, resume.resume_rating[:score]
    assert_empty resume.matched_jobs
    assert_empty resume.job_search_keywords
    assert_not resume.searchable_for_jobs?
  end

  test "college receipt style document does not score like a resume" do
    resume = resumes(:one)
    resume.extracted_text = <<~TEXT
      ABC College Fee Receipt
      Student Name: Ravi Kumar
      Receipt Number: 2026-1044
      Academic Year: 2026
      Tuition Fee Paid for Semester 4
      Amount Received: 45,000
      Payment Mode: UPI
      Office Copy for Accounts Department
    TEXT

    result = resume.analysis

    assert_operator result[:overall_score], :<=, 20
    assert_operator result[:quality_score], :<=, 20
    assert_includes result[:suggestions].first, "does not look like a resume"
    assert_not resume.searchable_for_jobs?
  end
end
