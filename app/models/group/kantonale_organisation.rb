# frozen_string_literal: true

#  Copyright (c) 2025-2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

class Group::KantonaleOrganisation < ::Group
  self.layer = true

  children KantonaleOrganisationSynode,
    Kirchgemeinde

  self.default_children = [KantonaleOrganisationSynode]

  ### ROLES

  class Geschaeftsstelle < ::Role
    self.basic_permissions_only = true
  end

  class KirchlicheUmweltauditor < ::Role
    self.basic_permissions_only = true
  end

  class KirchlicheUmweltberatende < ::Role
    self.basic_permissions_only = true
  end

  class KirchlicheUmweltmanagementbeauftragte < ::Role
    self.basic_permissions_only = true
  end

  class KirchlicheUmweltbeauftragte < ::Role
    self.basic_permissions_only = true
  end

  class Sicherheitsbeauftragte < ::Role
    self.basic_permissions_only = true
  end

  class Energieteamleitende < ::Role
    self.basic_permissions_only = true
  end

  class Nachhaltigkeitsverantwortliche < ::Role
    self.basic_permissions_only = true
  end

  class Theologe < ::Role
    self.basic_permissions_only = true
  end

  class Medienverantwortliche < ::Role
    self.basic_permissions_only = true
  end

  class Mitarbeitender < ::Role
    self.basic_permissions_only = true
  end

  class Administration < ::Role
    self.basic_permissions_only = true
  end

  class Generalsekretaer < ::Role
    self.basic_permissions_only = true
  end

  roles Geschaeftsstelle,
    KirchlicheUmweltauditor,
    KirchlicheUmweltberatende,
    KirchlicheUmweltmanagementbeauftragte,
    KirchlicheUmweltbeauftragte,
    Sicherheitsbeauftragte,
    Energieteamleitende,
    Nachhaltigkeitsverantwortliche,
    Theologe,
    Medienverantwortliche,
    Mitarbeitender,
    Administration,
    Generalsekretaer
end
