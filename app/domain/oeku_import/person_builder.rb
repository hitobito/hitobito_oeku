# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

module OekuImport
  class PersonBuilder
    NESTED_ASSOCIATIONS = [:roles, :additional_emails, :phone_numbers, :social_accounts].freeze

    def initialize(group)
      @group = group
    end

    def build(checked)
      ::Person.new.tap do |person|
        Import::Person.new(person, checked.attributes.dup, override: true, can_manage_tags: true)
          .populate
        build_additional_emails(person, checked)
        build_websites(person, checked)
        person.roles << Mappings::IMPORT_ROLE.new(group: @group, start_on: Date.current)
        build_notes(person, checked.person_notes)
      end
    end

    def error_messages(person)
      own = person.errors.reject { |error| nested_error?(error) }
      own.map(&:full_message) + nested_error_messages(person)
    end

    private

    def nested_error?(error)
      NESTED_ASSOCIATIONS.include?(error.attribute.to_s.split(".").first.to_sym)
    end

    def nested_error_messages(person)
      NESTED_ASSOCIATIONS.flat_map { |name| person.public_send(name).to_a }.flat_map do |record|
        model = record.class.model_name.human
        record.errors.full_messages.map { |message| "#{model}: #{message}" }
      end
    end

    def build_additional_emails(person, checked)
      checked.additional_emails.each do |entry|
        person.additional_emails.build(
          email: entry[:email],
          label: entry[:label],
          category_id: additional_email_category&.id
        )
      end
    end

    def build_websites(person, checked)
      checked.websites.each do |name|
        person.social_accounts.build(name:, category_id: website_category&.id)
      end
    end

    def build_notes(person, texts)
      texts.each { |text| person.notes.build(text:, author: root_person) }
    end

    def root_person = @root_person ||= ::Person.root

    def website_category
      @website_category ||= ContactAccountCategory
        .for(SocialAccount.sti_name, ::Person.sti_name)
        .find_by(key: "website")
    end

    def additional_email_category
      @additional_email_category ||= ContactAccountCategory
        .for(AdditionalEmail.sti_name, ::Person.sti_name)
        .find_by(key: Mappings::ADDITIONAL_EMAIL_CATEGORY)
    end
  end
end
