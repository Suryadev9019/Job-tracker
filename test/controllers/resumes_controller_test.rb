require "test_helper"

class ResumesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @resume = resumes(:one)
    sign_in @user
  end

  test "should get index" do
    get resumes_path
    assert_response :success
  end

  test "should show resume analysis" do
    get resume_path(@resume)
    assert_response :success
  end

  test "should load live job matches when requested" do
    fake_result = {
      jobs: [
        {
          title: "Rails Developer",
          company_name: "Acme",
          location: "Remote",
          remote: true,
          url: "https://example.com/jobs/1",
          tags: [ "ruby", "rails" ],
          score: 9
        }
      ],
      keywords: [ "ruby", "rails" ],
      error: nil
    }

    ResumeJobSearchService.stub :new, ->(resume:) { assert_equal @resume, resume; Struct.new(:result) { def call = result }.new(fake_result) } do
      get resume_path(@resume), params: { search_jobs: "true" }
    end

    assert_response :success
    assert_includes response.body, "Rails Developer"
    assert_includes response.body, "Track This Job"
  end

  test "should destroy resume" do
    assert_difference("Resume.count", -1) do
      assert_difference("Application.count", -1) do
        delete resume_path(@resume)
      end
    end

    assert_redirected_to resumes_path
  end
end
