require "application_system_test_case"

class CountryListScrollingTest < ApplicationSystemTestCase
  test "long country lists stay within their scroll area on desktop and mobile" do
    20.times do |number|
      Country.create!(name: "Scroll country #{number}", region: "Europe", capital: "Test capital",
        population: 1000, political_system: "Republic")
    end
    admin = User.create!(name: "Scroll Admin", email: "scroll-admin@example.com",
      password: "GeoLink-test-password", role: "admin")
    visit admin_login_path
    fill_in "Email address", with: admin.email
    fill_in "Password", with: "GeoLink-test-password"
    click_button "Sign in"

    [ [ 1400, 1000 ], [ 390, 844 ] ].each do |width, height|
      page.driver.browser.manage.window.resize_to(width, height)
      [ admin_countries_path, user_countries_path ].each do |path|
        visit path
        list = find(".geo-country-scroll")
        # A visible scrollbar is not enough; the content must exceed the box and actually move.
        assert list.evaluate_script("this.scrollHeight > this.clientHeight")
        assert_operator list.evaluate_script("this.clientHeight"), :<=, 448
        list.execute_script("this.scrollTop = this.scrollHeight")
        assert_operator list.evaluate_script("this.scrollTop"), :>, 0
        # The last row stays reachable without making the whole card taller.
        assert list.evaluate_script("this.scrollTop + this.clientHeight >= this.scrollHeight - 1")
      end
    end
  end
end
