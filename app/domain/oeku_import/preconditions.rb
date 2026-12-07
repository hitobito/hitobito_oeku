# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

module OekuImport
  class Preconditions
    def self.check!(root = Group.root) = new(root).check!

    def initialize(root)
      @root = root
    end

    def check!
      assert_categories(PhoneNumber, Mappings::PHONE_CATEGORIES, "Telefonkategorien")
      assert_categories(AdditionalEmail, [Mappings::ADDITIONAL_EMAIL_CATEGORY],
        "E-Mail-Kategorien")
      assert_categories(SocialAccount, ["website"], "Social-Media-Kategorien")
      assert_root_group
      assert_root_person
    end

    private

    def assert_categories(model, keys, label)
      existing = ContactAccountCategory.for(model.sti_name, ::Person.sti_name).pluck(:key)
      missing = keys - existing
      raise Error, "#{label} nicht gefunden: #{missing.join(", ")}" if missing.any?
    end

    def assert_root_group
      return if @root.possible_children.include?(Mappings::IMPORT_GROUP_TYPE)

      raise Error, "Unter #{@root} kann keine Gruppe " \
        "#{Mappings::IMPORT_GROUP_TYPE.model_name.human} angelegt werden"
    end

    def assert_root_person
      raise Error, "Root-User #{Settings.root_email} nicht gefunden" unless ::Person.root
    end
  end
end
