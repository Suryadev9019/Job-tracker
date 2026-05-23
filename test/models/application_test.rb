require "test_helper"

class ApplicationTest < ActiveSupport::TestCase
  test "enforces uniqueness for user job resume combination" do
    existing = applications(:one)
    duplicate = Application.new(
      user: existing.user,
      job: existing.job,
      resume: existing.resume,
      status: "applied",
      applied_date: Date.current
    )

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:job_id], "has already been taken"
  end
end
