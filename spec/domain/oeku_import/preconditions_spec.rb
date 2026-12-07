# frozen_string_literal: true

#  Copyright (c) 2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

require "spec_helper"

describe OekuImport::Preconditions do
  before { Person.new(first_name: "Root", email: Settings.root_email).save!(validate: false) }

  def check! = described_class.check!

  it "passes with everything in place" do
    expect { check! }.not_to raise_error
  end

  it "fails on a missing phone category" do
    contact_account_categories(:phone_number_person_landline).destroy!
    expect { check! }
      .to raise_error(OekuImport::Error, "Telefonkategorien nicht gefunden: landline")
  end

  it "fails on a missing email category" do
    contact_account_categories(:additional_email_person_other).destroy!
    expect { check! }.to raise_error(OekuImport::Error, "E-Mail-Kategorien nicht gefunden: other")
  end

  it "fails on a missing website category" do
    contact_account_categories(:social_account_person_website).destroy!
    expect { check! }
      .to raise_error(OekuImport::Error, "Social-Media-Kategorien nicht gefunden: website")
  end

  it "fails on a root group not allowing the import group" do
    expect { described_class.check!(groups(:einzelmitglieder)) }
      .to raise_error(OekuImport::Error, /Unter Einzelmitglieder kann keine Gruppe/)
  end

  it "fails on a missing root user" do
    allow(Person).to receive(:root).and_return(nil)
    expect { check! }
      .to raise_error(OekuImport::Error, "Root-User #{Settings.root_email} nicht gefunden")
  end
end
