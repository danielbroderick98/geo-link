namespace :records do
  desc "Export local Geo Link records and their country links"
  task :export, [ :path ] => :environment do |_task, args|
    path = args[:path] || Rails.root.join("tmp/geo_link_records.json")

    counts = GeoLink::RecordTransfer.export(path)
    counts.each { |table, count| puts "#{table}: #{count}" }
    puts "Export saved to #{path}."
  end

  desc "Import a Geo Link records export into the connected database"
  task :import, [ :path ] => :environment do |_task, args|
    path = args[:path] || Rails.root.join("tmp/geo_link_records.json")

    # Show the destination without printing its username, password, or connection string.
    database = ApplicationRecord.connection_db_config
    puts "Importing into #{database.adapter} database #{database.database}."
    results = GeoLink::RecordTransfer.import(path)
    results.each do |table, counts|
      puts "#{table}: #{counts[:created]} created, #{counts[:skipped]} already present."
    end
    puts "Import complete. All exported records and links are present."
  rescue ArgumentError, JSON::ParserError, ActiveRecord::ActiveRecordError, Errno::ENOENT => error
    # Report a rollback without exposing database credentials from a connection error.
    warn "Import stopped. The transaction did not commit."
    if error.is_a?(ActiveRecord::ConnectionNotEstablished) || error.is_a?(ActiveRecord::StatementInvalid)
      abort "Check the database connection, table setup, and constraints."
    end
    abort error.message
  end
end
