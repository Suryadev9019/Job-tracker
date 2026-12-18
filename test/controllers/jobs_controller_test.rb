require "test_helper"

class JobsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @job = jobs(:one)
    sign_in @user
  end

  test "should get index" do
    get jobs_path
    assert_response :success
  end

  test "should filter jobs by search query" do
    @job.update!(notes: "Strong Rails API experience")
    other_job = @user.jobs.create!(
      title: "Customer Support Associate",
      company: "Delta Helpdesk",
      location: "Mumbai",
      description: "Client operations and ticket triage",
      status: "pending",
      applied_on: Date.current
    )

    get jobs_path, params: { search: "rails" }

    assert_response :success
    assert_includes response.body, @job.title
    assert_not_includes response.body, other_job.title
  end

  test "should filter jobs by company and location search query" do
    remote_job = @user.jobs.create!(
      title: "Operations Analyst",
      company: "Nimbus Labs",
      location: "Hyderabad",
      description: "Reporting and analytics",
      status: "pending",
      applied_on: Date.current
    )

    get jobs_path, params: { search: "nimbus" }
    assert_response :success
    assert_includes response.body, remote_job.title

    get jobs_path, params: { search: "hyderabad" }
    assert_response :success
    assert_includes response.body, remote_job.title
  end

  test "should get show" do
    get job_path(@job)
    assert_response :success
  end

  test "should get new" do
    get new_job_path
    assert_response :success
  end

  test "should get offers page" do
    fake_service = Struct.new(:result) do
      def call
        result
      end
    end

    service_instance = fake_service.new({ jobs: [], keywords: [], error: nil })

    ResumeJobSearchService.stub :new, ->(**) { service_instance } do
      get offers_jobs_path
      assert_response :success
    end
  end

  test "should apply from offer and create application" do
    assert_difference("Job.count", 1) do
      assert_difference("Application.count", 1) do
        post apply_offer_jobs_path, params: {
          offer: {
            title: "Senior Rails Engineer",
            company_name: "Acme Global",
            location: "Remote",
            url: "https://example.com/job/rails",
            resume_id: resumes(:one).id
          }
        }
      end
    end

    assert_redirected_to jobs_path
    created_job = Job.find_by(title: "Senior Rails Engineer", company: "Acme Global")
    assert_not_nil created_job
    assert_equal "pending", created_job.status
    assert Application.exists?(job: created_job, resume: resumes(:one), user: @user)
  end

  test "should prefill new job from query params" do
    get new_job_path, params: { job: { title: "Rails Engineer", company: "Acme", location: "Remote" } }

    assert_response :success
    assert_includes response.body, 'value="Rails Engineer"'
    assert_includes response.body, 'value="Acme"'
  end

  test "should not create duplicate application for same job and resume" do
    post apply_offer_jobs_path, params: {
      offer: {
        title: "Senior Rails Engineer",
        company_name: "Acme Global",
        location: "Remote",
        url: "https://example.com/job/rails",
        resume_id: resumes(:one).id
      }
    }

    assert_no_difference("Application.count") do
      post apply_offer_jobs_path, params: {
        offer: {
          title: "Senior Rails Engineer",
          company_name: "Acme Global",
          location: "Remote",
          url: "https://example.com/job/rails",
          resume_id: resumes(:one).id
        }
      }
    end
  end

  test "should create job" do
    assert_difference("Job.count", 1) do
      post jobs_path, params: {
        job: {
          title: "SRE",
          company: "Gamma",
          location: "Remote",
          status: "pending",
          applied_on: Date.current
        }
      }
    end

    assert_redirected_to jobs_path
  end

  test "should get edit" do
    get edit_job_path(@job)
    assert_response :success
  end

  test "should update job" do
    patch job_path(@job), params: { job: { status: "interview" } }
    assert_redirected_to jobs_path
    assert_equal "interview", @job.reload.status
  end

  test "should destroy job" do
    assert_difference("Job.count", -1) do
      delete job_path(@job)
    end

    assert_redirected_to jobs_path
  end

  test "should export jobs as csv" do
    get export_jobs_path
    assert_response :success
    assert_equal "text/csv; charset=utf-8", response.content_type
    assert_includes response.body, @job.title
  end

  test "show page displays interview prep resources" do
    get job_path(@job)
    assert_response :success
    assert_includes response.body, "Interview Prep Resources"
  end
end
