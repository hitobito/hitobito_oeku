# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

namespace :oeku do
  import_people = lambda do |task, args, dry_run: false, force: false|
    abort("Usage: rake \"#{task.name}[CSV_FILE,LOG_FILE]\"") if args[:csv_file].blank?

    options = {dry_run:, force:, log_path: args[:log_file].presence}.compact
    OekuImport::PeopleImporter.new(args[:csv_file], **options).run || abort
  end

  desc "Import people from the oeku CSV export into the group Import Datenmigration"
  task :import_people, [:csv_file, :log_file] => :environment do |task, args|
    import_people.call(task, args)
  end

  namespace :import_people do
    desc "Process the oeku CSV export like oeku:import_people without saving anything"
    task :dryrun, [:csv_file, :log_file] => :environment do |task, args|
      import_people.call(task, args, dry_run: true)
    end

    desc "Import the oeku CSV export like oeku:import_people, " \
      "replacing existing people with the same id"
    task :force, [:csv_file, :log_file] => :environment do |task, args|
      import_people.call(task, args, force: true)
    end
  end
end
