# Hitobito Oeku

This hitobito wagon defines the organization hierarchy with groups and roles
of Oeku.


## Oeku Organization Hierarchy

<!-- roles:start -->

    * Dachverband
      * Dachverband
        * Administrator:in: [:admin, :layer_and_below_full, :impersonation, :finance]  --  (Group::Dachverband::Administrator)
      * Fachstelle/Vorstand
        * Administration: [:layer_and_below_full, :approve_applications]  --  (Group::DachverbandFachstelleVorstand::Administration)
        * Quästor:in: [:basic_permissions_only]  --  (Group::DachverbandFachstelleVorstand::Quaestor)
        * Revisor:in: [:basic_permissions_only]  --  (Group::DachverbandFachstelleVorstand::Revisor)
        * Präsident:in: [:group_read]  --  (Group::DachverbandFachstelleVorstand::Praesident)
        * Vizepräsident:in: [:group_read]  --  (Group::DachverbandFachstelleVorstand::Vizepraesident)
        * Vorstandsmitglied: [:group_read]  --  (Group::DachverbandFachstelleVorstand::Vorstandsmitglied)
      * Einzelmitglieder
        * Einzelmitglied: [:basic_permissions_only]  --  (Group::DachverbandEinzelmitglieder::Einzelmitglied)
      * Kollektivmitglieder
        * Kollektivmitglied: [:basic_permissions_only]  --  (Group::DachverbandKollektivmitglieder::Kollektivmitglied)
      * Erstspendende
        * Erstspender:in: [:basic_permissions_only]  --  (Group::DachverbandErstspendende::Erstspender)
      * Schöpfungstheologie
        * Autor:in SchZ: [:basic_permissions_only]  --  (Group::DachverbandSchoepfungstheologie::AutorSchZ)
        * Ökospiritualität: [:basic_permissions_only]  --  (Group::DachverbandSchoepfungstheologie::Oekospiritualitaet)
      * Grüner Güggel
        * Zertifiziert: [:basic_permissions_only]  --  (Group::DachverbandGruenerGuegel::Zertifiziert)
        * Aufnahmeprozess: [:basic_permissions_only]  --  (Group::DachverbandGruenerGuegel::Aufnahmeprozess)
        * Rezertifiziert: [:basic_permissions_only]  --  (Group::DachverbandGruenerGuegel::Rezertifiziert)
    * Kirchlich < Dachverband
      * Kirchlich
        * Geschäftsstelle: [:basic_permissions_only]  --  (Group::Kirchlich::Geschaeftsstelle)
        * Kirchliche:r Umweltauditor:in: [:basic_permissions_only]  --  (Group::Kirchlich::KirchlicheUmweltauditor)
        * KUB: Kirchliche:r Umweltberatende:r: [:basic_permissions_only]  --  (Group::Kirchlich::KirchlicheUmweltberatende)
        * UMB: Kirchliche:r Umweltmanagementbeauftragte:r: [:basic_permissions_only]  --  (Group::Kirchlich::KirchlicheUmweltmanagementbeauftragte)
        * UB: Kirchliche:r Umweltbeauftragte:r: [:basic_permissions_only]  --  (Group::Kirchlich::KirchlicheUmweltbeauftragte)
        * SiBe: Sicherheitsbeauftragte:r: [:basic_permissions_only]  --  (Group::Kirchlich::Sicherheitsbeauftragte)
        * ETL: Energieteamleitende:r: [:basic_permissions_only]  --  (Group::Kirchlich::Energieteamleitende)
        * Nachhaltigkeitsverantwortliche:r: [:basic_permissions_only]  --  (Group::Kirchlich::Nachhaltigkeitsverantwortliche)
        * Bischof: [:basic_permissions_only]  --  (Group::Kirchlich::Bischof)
        * Theolog:in: [:basic_permissions_only]  --  (Group::Kirchlich::Theologe)
        * Generalsekretär:in: [:basic_permissions_only]  --  (Group::Kirchlich::Generalsekretaer)
        * Medienverantwortliche:r: [:basic_permissions_only]  --  (Group::Kirchlich::Medienverantwortliche)
      * Synode
        * Synodalratspräsident:in: [:basic_permissions_only]  --  (Group::KirchlichSynode::Synodalratspraesident)
        * Synodalrat: [:basic_permissions_only]  --  (Group::KirchlichSynode::Synodalrat)
        * Synodale:r: [:basic_permissions_only]  --  (Group::KirchlichSynode::Synodale)
    * Kantonale Organisation < Kirchlich
      * Kantonale Organisation
        * Geschäftsstelle: [:basic_permissions_only]  --  (Group::KantonaleOrganisation::Geschaeftsstelle)
        * Kirchliche:r Umweltauditor:in: [:basic_permissions_only]  --  (Group::KantonaleOrganisation::KirchlicheUmweltauditor)
        * KUB: Kirchliche:r Umweltberatende:r: [:basic_permissions_only]  --  (Group::KantonaleOrganisation::KirchlicheUmweltberatende)
        * UMB: Kirchliche:r Umweltmanagementbeauftragte:r: [:basic_permissions_only]  --  (Group::KantonaleOrganisation::KirchlicheUmweltmanagementbeauftragte)
        * UB: Kirchliche:r Umweltbeauftragte:r: [:basic_permissions_only]  --  (Group::KantonaleOrganisation::KirchlicheUmweltbeauftragte)
        * SiBe: Sicherheitsbeauftragte:r: [:basic_permissions_only]  --  (Group::KantonaleOrganisation::Sicherheitsbeauftragte)
        * ETL: Energieteamleitende:r: [:basic_permissions_only]  --  (Group::KantonaleOrganisation::Energieteamleitende)
        * Nachhaltigkeitsverantwortliche:r: [:basic_permissions_only]  --  (Group::KantonaleOrganisation::Nachhaltigkeitsverantwortliche)
        * Theolog:in: [:basic_permissions_only]  --  (Group::KantonaleOrganisation::Theologe)
        * Medienverantwortliche:r: [:basic_permissions_only]  --  (Group::KantonaleOrganisation::Medienverantwortliche)
        * Mitarbeitende:r: [:basic_permissions_only]  --  (Group::KantonaleOrganisation::Mitarbeitender)
        * Administration: [:basic_permissions_only]  --  (Group::KantonaleOrganisation::Administration)
        * Generalsekretär:in: [:basic_permissions_only]  --  (Group::KantonaleOrganisation::Generalsekretaer)
      * Synode
        * Synodalratspräsident:in: [:basic_permissions_only]  --  (Group::KantonaleOrganisationSynode::Synodalratspraesident)
        * Synodalrat: [:basic_permissions_only]  --  (Group::KantonaleOrganisationSynode::Synodalrat)
        * Synodale:r: [:basic_permissions_only]  --  (Group::KantonaleOrganisationSynode::Synodale)
    * Kirchgemeinde < Kantonale Organisation
      * Kirchgemeinde
        * Sekretariat: [:basic_permissions_only]  --  (Group::Kirchgemeinde::Sekretariat)
        * Kirchliche:r Umweltauditor:in: [:basic_permissions_only]  --  (Group::Kirchgemeinde::KirchlicheUmweltauditor)
        * KUB: Kirchliche:r Umweltberatende:r: [:basic_permissions_only]  --  (Group::Kirchgemeinde::KirchlicheUmweltberatende)
        * UMB: Kirchliche:r Umweltmanagementbeauftragte:r: [:basic_permissions_only]  --  (Group::Kirchgemeinde::KirchlicheUmweltmanagementbeauftragte)
        * UB: Kirchliche:r Umweltbeauftragte:r: [:basic_permissions_only]  --  (Group::Kirchgemeinde::KirchlicheUmweltbeauftragte)
        * SiBe: Sicherheitsbeauftragte:r: [:basic_permissions_only]  --  (Group::Kirchgemeinde::Sicherheitsbeauftragte)
        * ETL: Energieteamleitende:r: [:basic_permissions_only]  --  (Group::Kirchgemeinde::Energieteamleitende)
        * Nachhaltigkeitsverantwortliche:r: [:basic_permissions_only]  --  (Group::Kirchgemeinde::Nachhaltigkeitsverantwortliche)
        * Pfarrer:in: [:basic_permissions_only]  --  (Group::Kirchgemeinde::Pfarrer)
        * Diakon:in: [:basic_permissions_only]  --  (Group::Kirchgemeinde::Diakon)
        * Pfarreileitende:r: [:basic_permissions_only]  --  (Group::Kirchgemeinde::Pfarreileitende)
        * Katechet:in: [:basic_permissions_only]  --  (Group::Kirchgemeinde::Katechet)
        * Medienverantwortliche:r: [:basic_permissions_only]  --  (Group::Kirchgemeinde::Medienverantwortliche)
        * Mitarbeitende:r: [:basic_permissions_only]  --  (Group::Kirchgemeinde::Mitarbeitender)
      * Kirchgemeinderat
        * Kirchgemeinderatspräsident:in: [:basic_permissions_only]  --  (Group::KirchgemeindeKirchgemeinderat::Kirchgemeinderatspraesident)
        * Kirchgemeinderat: [:basic_permissions_only]  --  (Group::KirchgemeindeKirchgemeinderat::Kirchgemeinderat)
    * Bistum < Kirchlich
      * Bistum
        * Geschäftsstelle: [:basic_permissions_only]  --  (Group::Bistum::Geschaeftsstelle)
        * Kirchliche:r Umweltauditor:in: [:basic_permissions_only]  --  (Group::Bistum::KirchlicheUmweltauditor)
        * KUB: Kirchliche:r Umweltberatende:r: [:basic_permissions_only]  --  (Group::Bistum::KirchlicheUmweltberatende)
        * UMB: Kirchliche:r Umweltmanagementbeauftragte:r: [:basic_permissions_only]  --  (Group::Bistum::KirchlicheUmweltmanagementbeauftragte)
        * UB: Kirchliche:r Umweltbeauftragte:r: [:basic_permissions_only]  --  (Group::Bistum::KirchlicheUmweltbeauftragte)
        * SiBe: Sicherheitsbeauftragte:r: [:basic_permissions_only]  --  (Group::Bistum::Sicherheitsbeauftragte)
        * ETL: Energieteamleitende:r: [:basic_permissions_only]  --  (Group::Bistum::Energieteamleitende)
        * Nachhaltigkeitsverantwortliche:r: [:basic_permissions_only]  --  (Group::Bistum::Nachhaltigkeitsverantwortliche)
        * Bischof: [:basic_permissions_only]  --  (Group::Bistum::Bischof)
        * Theolog:in: [:basic_permissions_only]  --  (Group::Bistum::Theologe)
        * Pfarrer:in: [:basic_permissions_only]  --  (Group::Bistum::Pfarrer)
        * Medienverantwortliche:r: [:basic_permissions_only]  --  (Group::Bistum::Medienverantwortliche)
        * Mitarbeitende:r: [:basic_permissions_only]  --  (Group::Bistum::Mitarbeitender)
        * Administration: [:basic_permissions_only]  --  (Group::Bistum::Administration)
        * Generalsekretär:in: [:basic_permissions_only]  --  (Group::Bistum::Generalsekretaer)
    * Nicht kirchlich < Nicht kirchlich, Dachverband
      * Nicht kirchlich
      * Geschäftskontakte
        * Medienverantwortliche:r: [:basic_permissions_only]  --  (Group::NichtKirchlichGeschaeftskontakte::Medienverantwortliche)
        * Leistungsvereinbarung: [:basic_permissions_only]  --  (Group::NichtKirchlichGeschaeftskontakte::Leistungsvereinbarung)
        * Journalist:in: [:basic_permissions_only]  --  (Group::NichtKirchlichGeschaeftskontakte::Journalist)
        * Geschäftskontakt: [:basic_permissions_only]  --  (Group::NichtKirchlichGeschaeftskontakte::Geschaeftskontakt)
        * Kirchliche:r Umweltauditor:in: [:basic_permissions_only]  --  (Group::NichtKirchlichGeschaeftskontakte::KirchlicheUmweltauditor)
        * KUB: Kirchliche:r Umweltberatende:r: [:basic_permissions_only]  --  (Group::NichtKirchlichGeschaeftskontakte::KirchlicheUmweltberatende)
(Output of rake app:hitobito:roles)
<!-- roles:end -->
