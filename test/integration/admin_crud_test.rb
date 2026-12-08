require "test_helper"

class AdminCrudTest < ActionDispatch::IntegrationTest
  setup do
    # Use a real login so each request goes through the same access checks as the admin pages.
    admin = User.create!(name: "CRUD Admin", email: "crud-admin@example.com",
      password: "GeoLink-test-password", role: "admin")
    post admin_login_path, params: { email: admin.email, password: "GeoLink-test-password" }
    # Reuse a valid country so each rejection test changes only the field being checked.
    @country_attributes = { name: "Portugal", region: "Europe", capital: "Lisbon",
      population: 10_400_000, political_system: "Republic", active: true }
  end

  test "an admin can create view edit and delete an unlinked country" do
    assert_difference "Country.count", 1 do
      post admin_countries_path, params: { country: @country_attributes }
    end
    # Open the public page as well, so a saved country is checked beyond the admin form.
    country = Country.find_by!(name: "Portugal")
    assert_redirected_to admin_countries_path
    get user_country_path(country)
    assert_response :success
    assert_select "h1", text: /Portugal/
    get edit_admin_country_path(country)
    assert_response :success
    patch admin_country_path(country), params: { country: { population: 10_500_000 } }
    assert_redirected_to admin_countries_path
    # Reload from the database to check what was saved, rather than the object already in memory.
    assert_equal 10_500_000, country.reload.population
    assert_difference "Country.count", -1 do
      delete admin_country_path(country)
    end
    assert_redirected_to admin_countries_path
  end

  test "invalid country creation and updates do not change saved records" do
    # Removing a treaty or relationship must leave the country records available.
    assert_no_difference "Country.count" do
      post admin_countries_path, params: { country: @country_attributes.merge(population: -1) }
    end
    assert_response :unprocessable_entity
    # Keep the entered name on the form when the population needs correcting.
    assert_select "input[name='country[name]'][value='Portugal']"
    country = countries(:one)
    # Compare every saved field after rejection to catch a partially applied update.
    original = country.attributes
    patch admin_country_path(country), params: { country: { name: "", population: -1 } }
    assert_response :unprocessable_entity
    assert_equal original, country.reload.attributes
  end

  test "a country deletion blocked by an event preserves its participant links" do
    country = countries(:one)
    event = GeopoliticalEvent.create!(title: "Country meeting", event_type: "Summit",
      started_on: Date.current, description: "Meeting about regional cooperation.")
    EventCountry.create!(country: country, geopolitical_event: event)
    # Country deletion removes participants first; the later foreign-key error must roll that back.
    assert_no_difference [ "Country.count", "TreatyParticipant.count", "EventCountry.count" ] do
      delete admin_country_path(country)
    end
    assert_redirected_to admin_countries_path
    # The admin should get a useful message while the original links remain in place.
    assert_match(/could not be deleted/, flash[:alert])
    assert TreatyParticipant.exists?(treaty_participants(:one).id)
  end

  test "an admin can create view edit and delete a treaty with country links" do
    # Selecting a country should save both the treaty and its participant link.
    assert_difference [ "Treaty.count", "TreatyParticipant.count" ], 1 do
      post admin_treaties_path, params: { treaty: { name: "Cooperation agreement",
        date_signed: "2026-01-15", status: "Active", country_ids: [ countries(:one).id ] } }
    end
    treaty = Treaty.find_by!(name: "Cooperation agreement")
    assert_redirected_to admin_treaties_path
    get user_treaty_path(treaty)
    assert_response :success
    assert_select "h1", text: /Cooperation agreement/
    get edit_admin_treaty_path(treaty)
    assert_response :success
    # Replace the participating country to check that editing also updates the join table.
    patch admin_treaty_path(treaty), params: { treaty: { name: "Updated agreement",
      country_ids: [ countries(:two).id ] } }
    assert_redirected_to admin_treaties_path
    assert_equal "Updated agreement", treaty.reload.name
    assert_equal [ countries(:two).id ], treaty.country_ids
    # Removing a treaty or relationship must leave the country records available.
    assert_no_difference "Country.count" do
      assert_difference [ "Treaty.count", "TreatyParticipant.count" ], -1 do
        delete admin_treaty_path(treaty)
      end
    end
    assert_redirected_to admin_treaties_path
  end

  test "an invalid treaty update keeps its original details and participants" do
    treaty = treaties(:one)
    original = treaty.attributes
    # An invalid name must not let the newly selected country replace the saved participants.
    original_countries = treaty.country_ids
    patch admin_treaty_path(treaty), params: { treaty: { name: "",
      country_ids: [ countries(:two).id ] } }
    assert_response :unprocessable_entity
    assert_equal original, treaty.reload.attributes
    assert_equal original_countries, treaty.country_ids
    # A rejected new treaty should not leave a participant link behind either.
    assert_no_difference [ "Treaty.count", "TreatyParticipant.count" ] do
      post admin_treaties_path, params: { treaty: { name: "",
        country_ids: [ countries(:one).id ] } }
    end
    assert_response :unprocessable_entity
  end

  test "an admin can create view edit and delete a diplomatic relationship" do
    assert_difference "DiplomaticRelationship.count", 1 do
      post admin_diplomatic_relationships_path, params: { diplomatic_relationship: {
        country_1_id: countries(:one).id, country_2_id: countries(:two).id,
        relationship_type: "Neutral" } }
    end
    # Check the public detail page and edit form for the relationship just created.
    relationship = DiplomaticRelationship.order(:id).last
    assert_redirected_to admin_diplomatic_relationships_path
    get user_diplomatic_relationship_path(relationship)
    assert_response :success
    get edit_admin_diplomatic_relationship_path(relationship)
    assert_response :success
    patch admin_diplomatic_relationship_path(relationship),
      params: { diplomatic_relationship: { relationship_type: "Allied" } }
    assert_redirected_to admin_diplomatic_relationships_path
    assert_equal "Allied", relationship.reload.relationship_type
    # Removing a treaty or relationship must leave the country records available.
    assert_no_difference "Country.count" do
      assert_difference "DiplomaticRelationship.count", -1 do
        delete admin_diplomatic_relationship_path(relationship)
      end
    end
    assert_redirected_to admin_diplomatic_relationships_path
  end

  test "invalid relationship submissions do not change saved records" do
    # Use the same country twice to exercise the rule against self-relationships.
    attributes = { country_1_id: countries(:one).id, country_2_id: countries(:one).id,
      relationship_type: "Allied" }
    assert_no_difference "DiplomaticRelationship.count" do
      post admin_diplomatic_relationships_path, params: { diplomatic_relationship: attributes }
    end
    assert_response :unprocessable_entity
    # Start with a valid saved relationship, then try to make that same invalid change through edit.
    relationship = DiplomaticRelationship.create!(attributes.merge(country_2_id: countries(:two).id))
    patch admin_diplomatic_relationship_path(relationship),
      params: { diplomatic_relationship: { country_2_id: countries(:one).id } }
    assert_response :unprocessable_entity
    assert_equal countries(:two).id, relationship.reload.country_2_id
  end

  test "an admin can create view and edit an event with country links" do
    # The event and its country link should be saved together.
    assert_difference [ "GeopoliticalEvent.count", "EventCountry.count" ], 1 do
      post admin_geopolitical_events_path, params: { geopolitical_event: {
        title: "Regional summit", event_type: "Summit", started_on: "2026-01-10",
        description: "Regional cooperation talks.", country_ids: [ countries(:one).id ] } }
    end
    event = GeopoliticalEvent.find_by!(title: "Regional summit")
    assert_redirected_to admin_geopolitical_events_path
    get user_geopolitical_event_path(event)
    assert_response :success
    get edit_admin_geopolitical_event_path(event)
    assert_response :success
    patch admin_geopolitical_event_path(event), params: { geopolitical_event: {
      title: "Updated summit", country_ids: [ countries(:two).id ] } }
    assert_redirected_to admin_geopolitical_events_path
    assert_equal "Updated summit", event.reload.title
    # Check the old link was replaced, rather than leaving both countries attached.
    assert_equal [ countries(:two).id ], event.country_ids
  end

  test "deleting an event removes its links but keeps countries and other events" do
    event = GeopoliticalEvent.create!(title: "Event to remove", event_type: "Summit",
      started_on: Date.current, description: "A test event.",
      countries: [ countries(:one), countries(:two) ])
    other_event = geopolitical_events(:one)
    other_link_ids = other_event.event_countries.pluck(:id)

    # Count both join records so a leftover link cannot be hidden by deleting only the event.
    assert_no_difference "Country.count" do
      assert_difference "GeopoliticalEvent.count", -1 do
        assert_difference "EventCountry.count", -2 do
          delete admin_geopolitical_event_path(event)
        end
      end
    end
    assert_redirected_to admin_geopolitical_events_path
    assert_not GeopoliticalEvent.exists?(event.id)
    assert_equal other_link_ids.sort, other_event.event_countries.pluck(:id).sort
    follow_redirect!
    assert_select "[role=status]", text: "Geopolitical event deleted successfully."
  end

  test "visitors cannot delete an event directly" do
    event = geopolitical_events(:one)
    delete admin_logout_path
    # The server must reject a direct DELETE request, even without the confirmation dialog.
    assert_no_difference [ "GeopoliticalEvent.count", "EventCountry.count", "Country.count" ] do
      delete admin_geopolitical_event_path(event)
    end
    assert_redirected_to admin_login_path
  end

  test "invalid event dates roll back changes to country links" do
    event = GeopoliticalEvent.create!(title: "Regional summit", event_type: "Summit",
      started_on: Date.new(2026, 1, 10), description: "Regional talks.",
      countries: [ countries(:one) ])
    # Association assignment can write immediately, so check both details and links after failure.
    patch admin_geopolitical_event_path(event), params: { geopolitical_event: {
      ended_on: "2026-01-01", country_ids: [ countries(:two).id ] } }
    assert_response :unprocessable_entity
    assert_nil event.reload.ended_on
    assert_equal [ countries(:one).id ], event.country_ids
    # A blank title should reject creation without leaving an event or country link behind.
    assert_no_difference [ "GeopoliticalEvent.count", "EventCountry.count" ] do
      post admin_geopolitical_events_path, params: { geopolitical_event: {
        title: "", event_type: "Summit", started_on: "2026-01-10",
        description: "Regional talks.", country_ids: [ countries(:two).id ] } }
    end
    assert_response :unprocessable_entity
  end

  test "participant submissions reject duplicates and missing countries" do
    # Add a new pairing first, then submit it again to check the duplicate form response.
    assert_difference "TreatyParticipant.count", 1 do
      post admin_treaty_participants_path, params: { treaty_participant: {
        treaty_id: treaties(:one).id, country_id: countries(:two).id } }
    end
    assert_redirected_to admin_treaty_participants_path
    assert_no_difference "TreatyParticipant.count" do
      post admin_treaty_participants_path, params: { treaty_participant: {
        treaty_id: treaties(:one).id, country_id: countries(:two).id } }
    end
    assert_response :unprocessable_entity
    # Check the form explains the rejection rather than returning a server error.
    assert_match(/already a participant/, response.body)
    # A treaty alone is not enough; the admin must select a country too.
    assert_no_difference "TreatyParticipant.count" do
      post admin_treaty_participants_path, params: { treaty_participant: { treaty_id: treaties(:one).id } }
    end
    assert_response :unprocessable_entity
  end
end
