# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

class RenameOekuspiritualitaetRole < ActiveRecord::Migration[8.0]
  OLD_TYPE = "Group::DachverbandSchoepfungstheologie::Oekuspiritualitaet"
  NEW_TYPE = "Group::DachverbandSchoepfungstheologie::Oekospiritualitaet"

  EXACT_COLUMNS = {
    roles: :type,
    related_role_types: :role_type,
    role_type_orders: :name,
    event_question_visibilities: :role_type,
    person_add_requests: :role_type,
    groups: :self_registration_role_type
  }.freeze

  SERIALIZED_COLUMNS = {
    people_filters: [:filter_chain],
    versions: [:object, :object_changes],
    invoice_items: [:dynamic_cost_parameters],
    period_invoice_template_items: [:dynamic_cost_parameters]
  }.freeze

  def up
    rename_role_type(OLD_TYPE, NEW_TYPE)
  end

  def down
    rename_role_type(NEW_TYPE, OLD_TYPE)
  end

  private

  def rename_role_type(from, to)
    EXACT_COLUMNS.each do |table, column|
      execute <<~SQL
        UPDATE #{table} SET #{column} = #{quote(to)} WHERE #{column} = #{quote(from)}
      SQL
    end

    SERIALIZED_COLUMNS.each do |table, columns|
      columns.each do |column|
        execute <<~SQL
          UPDATE #{table} SET #{column} = REPLACE(#{column}, #{quote(from)}, #{quote(to)})
          WHERE #{column} LIKE #{quote("%#{from}%")}
        SQL
      end
    end
  end

  def quote(value) = connection.quote(value)
end
