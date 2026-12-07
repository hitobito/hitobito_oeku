# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

module OekuImport
  class Row
    attr_reader :line, :id, :attributes, :additional_emails, :websites, :person_notes, :tags,
      :errors, :hints

    def initialize(csv_row, line:)
      @line = line
      @errors = []
      @hints = []
      @tags = []
      @person_notes = []
      @cells = Cells.new(csv_row, errors: @errors)
      @id = @cells.integer(Mappings::ID_COLUMN, required: true)
      @attributes = build_attributes
      @additional_emails = build_additional_emails
      @websites = build_websites
      add_column_tags_and_notes
    end

    def member_number = value(Mappings::ID_COLUMN)

    def first_name = value("Vorname")

    def last_name = value("Name")

    def company_name
      value("Organisation")&.split("\n")&.map(&:strip)&.compact_blank&.join(" ")
    end

    def email = value("E Mail")&.downcase

    def skip_reason
      return unless id && id > Mappings::ID_MAXIMUM

      "#{Mappings::ID_COLUMN} #{id} ist grösser als #{Mappings::ID_MAXIMUM} " \
        "und wurde als Ausreisser nicht importiert"
    end

    private

    def value(column) = @cells.value(column)

    def build_attributes
      {
        "id" => id,
        "email" => email,
        "language" => language,
        "confession" => confession
      }.merge(name_attributes, address_attributes, phone_attributes).compact
    end

    def name_attributes
      {
        "first_name" => first_name,
        "last_name" => last_name,
        "company_name" => company_name,
        "company" => company_name.present? && first_name.nil? && last_name.nil?,
        "gender" => gender
      }
    end

    def address_attributes
      street, housenumber = street_and_housenumber
      zip_code, country = zip_code_and_country
      {
        "street" => street,
        "housenumber" => housenumber,
        "postbox" => value("Postfach"),
        "zip_code" => zip_code,
        "town" => value("Ort"),
        "country" => country,
        "canton" => value("Kanton")&.downcase
      }
    end

    def phone_attributes
      Mappings::CONTACT_FIELDS.select { |_, field| field[:type] == :phone }
        .to_h { |column, _| [Mappings::CONTACT_ATTRIBUTES[column], value(column)] }
    end

    def gender
      salutation = value("Herr Frau")
      return if salutation.nil?

      @person_notes << "#{Mappings::SALUTATION_NOTE_PREFIX}#{salutation}"
      Mappings::GENDERS[salutation.downcase]
    end

    # Splits a trailing housenumber, or else a leading one. Streets with text before and after
    # the number or without any letter are kept as they are.
    def street_and_housenumber
      raw = value("Strasse")
      return [raw, nil] if raw.nil?

      trailing = split_housenumber(raw, Mappings::TRAILING_HOUSENUMBER) do |match|
        raw[0...match.begin(0)].sub(Mappings::TRAILING_STREET_SEPARATOR, "")
      end
      trailing || split_housenumber(raw, Mappings::LEADING_HOUSENUMBER) do |match|
        raw[match.end(0)..].sub(Mappings::LEADING_STREET_SEPARATOR, "")
      end || [raw, nil]
    end

    def split_housenumber(raw, format)
      match = format.match(raw)
      return if match.nil?

      street = yield match
      [street, match[:number]] if street.match?(/\p{L}/)
    end

    def zip_code_and_country
      raw = value("PLZ")
      country = country_from_column
      match = raw && Mappings::ZIP_PREFIX_FORMAT.match(raw)
      return [raw, country] unless match

      prefix_country = Mappings::ZIP_PREFIXES[match[:prefix].upcase]
      return [raw, country] unless prefix_country

      if country && country != prefix_country
        @hints << "Land '#{value("Land")}' passt nicht zu PLZ '#{raw}', " \
          "Land #{prefix_country} aus PLZ übernommen"
      end
      [match[:zip_code], prefix_country]
    end

    def country_from_column
      raw = value("Land")
      return if raw.nil?

      Mappings::COUNTRIES.fetch(raw.downcase) do
        @tags << Mappings::INVALID_COUNTRY_TAG
        @person_notes << "Ungültiges Land: #{raw}"
        @hints << "Land '#{raw}' ist unbekannt und wurde nicht übernommen"
        nil
      end
    end

    def language
      raw = value("Sprache")
      return if raw.nil?

      Mappings::LANGUAGES.fetch(raw.downcase) do
        @errors << "Sprache '#{raw}' ist nicht zugeordnet"
        nil
      end
    end

    def confession
      raw = value("Konfession")
      return if raw.nil?

      Mappings::CONFESSIONS.fetch(raw.downcase) do
        @person_notes << "#{Mappings::CONFESSION_NOTE_PREFIX}#{raw}"
        Mappings::OTHER_CONFESSION
      end
    end

    def build_additional_emails
      Mappings::ADDITIONAL_EMAIL_COLUMNS.filter_map do |column, label|
        {column:, email: value(column).downcase, label:} if value(column)
      end
    end

    def build_websites
      value(Mappings::WEBSITE_COLUMN).to_s.split(Mappings::WEBSITE_SEPARATOR)
        .map { |website| website.gsub(/[[:space:]]/, "") }.compact_blank
    end

    def add_column_tags_and_notes
      add_value_tags
      add_flag_tags
      add_noted_tags
      @person_notes << value(Mappings::PLAIN_NOTE_COLUMN) if value(Mappings::PLAIN_NOTE_COLUMN)
    end

    def add_value_tags
      filled(Mappings::VALUE_TAG_COLUMNS).each do |column|
        @tags << "#{Mappings.tag_name(column)}:#{value(column)}"
      end
    end

    def add_flag_tags
      filled(Mappings::FLAG_TAG_COLUMNS).each do |column|
        @tags << Mappings.tag_name(column)
        @person_notes << column_note(column) unless @cells.flag?(column)
      end
    end

    def add_noted_tags
      filled(Mappings::NOTED_TAG_COLUMNS).each do |column|
        @tags << Mappings.tag_name(column)
        @person_notes << column_note(column)
      end
    end

    def filled(columns) = columns.select { |column| value(column) }

    def column_note(column) = "#{Mappings.tag_name(column)}: #{value(column)}"
  end
end
