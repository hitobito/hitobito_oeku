# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

require "spec_helper"

describe OekuImport::PeopleImporter, :with_truemail_validation do
  let(:csv_path) { HitobitoOeku::Wagon.root.join("spec/fixtures/files/oeku_import.csv") }
  let(:dir) { Pathname(Dir.mktmpdir) }
  let(:log_path) { dir.join("import.log") }
  let(:output) { StringIO.new }
  let(:progress) { StringIO.new }
  let(:dry_run) { false }
  let(:log) { File.read(log_path) }

  subject(:importer) { described_class.new(csv_path, dry_run:, log_path:, output:, progress:) }

  let!(:root_person) do
    Person.new(first_name: "Root", email: Settings.root_email).tap { |p| p.save!(validate: false) }
  end

  after { FileUtils.rm_rf(dir) }

  def imported_ids = Person.where(id: 1001..1010).order(:id).pluck(:id)

  def import_group
    Group::DachverbandEinzelmitglieder.find_by(parent: groups(:root), name: "Import Datenmigration")
  end

  def record_counts = [Person.count, Role.with_inactive.count, Group.count, Note.count]

  def report_path = Pathname(log_path).sub_ext(".csv")

  def report_rows = CSV.read(report_path, encoding: "UTF-8")

  def expect_report(id, status, *messages)
    rows = report_rows.select { |row| row.first == id }
    match = rows.find { |row| row[1] == status && (messages - row.drop(5)).empty? }
    expect(match).to be_present, "no #{status} report row for #{id} with #{messages}: #{rows}"
  end

  def header_line = File.read(csv_path).lines.first

  def csv_line(values)
    CSV.generate_line(CSV.parse_line(header_line, col_sep: ";").map { |header| values[header] },
      col_sep: ";")
  end

  def import_lines(*rows, force: false)
    path = dir.join("custom.csv")
    File.write(path, header_line + rows.map { |values| csv_line(values) }.join)
    described_class.new(path, log_path:, output:, progress:, force:).run
  end

  def email_validation_jobs
    Delayed::Job.where("handler LIKE '%Contactable::EmailValidator%validate_people%'")
  end

  def next_person_id
    Person.connection.select_value("SELECT nextval(pg_get_serial_sequence('people', 'id'))")
  end

  it "imports the importable rows" do
    expect(importer.run).to eq true
    expect(imported_ids).to eq [1001, 1002, 1003, 1005]
    expect(importer.counts).to eq(total: 6, imported: 4, with_notes: 1, rejected: 2)
  end

  describe "Personen" do
    before { importer.run }

    it "imports a person with tags and notes" do
      person = Person.find(1001)
      expect(person).to have_attributes(first_name: "Erika", last_name: "Muster", gender: "w",
        email: "erika@example.com", street: "Musterweg", housenumber: "26", zip_code: "4852",
        town: "Rothrist", canton: "ag", country: "CH", language: "de", confession: "reformiert",
        company: false)
      expect(person.phone_numbers.map { [_1.category.key, _1.number] })
        .to eq [["mobile", "+41 79 123 45 67"]]
      expect(person.tag_list).to match_array ["Mitgliederversand 2025:101", "SchZ Karte 2025", "NL"]
      expect(person.notes.map(&:text)).to match_array ["Anrede: Frau", "NL: x via GG-Anmeldung",
        "18.11.2025: Erinnerung\n09.01.2025: Anruf"]
      expect(person.notes.map(&:author)).to all eq root_person
    end

    it "imports an organisation as company" do
      person = Person.find(1002)
      expect(person).to have_attributes(company: true,
        company_name: "Kirchliches Hilfswerk Siège Romand", street: "Chemin des Fleurs",
        housenumber: "4A", postbox: "Case postale 123", language: "fr", confession: "other")
      expect(person.additional_emails.map { [_1.email, _1.category.key, _1.label] })
        .to eq [["second@example.com", "other", "E-Mail zweite"]]
      expect(person.social_accounts.map(&:name))
        .to match_array ["www.example.ch", "www.example.org"]
      expect(person.phone_numbers.map { _1.category.key }).to eq ["work"]
      expect(person.tag_list).to match_array ["Medienverteiler", "oeku-NR 2026"]
      expect(person.notes.map(&:text)).to match_array ["Konfession: Mennonit",
        "Medienverteiler: x", "oeku-NR 2026: 14.06201221"]
    end

    it "imports a person of an organisation abroad" do
      expect(Person.find(1003)).to have_attributes(first_name: "Jean", last_name: "Kirche",
        company_name: "Erzbistum Luxemburg", company: false, gender: "m", zip_code: "2014",
        country: "LU", confession: "katholisch")
    end

    it "imports a couple without gender and keeps a taken email as additional email" do
      person = Person.find(1005)
      expect(person).to have_attributes(first_name: "Anna und Peter", gender: nil, email: nil)
      expect(person.additional_emails.map { [_1.email, _1.label] })
        .to eq [["erika@example.com", "Duplikat"]]
      expect(person.phone_numbers.map { [_1.category.key, _1.number] })
        .to eq [["landline", "+41 44 234 56 78"]]
      expect(person.tag_list).to eq ["SchZ 2026 Massenversand:cb (Ref BEJUSO)"]
      expect(person.notes.map(&:text)).to match_array ["Anrede: Herr und Frau",
        "Original Telefonnummer Privat: 01 234 56 78"]
      expect_report("1005", "HINWEIS",
        "E Mail erika@example.com ist bereits vergeben und wurde als zusätzliche E-Mail " \
        "\"Duplikat\" übernommen",
        "Telefon p '01 234 56 78' wurde als +41 44 234 56 78 übernommen")
    end

    it "gives every person an Einzelmitglied role in the import group" do
      roles = Role.where(person_id: imported_ids)
      expect(roles.map(&:class).uniq).to eq [Group::DachverbandEinzelmitglieder::Einzelmitglied]
      expect(roles.map(&:group).uniq).to eq [import_group]
      expect(roles.map(&:start_on).uniq).to eq [Date.current]
    end

    it "rejects a row without names and organisation, even with an email" do
      expect(Person.exists?(1004)).to eq false
      expect_report("1004", "ABGELEHNT", "Bitte geben Sie einen Namen ein")
    end

    it "rejects a duplicate Mitgliedernr." do
      expect(Person.find(1001).last_name).to eq "Muster"
      expect_report("1001", "ABGELEHNT", "Mitgliedernr. 1001 kommt mehrfach in der Datei vor")
    end

    it "writes log and report" do
      expect(log).to include "Oeku Import (Import)"
      expect(log).to include "Gruppe Import Datenmigration unter #{groups(:root)} angelegt"
      expect(log).to include "Importiert: 4 (davon mit Hinweis: 1)"
      expect(report_rows.first).to eq %w[Mitgliedernr. Status Vorname Nachname Organisation
        Meldungen]
      expect(output.string).to include "Abgelehnt: 2"
    end

    it "sets the id sequence after the highest id" do
      expect(next_person_id).to eq Person.maximum(:id) + 1
    end

    it "schedules the email validation of all people" do
      expect(email_validation_jobs.count).to eq 1
      expect(log).to include "E-Mail-Validierung aller Personen als Hintergrundjob " \
        "#{email_validation_jobs.first.id} eingeplant"
    end
  end

  it "reuses an existing import group" do
    group = Group::DachverbandEinzelmitglieder.create!(parent: groups(:root),
      name: "Import Datenmigration")
    expect { importer.run }.not_to change { Group.count }
    expect(Person.find(1001).roles.map(&:group)).to eq [group]
    expect(log).not_to include "angelegt"
  end

  describe "existing people" do
    let!(:existing) do
      Fabricate(:person, id: 1001, first_name: "Alt", email: "alt@example.com")
    end

    it "skips them" do
      importer.run
      expect(existing.reload.first_name).to eq "Alt"
      expect_report("1001", "ÜBERSPRUNGEN", "Person 1001 existiert bereits")
    end

    it "replaces them with force" do
      import_lines({"Mitgliedernr." => "1001", "Name" => "Neu", "Sprache" => "deutsch"},
        force: true)
      expect(Person.find(1001).last_name).to eq "Neu"
      expect_report("1001", "HINWEIS", "Bestehende Person 1001 ersetzt")
    end
  end

  it "skips an outlier Mitgliedernr. and keeps the id sequence low" do
    import_lines({"Mitgliedernr." => "1001", "Name" => "Muster", "Sprache" => "deutsch"},
      {"Mitgliedernr." => "14531000", "Organisation" => "Tagungszentrum", "Sprache" => "deutsch"})
    expect(Person.exists?(14531000)).to eq false
    expect_report("14531000", "ÜBERSPRUNGEN", "Mitgliedernr. 14531000 ist grösser als 999999 " \
      "und wurde als Ausreisser nicht importiert")
    expect(next_person_id).to eq Person.maximum(:id) + 1
  end

  it "rejects a row without names, organisation and email" do
    import_lines({"Mitgliedernr." => "1001", "Sprache" => "deutsch"})
    expect(Person.exists?(1001)).to eq false
    expect_report("1001", "ABGELEHNT", "Bitte geben Sie einen Namen ein")
  end

  it "rejects a row with an unknown language" do
    import_lines({"Mitgliedernr." => "1001", "Name" => "Muster", "Sprache" => "rätoromanisch"})
    expect(Person.exists?(1001)).to eq false
    expect_report("1001", "ABGELEHNT", "Sprache 'rätoromanisch' ist nicht zugeordnet")
  end

  context "as dry run" do
    let(:dry_run) { true }

    it "saves nothing" do
      expect { expect(importer.run).to eq true }.not_to change { record_counts }
      expect(importer.counts).to include(imported: 4, rejected: 2)
      expect(log).to include "Oeku Import (Probelauf)"
    end

    it "does not schedule the email validation" do
      importer.run
      expect(email_validation_jobs).to be_empty
      expect(log).not_to include "E-Mail-Validierung"
    end
  end

  it "aborts on missing columns" do
    path = dir.join("broken.csv")
    File.write(path, "Mitgliedernr.;Name\n1001;Muster\n")
    expect(described_class.new(path, log_path:, output:, progress:).run).to eq false
    expect(output.string).to include "Import abgebrochen: Fehlende Spalten: Herr Frau"
    expect(log).to include "Import abgebrochen"
    expect(email_validation_jobs).to be_empty
  end
end
