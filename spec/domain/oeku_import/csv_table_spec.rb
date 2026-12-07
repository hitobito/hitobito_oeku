# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

require "spec_helper"

describe OekuImport::CsvTable do
  let(:dir) { Pathname(Dir.mktmpdir) }
  let(:headers) { OekuImport::Mappings::REQUIRED_HEADERS }

  after { FileUtils.rm_rf(dir) }

  def load(header_line, line = nil)
    path = dir.join("export.csv")
    path.write([header_line, line].compact.join("\n") + "\n")
    described_class.load(path)
  end

  it "reads the semicolon separated export" do
    path = HitobitoOeku::Wagon.root.join("spec/fixtures/files/oeku_import.csv")
    table = described_class.load(path)
    expect(table.headers).to match_array headers
    expect(table.size).to eq 6
    expect(table.first["Notizen"]).to eq "18.11.2025: Erinnerung\n09.01.2025: Anruf"
  end

  it "matches headers regardless of case" do
    table = load(headers.map { |h| (h == "Herr Frau") ? "Herr frau" : h }.join(";"))
    expect(table.headers).to include "Herr Frau"
    expect(table.headers).not_to include "Herr frau"
  end

  it "fails on columns differing only in case" do
    expect { load((headers + ["HERR FRAU"]).join(";")) }
      .to raise_error(OekuImport::Error, "Spalten mehrfach vorhanden: Herr Frau, HERR FRAU")
  end

  it "fails on missing columns" do
    expect { load((headers - ["Kanton", "Natel"]).join(";")) }
      .to raise_error(OekuImport::Error, "Fehlende Spalten: Kanton, Natel")
  end

  it "fails on a missing file" do
    expect { described_class.load(dir.join("missing.csv")) }
      .to raise_error(OekuImport::Error, /No such file/)
  end
end
