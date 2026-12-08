require "test_helper"

class AdminRequestsTest < ActionDispatch::IntegrationTest
  setup do
    @password = "Applicant-password"
    @attributes = { reason: "I would like to maintain country information.",
      user_attributes: { name: "Applicant", email: "applicant@example.com",
        password: @password, password_confirmation: @password } }
    @reviewer = User.create!(name: "Reviewer", email: "reviewer@example.com",
      password: @password, role: "admin")
  end

  test "public submission creates a pending ordinary account and ignores access fields" do
    get new_user_admin_request_path
    assert_response :success
    # Try sending access fields directly, rather than relying on what the form exposes.
    @attributes[:status] = "approved"
    @attributes[:user_attributes][:role] = "admin"
    assert_difference [ "User.count", "AdminRequest.count" ], 1 do
      post user_admin_requests_path, params: { admin_request: @attributes }
    end
    request = AdminRequest.last
    assert_equal "pending", request.status
    assert_not request.user.admin?
    # The applicant has a usable password, but must still wait for approval before signing in.
    assert request.user.authenticate(@password)
    assert_redirected_to new_user_admin_request_path
    get admin_access_requests_path
    assert_redirected_to admin_login_path
    post admin_login_path, params: { email: request.user.email, password: @password }
    assert_response :unprocessable_entity
  end

  test "invalid submissions leave no account behind" do
    # Each invalid form must reject both the account and request, leaving no partial submission.
    [ { reason: "" }, { user_attributes: @attributes[:user_attributes].merge(password: "short") },
      { user_attributes: @attributes[:user_attributes].merge(password_confirmation: "different") },
      { user_attributes: @attributes[:user_attributes].merge(email: "invalid") },
      { user_attributes: @attributes[:user_attributes].merge(password_confirmation: "") } ].each do |change|
      assert_no_difference [ "User.count", "AdminRequest.count" ] do
        post user_admin_requests_path, params: { admin_request: @attributes.merge(change) }
      end
      assert_response :unprocessable_entity
    end
  end

  test "existing email cannot be used to change an account" do
    # Spaces and capitals must not let an applicant reuse an existing email address.
    @attributes[:user_attributes][:email] = " ONE@example.com "
    assert_no_difference [ "User.count", "AdminRequest.count" ] do
      post user_admin_requests_path, params: { admin_request: @attributes }
    end
    assert_response :unprocessable_entity
    assert_equal "Test User One", users(:one).reload.name
    assert_not users(:one).admin?
  end

  test "only an administrator can review and approved applicants can sign in" do
    request = AdminRequest.create!(@attributes)
    # Direct review requests need protection even when the visitor cannot see the buttons.
    [ approve_admin_access_request_path(request), reject_admin_access_request_path(request) ].each do |path|
      patch path
      assert_redirected_to admin_login_path
    end
    assert_equal "pending", request.reload.status
    post admin_login_path, params: { email: @reviewer.email, password: @password }
    get admin_access_requests_path
    assert_response :success
    assert_select "h2", text: "Applicant"
    patch approve_admin_access_request_path(request)
    assert_redirected_to admin_access_requests_path
    assert_equal @reviewer, request.reload.reviewed_by
    # An old page must not reverse a decision that has already been saved.
    patch reject_admin_access_request_path(request)
    assert_equal "approved", request.reload.status
    get admin_access_requests_path, params: { status: "approved" }
    assert_select "h2", text: "Applicant"
    # End the reviewer session before checking the applicant can or cannot sign in.
    delete admin_logout_path
    post admin_login_path, params: { email: request.user.email, password: @password }
    assert_redirected_to root_path
    get admin_countries_path
    assert_response :success
  end

  test "rejected applicants remain unable to sign in" do
    request = AdminRequest.create!(@attributes)
    post admin_login_path, params: { email: @reviewer.email, password: @password }
    patch reject_admin_access_request_path(request)
    assert_equal "rejected", request.reload.status
    assert_not request.user.reload.admin?
    # End the reviewer session before checking the applicant can or cannot sign in.
    delete admin_logout_path
    post admin_login_path, params: { email: request.user.email, password: @password }
    assert_response :unprocessable_entity
    get admin_countries_path
    assert_redirected_to admin_login_path
  end
end
