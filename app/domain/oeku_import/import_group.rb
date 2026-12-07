# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

module OekuImport
  class ImportGroup
    attr_reader :group

    def self.resolve(root = Group.root)
      attrs = {parent_id: root.id, name: Mappings::IMPORT_GROUP_NAME}
      existing = Mappings::IMPORT_GROUP_TYPE.find_by(attrs)
      existing ? new(existing, created: false) : new(Mappings::IMPORT_GROUP_TYPE.create!(attrs))
    end

    def initialize(group, created: true)
      @group = group
      @created = created
    end

    def created? = @created
  end
end
