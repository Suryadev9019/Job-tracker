require "test_helper"

class DemoSessionsControllerTest < ActionDispatch::IntegrationTest
  test "demo login signs in demo user, seeds sample data, and redirects to dashboard" do
    post demo_login_path

    assert_redirected_to dashboard_path
    follow_redirect!
    assert_response :success

    demo_user = User.find_by(email: DemoSessionsController::DEMO_EMAIL)
    assert_not_nil demo_user
    assert_operator demo_user.jobs.count, :>=, 5
    assert_operator demo_user.resumes.count, :>=, 1
  end

  test "unauthenticated user is redirected from resumes index" do
    get resumes_path
    assert_redirected_to new_user_session_path
  end
end
