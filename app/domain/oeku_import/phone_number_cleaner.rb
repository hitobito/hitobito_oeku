# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

module OekuImport
  # Tries to find a valid phone number in a cell value that is not valid as a whole or contains
  # extras, e.g. several numbers, comments, extensions or outdated formats. Returns the first
  # valid number in international format, or nil.
  class PhoneNumberCleaner
    # text, an extension at the end or an unclosed parenthesis, which a number valid as a whole
    # would silently drop or merge into the number
    EXTRAS = %r{\p{L}|/\s*\d{1,3}\z|\(\s*\d{1,3}\s*\)\s*\z|\(\s*\z}
    COMMENT = /\([^)]*\p{L}[^)]*\)/
    # separates several numbers within a cell
    SEPARATOR = %r{\n|\s{2,}|\s/\s|/\s*(?=\+|0\d)|\boder\b|\bfax\b}i
    LEADING_TEXT = /\A[^\d+(]+/
    TRAILING_TEXT = /[^\d)]+\z/
    EXTENSION = %r{\s*(?:/\s*\d{1,3}|\(\s*\d{1,3}\s*\))\z}
    # country code written with 0 instead of + as separate group, e.g. "049 517 293 40 43" or
    # "041 (0)26 684 25 66"
    COUNTRY_CODE_WITH_ZERO = /\A0(?<code>\d{2})(?:\s*\(0\))?\s+/
    SWISS_CALLING_CODE = "41"
    TRUNK_ZERO = /\A\(0\)\s*/
    # Zurich area code 01 was replaced by 044 in 2002
    ZURICH_AREA_CODE = /\A01(\d{7})\z/

    def self.extras?(raw) = EXTRAS.match?(raw)

    def initialize(raw, country)
      @raw = raw
      @country = country.presence || Settings.phone_number.default_country
    end

    def number
      (candidates + whole).each do |candidate|
        phone = Phonelib.parse(candidate, @country)
        return phone.international if phone.valid?
      end
      nil
    end

    private

    # the whole value as last resort, unless its number is only within a comment, e.g.
    # "(079 123 45 67 nicht mehr benützen)"
    def whole = @raw.gsub(COMMENT, "").match?(/\d/) ? [@raw] : []

    def candidates
      @raw.gsub(COMMENT, " ").split(SEPARATOR).flat_map do |part|
        part = part.sub(LEADING_TEXT, "").sub(TRAILING_TEXT, "")
        [part.sub(EXTENSION, ""), part].uniq.flat_map { |variant| variants(variant) }
      end.compact_blank.uniq
    end

    # the international reading of a country code with 0 is tried before the national one
    def variants(part)
      international = COUNTRY_CODE_WITH_ZERO.match(part)
      national = part.sub(TRUNK_ZERO, "0")
      [
        ("+#{international[:code]} #{international.post_match}" if country_code?(international)),
        zurich(national) || national
      ]
    end

    def country_code?(match)
      match && [SWISS_CALLING_CODE, calling_code].include?(match[:code])
    end

    def zurich(part)
      match = ZURICH_AREA_CODE.match(part.delete("^0-9"))
      "044#{match[1]}" if match && Countries.swiss?(@country)
    end

    def calling_code = ISO3166::Country.new(@country)&.country_code
  end
end
