# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

module OekuImport
  class Cells
    INTEGER_FORMAT = /\A\d+\z/
    NO_BREAK_SPACE = " "

    attr_reader :errors

    def initialize(csv_row, errors: [])
      @csv_row = csv_row
      @errors = errors
    end

    def value(column) = @csv_row.fetch(column)&.tr(NO_BREAK_SPACE, " ")&.strip.presence

    def integer(column, required: false)
      raw = value(column)
      return raw.to_i if raw&.match?(INTEGER_FORMAT)

      if raw
        @errors << "#{column} '#{raw}' ist keine ganze Zahl"
      elsif required
        @errors << "#{column} fehlt"
      end
      nil
    end

    def flag?(column) = value(column)&.casecmp?(Mappings::FLAG_VALUE)
  end
end
