# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

module OekuImport
  class CheckedRow
    delegate :id, :line, :websites, :errors, :member_number, :first_name, :last_name,
      :company_name, to: :@row

    attr_reader :attributes, :additional_emails, :hints, :person_notes

    def initialize(row, email_taken:)
      @row = row
      @attributes = row.attributes.dup
      @hints = row.hints.dup
      @person_notes = row.person_notes.dup
      @tags = row.tags.dup
      check_contact_data(email_taken)
      check_canton
      check_zip_code
      @attributes["tags"] = @tags.uniq.join(", ") if @tags.any?
    end

    private

    def check_contact_data(email_taken)
      invalid_types = (check_additional_emails + check_contact_fields).uniq
      @tags.concat(Mappings::INVALID_CONTACT_TAGS.values_at(*invalid_types))
      check_duplicate_email if email_taken
    end

    def check_contact_fields
      Mappings::CONTACT_FIELDS.filter_map do |column, field|
        key = Mappings::CONTACT_ATTRIBUTES.fetch(column)
        value = @attributes[key]
        next if value.nil? || contact_taken?(column, field, value, main: key == "email")

        @attributes.delete(key)
        invalid(column, field[:label], value)
        field[:type]
      end
    end

    def contact_taken?(column, field, value, main:)
      return valid_email?(value, main:) if field[:type] == :email

      phone_taken?(column, field, value)
    end

    # A number with extras like text or an extension is cleaned even if it is valid as a whole,
    # as the extras would otherwise be dropped silently or merged into the number.
    def phone_taken?(column, field, value)
      return true if valid_phone?(value) && !PhoneNumberCleaner.extras?(value)

      number = PhoneNumberCleaner.new(value, @attributes["country"]).number
      phone_as_email(column, value) || take_phone(column, field, value, number)
    end

    def take_phone(column, field, value, number)
      return if number.nil?

      @attributes[Mappings::CONTACT_ATTRIBUTES.fetch(column)] = number
      @person_notes << "Original #{field[:label]}: #{value}"
      @hints << "#{column} '#{value}' wurde als #{number} übernommen"
    end

    def phone_as_email(column, value)
      email = value.downcase
      return unless email.include?("@") && valid_email?(email)

      @attributes.delete(Mappings::CONTACT_ATTRIBUTES.fetch(column))
      @additional_emails << {email:, label: "aus #{column}"}
      @hints << "#{column} '#{value}' ist eine E-Mail und wurde als zusätzliche E-Mail übernommen"
    end

    def check_additional_emails
      valid, invalid = @row.additional_emails.partition { |entry| valid_email?(entry[:email]) }
      @additional_emails = valid.map { |entry| entry.slice(:email, :label) }
      invalid.map do |entry|
        invalid(entry[:column], entry[:label], entry[:email])
        :email
      end
    end

    def check_duplicate_email
      email = @attributes.delete("email")
      return unless email

      @additional_emails.unshift({email:, label: Mappings::DUPLICATE_EMAIL_LABEL})
      @hints << "E Mail #{email} ist bereits vergeben und wurde als zusätzliche " \
        "E-Mail \"#{Mappings::DUPLICATE_EMAIL_LABEL}\" übernommen"
    end

    def check_canton
      canton = @attributes["canton"]
      return if canton.nil?

      if !Countries.swiss?(@attributes["country"])
        @hints << "Kanton '#{canton}' wurde nicht übernommen, da das Land " \
          "#{@attributes["country"]} ist"
      elsif Cantons.short_name_strings.exclude?(canton)
        @hints << "Kanton '#{canton}' ist ungültig und wurde nicht übernommen"
      else
        return
      end
      @attributes.delete("canton")
      @person_notes << "#{Mappings::CANTON_NOTE_PREFIX}#{canton.upcase}"
    end

    def check_zip_code
      zip_code = @attributes["zip_code"]
      return if zip_code.nil? || valid_zip_code?(zip_code)

      @attributes.delete("zip_code")
      @tags << Mappings::INVALID_ZIP_TAG
      @person_notes << "Ungültige PLZ: #{zip_code}"
      @hints << "PLZ '#{zip_code}' ist ungültig und wurde nicht übernommen"
    end

    def invalid(column, label, value)
      @person_notes << "Ungültige #{label}: #{value}"
      @hints << "#{column} '#{value}' ist ungültig und wurde nicht übernommen"
    end

    def valid_phone?(number)
      ::PhoneNumber.new(number:).tap(&:validate).errors[:number].empty?
    end

    def valid_zip_code?(zip_code)
      ::Person.new(zip_code:, country: @attributes["country"]).tap(&:validate)
        .errors[:zip_code].empty?
    end

    def valid_email?(email, main: false)
      Truemail.valid?(email) && (!main || Devise.email_regexp.match?(email))
    end
  end
end
