require "test_helper"

class TreatyParticipantTest < ActiveSupport::TestCase
  test "a country cannot join the same treaty twice" do
    # Reuse an existing pairing so the test checks a duplicate rather than a new participant.
    existing = treaty_participants(:one)
    duplicate = TreatyParticipant.new(treaty: existing.treaty, country: existing.country)

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:country_id], "is already a participant in this treaty"
  end

  test "the database rejects duplicates even when validations are bypassed" do
    # Reuse an existing pairing so the test checks a duplicate rather than a new participant.
    existing = treaty_participants(:one)
    # A separate transaction keeps a rejected insert from affecting later queries.
    assert_raises ActiveRecord::RecordNotUnique do
      TreatyParticipant.transaction(requires_new: true) do
        TreatyParticipant.insert_all!([ {
          treaty_id: existing.treaty_id, country_id: existing.country_id,
          created_at: Time.current, updated_at: Time.current
        } ])
      end
    end
  end

  test "a country can join another treaty and a treaty can have another country" do
    # Uniqueness applies to the pair, not to either country or treaty on its own.
    assert_difference "TreatyParticipant.count", 2 do
      TreatyParticipant.create!(treaty: treaties(:two), country: countries(:one))
      TreatyParticipant.create!(treaty: treaties(:one), country: countries(:two))
    end
  end

  test "a participant needs both a treaty and a country" do
    participant = TreatyParticipant.new
    assert_not participant.valid?
    assert participant.errors[:treaty].any?
    assert participant.errors[:country].any?
  end
end
