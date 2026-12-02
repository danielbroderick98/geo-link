require "test_helper"
require "tempfile"

class RecordTransferTest < ActiveSupport::TestCase
  setup do
    # Give the generated relationship fixtures two different countries.
    DiplomaticRelationship.update_all(country_1_id: countries(:one).id, country_2_id: countries(:two).id)
    @file = Tempfile.new([ "geo-link-transfer", ".json" ])
    @path = @file.path
    GeoLink::RecordTransfer.export(@path)
    @payload = JSON.parse(File.read(@path))
  end

  teardown do
    @file.close!
  end

  test "the export contains the six record tables and excludes accounts" do
    assert_equal GeoLink::RecordTransfer::MODELS.keys.sort, @payload.fetch("records").keys.sort
    assert_equal Country.count, @payload.fetch("records").fetch("countries").size
    refute @payload.fetch("records").key?("users")
  end

  test "records and links can be imported and the same file can be run again" do
    users_before = User.count
    clear_records

    created = GeoLink::RecordTransfer.import(@path)
    GeoLink::RecordTransfer::MODELS.each do |table, model|
      assert_equal @payload["records"][table].size, model.count
      assert_equal model.count, created[table][:created]
    end

    # Compare the IDs on each join record to catch links pointing at a different parent.
    [ "event_countries", "treaty_participants", "diplomatic_relationships" ].each do |table|
      model = GeoLink::RecordTransfer::MODELS.fetch(table)
      @payload["records"][table].each do |attributes|
        fields = attributes.keys - %w[created_at updated_at]
        assert_equal model.new(attributes).attributes.slice(*fields),
          model.find(attributes.fetch("id")).attributes.slice(*fields)
      end
    end

    repeated = GeoLink::RecordTransfer.import(@path)
    repeated.each do |table, counts|
      assert_equal 0, counts[:created]
      assert_equal @payload["records"][table].size, counts[:skipped]
    end
    assert_equal users_before, User.count
  end

  test "an ID conflict rolls back earlier inserts and preserves the existing record" do
    clear_records
    last_country = @payload["records"]["countries"].last
    Country.create!(last_country.merge("capital" => "Existing capital"))

    assert_no_difference "Country.count" do
      error = assert_raises(ArgumentError) { GeoLink::RecordTransfer.import(@path) }
      assert_match(/already exists with different details/, error.message)
    end
    assert_equal "Existing capital", Country.find(last_country.fetch("id")).capital
    assert_equal 0, Treaty.count
  end

  test "an invalid record rolls back its parent records too" do
    clear_records
    @payload["records"]["treaties"].first["name"] = ""
    File.write(@path, JSON.generate(@payload))

    assert_raises(ActiveRecord::RecordInvalid) { GeoLink::RecordTransfer.import(@path) }
    GeoLink::RecordTransfer::MODELS.each_value do |model|
      assert_equal 0, model.count
    end
  end

  test "incomplete exports are rejected before inserting records" do
    clear_records
    @payload["records"].delete("event_countries")
    File.write(@path, JSON.generate(@payload))

    assert_raises(ArgumentError) { GeoLink::RecordTransfer.import(@path) }
    assert_equal 0, Country.count
  end

  private

  def clear_records
    # Remove the child links first so foreign keys remain valid in the test database.
    GeoLink::RecordTransfer::MODELS.values.reverse_each(&:delete_all)
  end
end
