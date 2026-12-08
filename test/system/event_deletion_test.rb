require "application_system_test_case"

class EventDeletionTest < ApplicationSystemTestCase
  test "an admin can cancel deletion or confirm removal of an event" do
    admin = User.create!(name: "Event Admin", email: "event-browser@example.com",
      password: "GeoLink-test-password", role: "admin")
    event = GeopoliticalEvent.create!(title: "Summit to delete", event_type: "Summit",
      started_on: Date.current, description: "A temporary summit.",
      countries: [ countries(:one) ])
    visit admin_login_path
    fill_in "Email address", with: admin.email
    fill_in "Password", with: "GeoLink-test-password"
    click_button "Sign in"
    # Wait for the login redirect before opening another page, so it cannot overwrite that navigation.
    assert_current_path root_path
    visit admin_geopolitical_events_path

    # Cancelling must leave the row and saved record available.
    dismiss_confirm do
      find("button[aria-label='Delete #{event.title}']").click
    end
    assert_text event.title
    assert GeopoliticalEvent.exists?(event.id)

    accept_confirm do
      find("button[aria-label='Delete #{event.title}']").click
    end
    assert_text "Geopolitical event deleted successfully."
    assert_no_text event.title
    assert_not GeopoliticalEvent.exists?(event.id)
    assert Country.exists?(countries(:one).id)
  end
end
