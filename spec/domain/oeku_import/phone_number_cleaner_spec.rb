# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

require "spec_helper"

describe OekuImport::PhoneNumberCleaner do
  def clean(raw, country = "CH") = described_class.new(raw, country).number

  {
    "01 668 18 01" => "+41 44 668 18 01",
    "01/6681801" => "+41 44 668 18 01",
    "044 668 18 01 / Fax 044 668 18 00" => "+41 44 668 18 01",
    "044 668 18 01 fax 044 668 18 00" => "+41 44 668 18 01",
    "044 668 18 01/044 668 18 00 (auf Anmeldung)" => "+41 44 668 18 01",
    "044 668 18 01 / dir. 044 668 18 00" => "+41 44 668 18 01",
    "044 668 18 01 oder 044 668 18 00" => "+41 44 668 18 01",
    "044 668 18 01 (Pfarramt) 044 668 18 00 (Sekretariat)" => "+41 44 668 18 01",
    "041 668 18 01 (041 668 18 00 F. Muster)" => "+41 41 668 18 01",
    "044 668 18 01/28" => "+41 44 668 18 01",
    "044 668 18 01 (33)" => "+41 44 668 18 01",
    "044 668 18 01 (Sekretariat)" => "+41 44 668 18 01",
    "044 668 18 01 (" => "+41 44 668 18 01",
    "Fax 044 668 18 01" => "+41 44 668 18 01",
    "O44 668 18 01" => "+41 44 668 18 01",
    "041 44 668 18 01" => "+41 44 668 18 01",
    "041 (0)44 668 18 01" => "+41 44 668 18 01",
    "(0)44 668 18 01" => "+41 44 668 18 01",
    "Ge: 044 668 18 01" => "+41 44 668 18 01",
    "044 668 18 01 Direktwahl" => "+41 44 668 18 01",
    "2540 \n+41 79 123 45 67" => "+41 79 123 45 67"
  }.each do |raw, number|
    it "cleans #{raw.inspect}" do
      expect(clean(raw)).to eq number
    end
  end

  it "uses the country of the person for numbers without country code" do
    expect(clean("(030) 1234567-8", "DE")).to eq "+49 30 12345678"
  end

  it "reads a separate country code with zero of the country of the person" do
    expect(clean("049 30 12345678", "DE")).to eq "+49 30 12345678"
  end

  it "removes an extension instead of merging it into the number" do
    expect(clean("+49 89 1234-612/611", "DE")).to eq "+49 89 1234612"
  end

  it "uses the default country without country" do
    expect(clean("01 668 18 01", nil)).to eq "+41 44 668 18 01"
  end

  it "replaces the Zurich area code only for Swiss numbers" do
    expect(clean("01 668 18 01", "DE")).not_to eq "+41 44 668 18 01"
  end

  ["031 12 34 56", "044 668 18 0", "668 18 01", "78", "sekretariat@example.com", "",
    "(079 123 45 67 nicht mehr benützen, privat)"].each do |raw|
    it "finds no number in #{raw.inspect}" do
      expect(clean(raw)).to be_nil
    end
  end

  describe ".extras?" do
    ["044 668 18 01 (Sekretariat)", "043 668 18 01 Muster", "Fax 044 668 18 01",
      "044 668 18 01/28", "044 668 18 01 (33)", "044 668 18 01 ("].each do |raw|
      it "is true for #{raw.inspect}" do
        expect(described_class.extras?(raw)).to eq true
      end
    end

    ["044 668 18 01", "044/6681801", "(0)44 668 18 01", "+41 (0)44 668 18 01",
      "+49 30/12345678", "(030) 1234567-8"].each do |raw|
      it "is false for #{raw.inspect}" do
        expect(described_class.extras?(raw)).to eq false
      end
    end
  end
end
