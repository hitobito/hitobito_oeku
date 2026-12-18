# frozen_string_literal: true

#  Copyright (c) 2025-2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

require "spec_helper"

describe Group do
  include_examples "group types"

  def permissions_of(group_type)
    group_type.role_types.to_h { |role| [role.name.demodulize.to_sym, role.permissions] }
  end

  def privileged_roles_of(group_type)
    group_type.role_types.reject(&:basic_permissions_only).map { _1.name.demodulize.to_sym }
  end

  def expect_basic_permissions_only(group_type)
    expect(privileged_roles_of(group_type)).to be_empty
    expect(group_type.role_types.flat_map(&:permissions)).to be_empty
  end

  describe Group::Dachverband do
    it "has the expected child group types" do
      expect(described_class.possible_children).to eq [
        Group::DachverbandFachstelleVorstand,
        Group::DachverbandEinzelmitglieder,
        Group::DachverbandKollektivmitglieder,
        Group::DachverbandErstspendende,
        Group::DachverbandSchoepfungstheologie,
        Group::DachverbandGruenerGuegel,
        Group::Kirchlich,
        Group::NichtKirchlich
      ]
    end

    it "grants finance to the Administrator:in" do
      expect(permissions_of(described_class)).to eq(
        Administrator: [:admin, :layer_and_below_full, :impersonation, :finance]
      )
    end
  end

  describe Group::DachverbandFachstelleVorstand do
    it "has an administration role, read-only board roles and basic finance roles" do
      expect(permissions_of(described_class)).to eq(
        Administration: [:layer_and_below_full, :approve_applications],
        Quaestor: [],
        Revisor: [],
        Praesident: [:group_read],
        Vizepraesident: [:group_read],
        Vorstandsmitglied: [:group_read]
      )
      expect(privileged_roles_of(described_class))
        .to eq [:Administration, :Praesident, :Vizepraesident, :Vorstandsmitglied]
    end
  end

  describe Group::DachverbandGruenerGuegel do
    it "has the certification roles" do
      expect(permissions_of(described_class).keys)
        .to eq [:Zertifiziert, :Aufnahmeprozess, :Rezertifiziert]
    end
  end

  describe Group::DachverbandSchoepfungstheologie do
    it "has the theology roles" do
      expect(permissions_of(described_class).keys).to eq [:AutorSchZ, :Oekospiritualitaet]
    end
  end

  describe Group::Kirchlich do
    it "has cantonal organisations, dioceses and a synod as children" do
      expect(described_class.possible_children).to eq [
        Group::KirchlichSynode, Group::KantonaleOrganisation, Group::Bistum
      ]
    end
  end

  describe Group::Kirchgemeinde do
    it "has only the Kirchgemeinderat as child group" do
      expect(described_class.possible_children).to eq [Group::KirchgemeindeKirchgemeinderat]
    end

    it "has Katechet:in and Sekretariat roles" do
      expect(permissions_of(described_class).keys).to include(:Katechet, :Sekretariat)
    end
  end

  describe Group::NichtKirchlich do
    it "contains Geschäftskontakte and may be nested" do
      expect(described_class.possible_children).to eq [
        Group::NichtKirchlichGeschaeftskontakte, Group::NichtKirchlich
      ]
      expect(described_class.role_types).to be_empty
    end
  end

  describe Group::NichtKirchlichGeschaeftskontakte do
    it "has the business contact roles" do
      expect(permissions_of(described_class).keys).to eq [
        :Medienverantwortliche, :Leistungsvereinbarung, :Journalist,
        :Geschaeftskontakt, :KirchlicheUmweltauditor, :KirchlicheUmweltberatende
      ]
    end
  end

  [
    Group::DachverbandEinzelmitglieder,
    Group::DachverbandKollektivmitglieder,
    Group::DachverbandErstspendende,
    Group::DachverbandSchoepfungstheologie,
    Group::DachverbandGruenerGuegel,
    Group::Kirchlich,
    Group::KirchlichSynode,
    Group::KantonaleOrganisation,
    Group::KantonaleOrganisationSynode,
    Group::Kirchgemeinde,
    Group::KirchgemeindeKirchgemeinderat,
    Group::Bistum,
    Group::NichtKirchlichGeschaeftskontakte
  ].each do |group_type|
    describe group_type do
      it "has only roles with basic permissions" do
        expect_basic_permissions_only(group_type)
      end
    end
  end
end
