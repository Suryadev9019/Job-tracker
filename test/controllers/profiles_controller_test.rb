require "test_helper"

class ProfilesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in @user
  end

  test "should get edit" do
    get edit_profile_path
    assert_response :success
  end

  test "should update profile" do
    patch profile_path, params: { user: { city: "Hyderabad", address: "Hitech City" } }
    assert_redirected_to root_path
    assert_equal "Hyderabad", @user.reload.city
  end
end
