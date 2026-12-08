class DiplomaticRelationship < ApplicationRecord
  RELATIONSHIP_TYPES = %w[Allied Neutral Hostile].freeze

  # Link both country fields to records in the Country model.
  belongs_to :country_1, class_name: "Country"
  belongs_to :country_2, class_name: "Country"

  # Keep direct submissions within the same choices offered by the admin forms.
  validates :relationship_type, inclusion: { in: RELATIONSHIP_TYPES }

  # Run our custom check to prevent a country relating to itself.
  validate :different_countries

  private

  # A relationship must link two different countries.
  def different_countries
    # Check that Country 1 is selected and both country IDs match.
    if country_1_id.present? && country_1_id == country_2_id
      # Add an error to Country 2, preventing the record from saving.
      errors.add(:country_2, "must be different from Country 1")
    end
  end
end
