class EventCountry < ApplicationRecord
  # Each record links one geopolitical event to one country.
  belongs_to :geopolitical_event
  belongs_to :country
  # This is the join record itself; deleting it leaves both parent records in place.

  # Prevent duplicate country links within the same event.
  validates :country_id, uniqueness: { scope: :geopolitical_event_id }
end
