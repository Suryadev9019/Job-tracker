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
end
