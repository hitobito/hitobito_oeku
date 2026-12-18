# frozen_string_literal: true

#  Copyright (c) 2025-2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

class Group::DachverbandGruenerGuegel < ::Group
  ### ROLES

  class Zertifiziert < ::Role
    self.basic_permissions_only = true
  end

  class Aufnahmeprozess < ::Role
    self.basic_permissions_only = true
  end

  class Rezertifiziert < ::Role
    self.basic_permissions_only = true
  end

  roles Zertifiziert, Aufnahmeprozess, Rezertifiziert
end
