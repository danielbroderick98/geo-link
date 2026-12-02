require "json"
require "tempfile"

module GeoLink
  class RecordTransfer
    # Parents come first so each link can refer to a record already imported.
    MODELS = {
      "countries" => Country,
      "treaties" => Treaty,
      "geopolitical_events" => GeopoliticalEvent,
      "diplomatic_relationships" => DiplomaticRelationship,
      "event_countries" => EventCountry,
      "treaty_participants" => TreatyParticipant
    }.freeze

    def self.export(path)
      # Read the local SQLite tables in one transaction to keep records and links together.
      records = ApplicationRecord.transaction do
        MODELS.transform_values do |model|
          model.order(:id).map do |record|
            record.attributes.transform_values do |value|
              value.is_a?(Time) ? value.iso8601(6) : value
            end
          end
        end
      end
      payload = { "version" => 1, "records" => records }

      # Replace the snapshot only after its full contents have been written.
      path = Pathname.new(path)
      path.dirname.mkpath
      Tempfile.create([ "geo-link-records", ".json" ], path.dirname) do |file|
        file.write(JSON.pretty_generate(payload))
        file.flush
        file.fsync
        File.rename(file.path, path)
      end

      records.transform_values(&:size)
    end

    def self.import(path)
      payload = JSON.parse(File.read(path))
      records = validate_export(payload)
      results = {}

      # A failed record rolls back the whole import, including records already inserted.
      ApplicationRecord.transaction do
        connection = ApplicationRecord.connection
        if connection.adapter_name == "PostgreSQL"
          # Hold writes while checking IDs and resetting sequences after the copy.
          # Keep this list fixed so no imported value can become part of the SQL.
          connection.execute(<<~SQL)
            LOCK TABLE countries, treaties, geopolitical_events,
              diplomatic_relationships, event_countries, treaty_participants
            IN SHARE ROW EXCLUSIVE MODE
          SQL
        end

        MODELS.each do |table, model|
          results[table] = { created: 0, skipped: 0 }
          records.fetch(table).each do |attributes|
            imported = model.new(attributes)
            existing = model.find_by(id: imported.id)

            if existing
              # Compare saved fields so a retry skips matches and catches later edits.
              fields = attributes.keys - %w[created_at updated_at]
              unless existing.attributes.slice(*fields) == imported.attributes.slice(*fields)
                raise ArgumentError, "#{table} ##{imported.id} already exists with different details."
              end
              results[table][:skipped] += 1
            else
              imported.save!
              results[table][:created] += 1
            end
          end

          # Explicit IDs do not advance PostgreSQL sequences during insertion.
          # Reset them so the next record added through the website gets a free ID.
          connection.reset_pk_sequence!(table) if connection.adapter_name == "PostgreSQL"
        end
      end

      results
    end

    def self.validate_export(payload)
      unless payload.is_a?(Hash) && payload["version"] == 1 &&
          payload["records"].is_a?(Hash) && payload["records"].keys.sort == MODELS.keys.sort
        raise ArgumentError, "This file is not a complete Geo Link records export."
      end

      MODELS.each do |table, model|
        rows = payload["records"].fetch(table)
        unless rows.is_a?(Array) && rows.all? { |row|
            row.is_a?(Hash) && row.keys.sort == model.column_names.sort &&
              row["id"].is_a?(Integer) && row["id"].positive?
          }
          raise ArgumentError, "#{table} has missing or unsupported fields. Export it again with this app version."
        end

        unless rows.map { |row| row.fetch("id") }.uniq.size == rows.size
          raise ArgumentError, "#{table} contains repeated IDs."
        end
      end

      payload.fetch("records")
    end
    private_class_method :validate_export
  end
end
