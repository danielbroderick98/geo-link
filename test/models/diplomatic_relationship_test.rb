require "test_helper"

class DiplomaticRelationshipTest < ActiveSupport::TestCase
  test "only the three form choices are accepted" do
    relationship = DiplomaticRelationship.new(country_1: countries(:one), country_2: countries(:two))
    DiplomaticRelationship::RELATIONSHIP_TYPES.each do |type|
      relationship.relationship_type = type
      assert relationship.valid?, relationship.errors.full_messages.to_sentence
    end
    # A hand-written request must not bypass the dropdown choices.
    [ "", "Alliance", "Other" ].each do |type|
      relationship.relationship_type = type
      assert_not relationship.valid?
      assert relationship.errors[:relationship_type].any?
    end
  end
end
