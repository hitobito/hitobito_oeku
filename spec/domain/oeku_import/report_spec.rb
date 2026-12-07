# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

require "spec_helper"

describe OekuImport::Report do
  let(:dir) { Pathname(Dir.mktmpdir) }
  let(:path) { dir.join("report.csv") }
  let(:row) do
    instance_double(OekuImport::CheckedRow, id: 1011, member_number: "1011",
      first_name: "Anna", last_name: "Muster", company_name: "Ref. Kirchgemeinde", hints: [])
  end

  subject(:report) { described_class.new(path).tap(&:start) }

  after { FileUtils.rm_rf(dir) }

  def written_rows = CSV.read(path, encoding: "UTF-8").drop(1)

  it "starts with the header row only" do
    report
    expect(File.read(path)).to eq "Mitgliedernr.,Status,Vorname,Nachname,Organisation,Meldungen\n"
  end

  it "does not create the file before start" do
    described_class.new(path)
    expect(path).not_to exist
  end

  it "writes a rejected row with a cell per error" do
    report.rejected(row, ["Sprache 'x' ist nicht zugeordnet", "Bitte geben Sie einen Namen ein"])
    expect(written_rows).to eq [["1011", "ABGELEHNT", "Anna", "Muster", "Ref. Kirchgemeinde",
      "Sprache 'x' ist nicht zugeordnet", "Bitte geben Sie einen Namen ein"]]
    expect(report.counts).to eq(rejected: 1)
  end

  it "writes a skipped row" do
    report.skipped(row, "Person 1011 existiert bereits")
    expect(written_rows).to eq [["1011", "ÜBERSPRUNGEN", "Anna", "Muster", "Ref. Kirchgemeinde",
      "Person 1011 existiert bereits"]]
    expect(report.counts).to eq(skipped: 1)
  end

  it "counts an imported row without hints but does not write it" do
    report.imported(row, replaced: false)
    expect(written_rows).to be_empty
    expect(report.counts).to eq(imported: 1)
  end

  it "writes the hints of an imported row" do
    allow(row).to receive(:hints).and_return(["Kanton 'xx' ist ungültig"])
    report.imported(row, replaced: false)
    expect(written_rows).to eq [["1011", "HINWEIS", "Anna", "Muster", "Ref. Kirchgemeinde",
      "Kanton 'xx' ist ungültig"]]
    expect(report.counts).to eq(imported: 1, with_notes: 1)
  end

  it "notes a replaced person first" do
    report.imported(row, replaced: true)
    expect(written_rows.first.drop(5)).to eq ["Bestehende Person 1011 ersetzt"]
    expect(report.counts).to eq(imported: 1, replaced: 1, with_notes: 1)
  end
end
