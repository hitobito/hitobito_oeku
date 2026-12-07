# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

module OekuImport
  module Mappings
    ID_COLUMN = "Mitgliedernr."
    # rows with a higher Mitgliedernr. are outliers and get skipped
    ID_MAXIMUM = 999_999

    IMPORT_GROUP_TYPE = Group::DachverbandEinzelmitglieder
    IMPORT_GROUP_NAME = "Import Datenmigration"
    IMPORT_ROLE = Group::DachverbandEinzelmitglieder::Einzelmitglied

    GENDERS = {
      "herr" => "m",
      "herrn" => "m",
      "herrn bischof" => "m",
      "herrn pfarrer" => "m",
      "herrn pfr." => "m",
      "monsieur" => "m",
      "abbé" => "m",
      "bruder" => "m",
      "curé" => "m",
      "frère" => "m",
      "frau" => "w",
      "madame" => "w",
      "madam" => "w",
      "priorin" => "w",
      "schwester" => "w"
    }.freeze

    SALUTATION_NOTE_PREFIX = "Anrede: "

    COUNTRIES = {
      "ch" => "CH",
      "de" => "DE",
      "deutschland" => "DE",
      "at" => "AT",
      "österreich" => "AT",
      "france" => "FR",
      "franc" => "FR",
      "fürstentum lichtenstein" => "LI",
      "lu" => "LU",
      "belgien" => "BE",
      "rumänien" => "RO",
      "ungarn" => "HU",
      "canada" => "CA"
    }.freeze

    ZIP_PREFIX_FORMAT = /\A(?<prefix>[A-Z]{1,2})\s*-\s*(?<zip_code>\d+)\z/i
    ZIP_PREFIXES = {
      "A" => "AT",
      "AT" => "AT",
      "B" => "BE",
      "D" => "DE",
      "DE" => "DE",
      "E" => "ES",
      "F" => "FR",
      "FR" => "FR",
      "FL" => "LI",
      "H" => "HU",
      "L" => "LU",
      "RO" => "RO"
    }.freeze

    CANTON_NOTE_PREFIX = "Kanton: "

    # digits with an optional letter or bis/ter suffix, optionally a range with / or -
    HOUSENUMBER = %r{\d+(?:\s?(?:bis|ter)|\s?[a-z])?(?:\s?[/-]\s?\d+(?:\s?(?:bis|ter)|\s?[a-z])?)?}i
    # the housenumber must be separated from the street by a non-word character other than / or -
    TRAILING_HOUSENUMBER = %r{(?<![\p{Word}/-])(?<number>#{HOUSENUMBER})\z}i
    LEADING_HOUSENUMBER = %r{\A(?<number>#{HOUSENUMBER})(?![\p{Word}/-])}i
    TRAILING_STREET_SEPARATOR = /[\s,;]+\z/
    LEADING_STREET_SEPARATOR = /\A[\s,;.]+/

    LANGUAGES = {
      "deutsch" => "de",
      "franz" => "fr"
    }.freeze

    CONFESSIONS = {
      "evang.-ref." => "reformiert",
      "röm.-kath." => "katholisch",
      "christkath." => "christkatholisch",
      "evang.-meth." => "methodistisch",
      "evang.-luth." => "lutheranisch"
    }.freeze
    OTHER_CONFESSION = "other"
    CONFESSION_NOTE_PREFIX = "Konfession: "

    CONTACT_FIELDS = {
      "Telefon G" => {type: :phone, category: "work", label: "Telefonnummer Geschäft"},
      "Telefon p" => {type: :phone, category: "landline", label: "Telefonnummer Privat"},
      "Natel" => {type: :phone, category: "mobile", label: "Natelnummer"},
      "E Mail" => {type: :email, attribute: "email", label: "E-Mail"}
    }.freeze
    CONTACT_ATTRIBUTES = CONTACT_FIELDS.to_h do |column, field|
      [column, field[:attribute] || "phone_number_#{field[:category]}"]
    end.freeze
    PHONE_CATEGORIES = CONTACT_FIELDS.values.filter_map { |field| field[:category] }.freeze

    # column => label of the additional email
    ADDITIONAL_EMAIL_COLUMNS = {
      "E Mail zweite" => "E-Mail zweite",
      "E Mail dritte" => "E-Mail dritte",
      "E_Mail vierte" => "E-Mail vierte"
    }.freeze
    ADDITIONAL_EMAIL_CATEGORY = "other"
    DUPLICATE_EMAIL_LABEL = "Duplikat"

    WEBSITE_COLUMN = "Internetseite"
    WEBSITE_SEPARATOR = /[,\n]/

    INVALID_CONTACT_TAGS = {
      phone: "Datenmigration:Telefonnummer ungültig",
      email: "Datenmigration:E-Mail ungültig"
    }.freeze
    INVALID_ZIP_TAG = "Datenmigration:PLZ ungültig"
    INVALID_COUNTRY_TAG = "Datenmigration:Land ungültig"

    # Tag names are the column names without colons, as a colon separates the levels of a
    # hierarchical tag.

    # hierarchical tag "<column>:<value>"
    VALUE_TAG_COLUMNS = [
      "Mitgliederversand: 2025",
      "Mitgliederversand: 2026",
      "SchZ: 2026 Massenversand"
    ].freeze

    # simple tag, plus a note "<column>: <value>" unless the value is just FLAG_VALUE
    FLAG_TAG_COLUMNS = [
      "NL",
      "SchZ: Karte 2025",
      "SchZ: Bestellung 2025",
      "SchZ: Bestellung 2026",
      "MV: 2026",
      "Shop: Es werde grün",
      "Shop: Leitfaden Energie sparen",
      "Shop: Paroisses vertes",
      "Doppelmitgliedschaft oeku/EcoEglise",
      "UMS: KUB",
      "oeku-NR"
    ].freeze
    FLAG_VALUE = "x"

    # simple tag, plus a note "<column>: <value>" in any case
    NOTED_TAG_COLUMNS = ["Medienverteiler", "oeku-NR: 2026"].freeze

    # note with the plain value
    PLAIN_NOTE_COLUMN = "Notizen"

    REQUIRED_HEADERS = ([
      ID_COLUMN, "Herr Frau", "Name", "Vorname", "Organisation", "Strasse", "Postfach", "PLZ",
      "Ort", "Kanton", "Land", "Konfession", "Sprache", WEBSITE_COLUMN, PLAIN_NOTE_COLUMN
    ] + CONTACT_FIELDS.keys + ADDITIONAL_EMAIL_COLUMNS.keys + VALUE_TAG_COLUMNS +
      FLAG_TAG_COLUMNS + NOTED_TAG_COLUMNS).freeze

    def self.tag_name(column) = column.delete(":")
  end
end
