class AddUniqueIndexToTreatyParticipants < ActiveRecord::Migration[8.1]
  def up
    # Keep existing links untouched if older data needs reviewing before deployment.
    duplicates = select_value(<<~SQL)
      SELECT 1 FROM treaty_participants
      GROUP BY treaty_id, country_id
      HAVING COUNT(*) > 1
      LIMIT 1
    SQL
    if duplicates
      raise ActiveRecord::MigrationError,
        "Duplicate treaty participants exist. Review repeated treaty_id/country_id pairs before retrying."
    end

    # Enforce the same rule as the model, including two submissions arriving together.
    add_index :treaty_participants, [ :treaty_id, :country_id ], unique: true,
      name: "index_treaty_participants_on_treaty_and_country"
  end

  def down
    remove_index :treaty_participants, name: "index_treaty_participants_on_treaty_and_country"
  end
end
