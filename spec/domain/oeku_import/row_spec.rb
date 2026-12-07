# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

require "spec_helper"

describe OekuImport::Row do
  let(:headers) { OekuImport::Mappings::REQUIRED_HEADERS }
  let(:base_values) do
    {"Mitgliedernr." => "4711", "Vorname" => "Erika", "Name" => "Muster", "Sprache" => "deutsch"}
  end
  let(:values) { {} }

  subject(:row) { build_row(base_values.merge(values)) }

  def build_row(data)
    csv_row = CSV::Row.new(headers, headers.map { |header| data[header] })
    described_class.new(csv_row, line: 7)
  end

  def attrs = row.attributes

  describe "Mitgliedernr." do
    it "becomes the id" do
      expect(row.id).to eq 4711
      expect(attrs["id"]).to eq 4711
      expect(row.errors).to be_empty
    end

    it "is required" do
      values["Mitgliedernr."] = nil
      expect(row.id).to be_nil
      expect(row.errors).to eq ["Mitgliedernr. fehlt"]
    end

    it "must be an integer" do
      values["Mitgliedernr."] = "47a"
      expect(row.errors).to eq ["Mitgliedernr. '47a' ist keine ganze Zahl"]
    end

    it "is no skip reason up to the maximum" do
      values["Mitgliedernr."] = "999999"
      expect(row.skip_reason).to be_nil
    end

    it "skips an outlier above the maximum" do
      values["Mitgliedernr."] = "14531000"
      expect(row.skip_reason).to eq "Mitgliedernr. 14531000 ist grösser als 999999 und wurde " \
        "als Ausreisser nicht importiert"
    end
  end

  describe "Name und Organisation" do
    it "imports a person without company" do
      expect(attrs).to include("first_name" => "Erika", "last_name" => "Muster",
        "company" => false)
      expect(attrs).not_to have_key("company_name")
    end

    it "flags an organisation without names as company" do
      values.merge!("Vorname" => nil, "Name" => nil, "Organisation" => "Ref. Kirchgemeinde")
      expect(attrs).to include("company_name" => "Ref. Kirchgemeinde", "company" => true)
    end

    it "sets the company name of a person without flagging it as company" do
      values.merge!("Vorname" => nil, "Organisation" => "Ref. Kirchgemeinde")
      expect(attrs).to include("last_name" => "Muster", "company_name" => "Ref. Kirchgemeinde",
        "company" => false)
    end

    it "sets no company name without names and organisation, even with an email" do
      values.merge!("Vorname" => nil, "Name" => nil, "E Mail" => "info@example.com")
      expect(attrs).not_to have_key("company_name")
      expect(attrs["company"]).to eq false
      expect(row.hints).to be_empty
    end

    it "joins the lines of the organisation" do
      values["Organisation"] = "Schweiz. Vereinigung für\n Sonnenenergie\n"
      expect(attrs["company_name"]).to eq "Schweiz. Vereinigung für Sonnenenergie"
    end
  end

  describe "Anrede" do
    {"Herrn" => "m", "Monsieur" => "m", "Herrn Bischof" => "m", "Frère" => "m",
     "Frau" => "w", "Madame" => "w", "Schwester" => "w",
     "Priorin" => "w"}.each do |salutation, gender|
      it "maps #{salutation} to #{gender}" do
        values["Herr Frau"] = salutation
        expect(attrs["gender"]).to eq gender
      end
    end

    ["Herr und Frau", "Monsieur et Madame", "An", "31.03.2022"].each do |salutation|
      it "sets no gender for #{salutation}" do
        values["Herr Frau"] = salutation
        expect(attrs).not_to have_key("gender")
      end
    end

    it "is kept as note" do
      values["Herr Frau"] = "Herrn Pfarrer"
      expect(row.person_notes).to eq ["Anrede: Herrn Pfarrer"]
    end

    it "adds no note when empty" do
      expect(attrs).not_to have_key("gender")
      expect(row.person_notes).to be_empty
    end
  end

  describe "Adresse" do
    describe "Strasse und Hausnummer" do
      {
        "Musterstrasse 82/61" => ["Musterstrasse", "82/61"],
        "Dorfstrasse 7-13" => ["Dorfstrasse", "7-13"],
        "Chemin des Fleurs 4A" => ["Chemin des Fleurs", "4A"],
        "Lagerstrasse 12 E" => ["Lagerstrasse", "12 E"],
        "place du Marché 6bis" => ["place du Marché", "6bis"],
        "Musterstr.11" => ["Musterstr.", "11"],
        "Höheweg, 57" => ["Höheweg", "57"],
        "11, ch. des Lilas" => ["ch. des Lilas", "11"],
        "15 Rue des Fleurs" => ["Rue des Fleurs", "15"],
        "1a ch Champ Fleury" => ["ch Champ Fleury", "1a"],
        "1 bis quai du Lac" => ["quai du Lac", "1 bis"],
        "4 Chemin du Jura" => ["Chemin du Jura", "4"]
      }.each do |raw, (street, housenumber)|
        it "splits '#{raw}'" do
          values["Strasse"] = raw
          expect(attrs).to include("street" => street, "housenumber" => housenumber)
        end
      end

      ["Montmirail", "Oberdorf 2, Pfarrhaus", "Musterstrasse 11 / Beaulieu",
        "Musterstrasse 51/Unitobler", "Musterplatz 6/5.Stock", "Utca 2/B-6/37",
        "Avenue du Lac24", "1234"].each do |raw|
        it "keeps '#{raw}' as street" do
          values["Strasse"] = raw
          expect(attrs["street"]).to eq raw
          expect(attrs).not_to have_key("housenumber")
        end
      end
    end

    it "maps the remaining address columns" do
      values.merge!("Postfach" => "Postfach 118", "PLZ" => "3007", "Ort" => "Bern",
        "Kanton" => "BE", "Land" => "CH")
      expect(attrs).to include("postbox" => "Postfach 118", "zip_code" => "3007",
        "town" => "Bern", "canton" => "be", "country" => "CH")
    end

    it "maps the country names" do
      values["Land"] = "Deutschland"
      expect(attrs["country"]).to eq "DE"
    end

    it "leaves an empty country empty" do
      values["PLZ"] = "76125"
      expect(attrs).not_to have_key("country")
    end

    it "notes and tags an unknown country" do
      values["Land"] = "www.example.ch"
      expect(attrs).not_to have_key("country")
      expect(row.tags).to eq ["Datenmigration:Land ungültig"]
      expect(row.person_notes).to eq ["Ungültiges Land: www.example.ch"]
      expect(row.hints).to eq ["Land 'www.example.ch' ist unbekannt und wurde " \
        "nicht übernommen"]
    end

    describe "PLZ mit Länderpräfix" do
      it "strips the prefix and sets the country" do
        values["PLZ"] = "D-76133"
        expect(attrs).to include("zip_code" => "76133", "country" => "DE")
      end

      it "accepts a lowercase prefix and spaces" do
        values["PLZ"] = "fl - 9494"
        expect(attrs).to include("zip_code" => "9494", "country" => "LI")
      end

      it "agrees with the country column" do
        values.merge!("PLZ" => "L-2014", "Land" => "LU")
        expect(attrs).to include("zip_code" => "2014", "country" => "LU")
        expect(row.hints).to be_empty
      end

      it "overrides a different country column with a hint" do
        values.merge!("PLZ" => "A-1010", "Land" => "Deutschland")
        expect(attrs["country"]).to eq "AT"
        expect(row.hints).to eq ["Land 'Deutschland' passt nicht zu PLZ 'A-1010', " \
          "Land AT aus PLZ übernommen"]
      end

      it "keeps the zip code with an unknown prefix" do
        values["PLZ"] = "X-1234"
        expect(attrs["zip_code"]).to eq "X-1234"
        expect(attrs).not_to have_key("country")
      end
    end
  end

  describe "Sprache" do
    it "maps deutsch and franz" do
      expect(attrs["language"]).to eq "de"
      expect(build_row(base_values.merge("Sprache" => "franz")).attributes["language"]).to eq "fr"
    end

    it "fails on an unknown language" do
      values["Sprache"] = "italienisch"
      expect(row.errors).to eq ["Sprache 'italienisch' ist nicht zugeordnet"]
    end
  end

  describe "Konfession" do
    {"Evang.-ref." => "reformiert", "Röm.-kath." => "katholisch",
     "Christkath." => "christkatholisch", "Evang.-meth." => "methodistisch",
     "Evang.-luth." => "lutheranisch"}.each do |raw, confession|
      it "maps #{raw} to #{confession}" do
        values["Konfession"] = raw
        expect(attrs["confession"]).to eq confession
        expect(row.person_notes).to be_empty
      end
    end

    it "maps other confessions to other and keeps them as note" do
      values["Konfession"] = "Mennonit"
      expect(attrs["confession"]).to eq "other"
      expect(row.person_notes).to eq ["Konfession: Mennonit"]
    end
  end

  describe "Kontaktdaten" do
    it "maps the phone numbers by category" do
      values.merge!("Telefon G" => "044 668 18 01", "Telefon p" => "044 668 18 00",
        "Natel" => "079 123 45 67")
      expect(attrs).to include("phone_number_work" => "044 668 18 01",
        "phone_number_landline" => "044 668 18 00", "phone_number_mobile" => "079 123 45 67")
    end

    it "replaces no-break spaces" do
      values["Natel"] = "079\u00A0123 45 67"
      expect(attrs["phone_number_mobile"]).to eq "079 123 45 67"
    end

    it "downcases the email" do
      values["E Mail"] = "Erika@Example.com"
      expect(attrs["email"]).to eq "erika@example.com"
    end

    it "collects the additional emails with their label" do
      values.merge!("E Mail zweite" => "Zwei@example.com", "E_Mail vierte" => "vier@example.com")
      expect(row.additional_emails).to eq [
        {column: "E Mail zweite", email: "zwei@example.com", label: "E-Mail zweite"},
        {column: "E_Mail vierte", email: "vier@example.com", label: "E-Mail vierte"}
      ]
    end

    it "splits the websites" do
      values["Internetseite"] = "www.example.ch,\nwww.example.org, www. example.com"
      expect(row.websites).to eq ["www.example.ch", "www.example.org",
        "www.example.com"]
    end
  end

  describe "Tags und Notizen" do
    it "sets hierarchical tags with the value" do
      values.merge!("Mitgliederversand: 2025" => "101",
        "Mitgliederversand: 2026" => "KM - neu 2026",
        "SchZ: 2026 Massenversand" => "cb (Ref BEJUSO)")
      expect(row.tags).to eq ["Mitgliederversand 2025:101", "Mitgliederversand 2026:KM - neu 2026",
        "SchZ 2026 Massenversand:cb (Ref BEJUSO)"]
      expect(row.person_notes).to be_empty
    end

    it "sets a simple tag for x" do
      values.merge!("SchZ: Karte 2025" => "x", "Shop: Paroisses vertes" => "X")
      expect(row.tags).to eq ["SchZ Karte 2025", "Shop Paroisses vertes"]
      expect(row.person_notes).to be_empty
    end

    it "sets a simple tag and a note for other values" do
      values.merge!("NL" => "28.4.2021", "SchZ: Bestellung 2025" => "x 1x ADOK",
        "Doppelmitgliedschaft oeku/EcoEglise" => "Doppelmitglied")
      expect(row.tags).to eq ["NL", "SchZ Bestellung 2025", "Doppelmitgliedschaft oeku/EcoEglise"]
      expect(row.person_notes).to eq ["NL: 28.4.2021", "SchZ Bestellung 2025: x 1x ADOK",
        "Doppelmitgliedschaft oeku/EcoEglise: Doppelmitglied"]
    end

    it "always notes the Medienverteiler" do
      values["Medienverteiler"] = "x"
      expect(row.tags).to eq ["Medienverteiler"]
      expect(row.person_notes).to eq ["Medienverteiler: x"]
    end

    it "always tags and notes oeku-NR 2026" do
      values["oeku-NR: 2026"] = "14.06201221"
      expect(row.tags).to eq ["oeku-NR 2026"]
      expect(row.person_notes).to eq ["oeku-NR 2026: 14.06201221"]
    end

    it "keeps the Notizen as one note" do
      values["Notizen"] = "18.11.2025: Erinnerung\n09.01.2025: Anruf"
      expect(row.person_notes).to eq ["18.11.2025: Erinnerung\n09.01.2025: Anruf"]
    end

    it "sets neither tags nor notes for empty columns" do
      expect(row.tags).to be_empty
      expect(row.person_notes).to be_empty
    end
  end
end
