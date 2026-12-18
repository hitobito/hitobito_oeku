# frozen_string_literal: true

#  Copyright (c) 2025-2026, oeku Kirche und Umwelt. This file is part of
#  hitobito_oeku and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_oeku.

class Group::NichtKirchlichGeschaeftskontakte < ::Group
  ### ROLES

  class Medienverantwortliche < ::Role
    self.basic_permissions_only = true
  end

  class Leistungsvereinbarung < ::Role
    self.basic_permissions_only = true
  end

  class Journalist < ::Role
    self.basic_permissions_only = true
  end

  class Geschaeftskontakt < ::Role
    self.basic_permissions_only = true
  end

  class KirchlicheUmweltauditor < ::Role
    self.basic_permissions_only = true
  end

  class KirchlicheUmweltberatende < ::Role
    self.basic_permissions_only = true
  end

  roles Medienverantwortliche,
    Leistungsvereinbarung,
    Journalist,
    Geschaeftskontakt,
    KirchlicheUmweltauditor,
    KirchlicheUmweltberatende
end
