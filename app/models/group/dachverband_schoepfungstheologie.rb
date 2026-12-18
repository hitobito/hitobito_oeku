# frozen_string_literal: true

#  Copyright (c) 2025-2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

class Group::DachverbandSchoepfungstheologie < ::Group
  children DachverbandSchoepfungstheologie

  ### ROLES

  class AutorSchZ < ::Role
    self.basic_permissions_only = true
  end

  class Oekospiritualitaet < ::Role
    self.basic_permissions_only = true
  end

  roles AutorSchZ, Oekospiritualitaet
end
