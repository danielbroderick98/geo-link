require "application_system_test_case"

class AdminRequestsTest < ApplicationSystemTestCase
  test "an applicant submits a request and an administrator approves it" do
    User.create!(name: "Reviewer", email: "browser-reviewer@example.com",
      password: "GeoLink-test-password", role: "admin")
    # Submit through the public form before switching to the administrator who reviews it.
    visit new_user_admin_request_path
    fill_in "Name", with: "Browser Applicant"
    fill_in "Email address", with: "browser-applicant@example.com"
    # Match the password field exactly so Capybara does not pick the confirmation field.
    fill_in "Password", with: "Applicant-password", exact: true
    fill_in "Confirm password", with: "Applicant-password"
    fill_in "Reason for requesting access", with: "I can help maintain the country records."
    click_button "Submit request"
    assert_text "Your request has been submitted."
    visit admin_login_path
    fill_in "Email address", with: "browser-reviewer@example.com"
    fill_in "Password", with: "GeoLink-test-password"
    click_button "Sign in"
    click_link "Admin requests"
    assert_text "Browser Applicant"
    click_button "Approve"
    assert_text "Request approved."
    # Start a separate applicant login to prove approval grants access through the normal form.
    click_button "Sign out"
    # Wait until sign-out has finished before visiting login; otherwise the redirects can cross.
    assert_current_path root_path
    assert_link "Admin sign in"
    visit admin_login_path
    fill_in "Email address", with: "browser-applicant@example.com"
    fill_in "Password", with: "Applicant-password"
    click_button "Sign in"
    assert_text "Signed in as Browser Applicant"
  end
end
