require "test_helper"

class AdminRequestTest < ActiveSupport::TestCase
  setup do
    @reviewer = User.create!(name: "Reviewer", email: "reviewer@example.com",
      password: "GeoLink-test-password", role: "admin")
    @request = AdminRequest.create!(reason: "I would like to maintain the country records.",
      user_attributes: { name: "Applicant", email: "applicant@example.com",
        password: "Applicant-password", password_confirmation: "Applicant-password" })
  end

  test "approval grants access and records the reviewer" do
    assert @request.review!("approved", reviewer: @reviewer)
    assert @request.user.reload.admin?
    assert_equal "approved", @request.reload.status
    assert_equal @reviewer, @request.reviewed_by
    assert_not_nil @request.reviewed_at
    # A second review must leave the first decision and granted access in place.
    assert_not @request.review!("rejected", reviewer: @reviewer)
    assert @request.user.reload.admin?
  end

  test "rejection cannot later be changed to approval" do
    assert @request.review!("rejected", reviewer: @reviewer)
    assert_not @request.review!("approved", reviewer: @reviewer)
    assert_not @request.user.reload.admin?
    assert_equal "rejected", @request.reload.status
  end

  test "ordinary users cannot review requests" do
    # Check the model rule too, independently of the protected controller routes.
    assert_raises(ArgumentError) { @request.review!("approved", reviewer: users(:one)) }
    assert_equal "pending", @request.reload.status
    assert_not @request.user.reload.admin?
  end

  test "a failed review rolls back the role change" do
    # Force the final save to fail after the role update has been attempted.
    @request.update_column(:reason, "")
    assert_raises(ActiveRecord::RecordInvalid) { @request.review!("approved", reviewer: @reviewer) }
    assert_not @request.user.reload.admin?
    assert_equal "pending", @request.reload.status
  end
end
