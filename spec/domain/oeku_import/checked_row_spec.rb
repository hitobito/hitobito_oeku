# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

require "spec_helper"

describe OekuImport::CheckedRow, :with_truemail_validation do
  let(:headers) { OekuImport::Mappings::REQUIRED_HEADERS }
  let(:values) { {} }
  let(:email_taken) { false }
  let(:data) do
    {"Mitgliedernr." => "4711", "Name" => "Muster", "Land" => "CH", "Sprache" => "deutsch",
     "Telefon G" => "+41 44 668 18 01", "Telefon p" => "+41 44 668 18 00",
     "Natel" => "+41 79 123 45 67", "E Mail" => "erika@example.com",
     "E Mail zweite" => "zwei@example.com"}.merge(values)
  end
  let(:row) do
    OekuImport::Row.new(CSV::Row.new(headers, headers.map { |h| data[h] }), line: 2)
  end

  subject(:check) { described_class.new(row, email_taken:) }

  around do |example|
    previous = Truemail.configuration.default_validation_type
    Truemail.configuration.default_validation_type = :regex
    example.run
  ensure
    Truemail.configuration.default_validation_type = previous
  end

  it "keeps valid data unchanged" do
    expect(check.attributes).to eq row.attributes
    expect(check.additional_emails).to eq [{email: "zwei@example.com", label: "E-Mail zweite"}]
    expect(check.person_notes).to be_empty
    expect(check.hints).to be_empty
    expect(check.attributes).not_to have_key("tags")
  end

  it "joins the tags of the row" do
    values.merge!("SchZ: Karte 2025" => "x", "Mitgliederversand: 2025" => "201")
    expect(check.attributes["tags"]).to eq "Mitgliederversand 2025:201, SchZ Karte 2025"
  end

  describe "Telefonnummern" do
    it "drops an invalid number" do
      values["Telefon p"] = "031 12 34 56"
      expect(check.attributes).not_to have_key("phone_number_landline")
      expect(check.attributes["phone_number_work"]).to eq "+41 44 668 18 01"
      expect(check.attributes["tags"]).to eq "Datenmigration:Telefonnummer ungültig"
      expect(check.person_notes).to eq ["Ungültige Telefonnummer Privat: 031 12 34 56"]
      expect(check.hints).to eq ["Telefon p '031 12 34 56' ist ungültig und wurde nicht übernommen"]
    end

    it "tags several invalid numbers once" do
      values.merge!("Telefon G" => "031 12 34 56", "Natel" => "78")
      expect(check.attributes["tags"]).to eq "Datenmigration:Telefonnummer ungültig"
      expect(check.person_notes).to eq [
        "Ungültige Telefonnummer Geschäft: 031 12 34 56",
        "Ungültige Natelnummer: 78"
      ]
    end

    it "keeps a valid number unchanged" do
      values["Telefon G"] = "044 668 18 01"
      expect(check.attributes["phone_number_work"]).to eq "044 668 18 01"
      expect(check.person_notes).to be_empty
      expect(check.hints).to be_empty
    end

    it "takes a cleaned number and keeps the original as note" do
      values["Telefon G"] = "044 668 18 01 / Fax 044 668 18 00"
      expect(check.attributes["phone_number_work"]).to eq "+41 44 668 18 01"
      expect(check.attributes).not_to have_key("tags")
      expect(check.person_notes).to eq ["Original Telefonnummer Geschäft: 044 668 18 01 / Fax " \
        "044 668 18 00"]
      expect(check.hints).to eq ["Telefon G '044 668 18 01 / Fax 044 668 18 00' wurde als " \
        "+41 44 668 18 01 übernommen"]
    end

    it "cleans a valid number with a comment and keeps the comment in the note" do
      values["Telefon G"] = "044 668 18 01 (Sekretariat)"
      expect(check.attributes["phone_number_work"]).to eq "+41 44 668 18 01"
      expect(check.person_notes).to eq ["Original Telefonnummer Geschäft: 044 668 18 01 " \
        "(Sekretariat)"]
      expect(check.hints).to eq ["Telefon G '044 668 18 01 (Sekretariat)' wurde als " \
        "+41 44 668 18 01 übernommen"]
    end

    it "does not merge an extension into a valid number" do
      values.merge!("Telefon G" => "+49 89 1234-612/611", "Land" => "Deutschland")
      expect(check.attributes["phone_number_work"]).to eq "+49 89 1234612"
    end

    it "drops a number that is only within a comment" do
      values["Natel"] = "(079 123 45 67 nicht mehr benützen, privat)"
      expect(check.attributes).not_to have_key("phone_number_mobile")
      expect(check.attributes["tags"]).to eq "Datenmigration:Telefonnummer ungültig"
      expect(check.person_notes).to eq ["Ungültige Natelnummer: (079 123 45 67 nicht mehr " \
        "benützen, privat)"]
    end

    it "cleans a foreign number with the country of the person" do
      values.merge!("Telefon G" => "(030) 1234567-8", "Land" => "Deutschland")
      expect(check.attributes["phone_number_work"]).to eq "+49 30 12345678"
    end

    it "takes an email in a phone column as additional email" do
      values["Telefon G"] = "Sekretariat@example.com"
      expect(check.attributes).not_to have_key("phone_number_work")
      expect(check.additional_emails).to eq [
        {email: "zwei@example.com", label: "E-Mail zweite"},
        {email: "sekretariat@example.com", label: "aus Telefon G"}
      ]
      expect(check.attributes).not_to have_key("tags")
      expect(check.hints).to eq ["Telefon G 'Sekretariat@example.com' ist eine E-Mail und wurde " \
        "als zusätzliche E-Mail übernommen"]
    end

    it "drops an invalid email in a phone column as invalid number" do
      values["Telefon G"] = "sekretariat@example"
      expect(check.additional_emails).to eq [{email: "zwei@example.com", label: "E-Mail zweite"}]
      expect(check.attributes["tags"]).to eq "Datenmigration:Telefonnummer ungültig"
      expect(check.person_notes).to eq ["Ungültige Telefonnummer Geschäft: sekretariat@example"]
    end
  end

  describe "E-Mails" do
    it "drops an invalid main email" do
      values["E Mail"] = "erika.muster@example"
      expect(check.attributes).not_to have_key("email")
      expect(check.attributes["tags"]).to eq "Datenmigration:E-Mail ungültig"
      expect(check.person_notes).to eq ["Ungültige E-Mail: erika.muster@example"]
    end

    it "drops an invalid additional email" do
      values.merge!("E Mail zweite" => "erika(at)example.com",
        "E Mail dritte" => "drei@example.com")
      expect(check.additional_emails).to eq [{email: "drei@example.com", label: "E-Mail dritte"}]
      expect(check.attributes["tags"]).to eq "Datenmigration:E-Mail ungültig"
      expect(check.person_notes).to eq ["Ungültige E-Mail zweite: erika(at)example.com"]
      expect(check.hints).to eq ["E Mail zweite 'erika(at)example.com' ist ungültig und " \
        "wurde nicht übernommen"]
    end

    context "when the email is taken" do
      let(:email_taken) { true }

      it "moves it to the additional emails" do
        expect(check.attributes).not_to have_key("email")
        expect(check.additional_emails).to eq [
          {email: "erika@example.com", label: "Duplikat"},
          {email: "zwei@example.com", label: "E-Mail zweite"}
        ]
        expect(check.hints).to eq ["E Mail erika@example.com ist bereits vergeben und wurde " \
          "als zusätzliche E-Mail \"Duplikat\" übernommen"]
      end
    end
  end

  describe "Kanton" do
    it "keeps a valid canton" do
      values["Kanton"] = "BE"
      expect(check.attributes["canton"]).to eq "be"
    end

    it "keeps the canton without country" do
      values.merge!("Kanton" => "BE", "Land" => nil)
      expect(check.attributes["canton"]).to eq "be"
    end

    it "drops an invalid canton" do
      values["Kanton"] = "XY"
      expect(check.attributes).not_to have_key("canton")
      expect(check.hints).to eq ["Kanton 'xy' ist ungültig und wurde nicht übernommen"]
      expect(check.person_notes).to eq ["Kanton: XY"]
    end

    it "drops the canton of a foreign address" do
      values.merge!("Kanton" => "FR", "PLZ" => "A-1010", "Land" => "Österreich")
      expect(check.attributes).not_to have_key("canton")
      expect(check.hints).to eq ["Kanton 'fr' wurde nicht übernommen, da das Land AT ist"]
      expect(check.person_notes).to eq ["Kanton: FR"]
    end
  end

  describe "PLZ" do
    it "keeps a valid zip code" do
      values["PLZ"] = "3007"
      expect(check.attributes["zip_code"]).to eq "3007"
    end

    it "validates a foreign zip code by its country" do
      values["PLZ"] = "D-76133"
      expect(check.attributes["zip_code"]).to eq "76133"
    end

    it "drops an invalid zip code" do
      values["PLZ"] = "5012SO"
      expect(check.attributes).not_to have_key("zip_code")
      expect(check.attributes["tags"]).to eq "Datenmigration:PLZ ungültig"
      expect(check.person_notes).to eq ["Ungültige PLZ: 5012SO"]
      expect(check.hints).to eq ["PLZ '5012SO' ist ungültig und wurde nicht übernommen"]
    end
  end
end
