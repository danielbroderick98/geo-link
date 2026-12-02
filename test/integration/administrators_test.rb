require "test_helper"

class AdministratorsTest < ActionDispatch::IntegrationTest
  setup do
    @admin = User.create!(name: "Directory Admin", email: "directory-admin@example.com",
      password: "GeoLink-test-password", role: "admin")
    @other_admin = User.create!(name: "Another Admin", email: "another-admin@example.com",
      password: "GeoLink-test-password", role: "admin")
  end

  test "visitors cannot open the directory directly or see its navigation link" do
    get root_path
    assert_select "a[href=?]", admin_administrators_path, count: 0
    get admin_administrators_path
    assert_redirected_to admin_login_path
    assert_not_includes response.body, @admin.email
  end

  test "signed in admins can see all admins but no ordinary accounts" do
    sign_in
    get root_path
    assert_select "a[href=?]", admin_administrators_path, text: "Administrators"
    get admin_administrators_path
    assert_response :success
    assert_equal "no-store", response.headers["Cache-Control"]
    assert_select "tbody tr", count: 2
    assert_select "td", text: @admin.email
    assert_select "td", text: @other_admin.email
    assert_select "td", text: users(:one).email, count: 0
    assert_select "span", text: "(You)"
  end

  test "logging out removes directory access" do
    sign_in
    delete admin_logout_path
    get admin_administrators_path
    assert_redirected_to admin_login_path
  end

  test "an expired session cannot access the directory" do
    sign_in
    travel 9.hours do
      get admin_administrators_path
      assert_response :forbidden
      assert_not_includes response.body, @admin.email
    end
  end

  test "removing the admin role revokes directory access" do
    sign_in
    @admin.update!(role: "user")
    get admin_administrators_path
    assert_response :forbidden
    assert_not_includes response.body, @other_admin.email
  end

  private

  def sign_in
    post admin_login_path, params: { email: @admin.email, password: "GeoLink-test-password" }
    assert_redirected_to root_path
  end
end
