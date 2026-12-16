---
name: datamodel-conventies
description: Datamodel en codeconventies van het woonzorgdossier (PostgreSQL 16 + pgvector). Gebruik deze skill bij elke taak die db/schema.dbml of db/schema.sql leest of wijzigt, bij het schrijven van queries, migraties, API-code, seed- of testdata, en bij code rond AI-uitvoer, toegangsrechten of logging.
---

# Datamodel en codeconventies

## Bron van waarheid

- `db/schema.dbml` is de enige bron van waarheid. `db/schema.sql` volgt eruit.
- Lees eerst de DBML vóór je een tabel of kolom gebruikt. Verzin geen kolommen.
- **Elke schemawijziging** doe je in drie stappen, in één commit:
  1. `db/schema.dbml` aanpassen (met Nederlandse `note`)
  2. `db/schema.sql` aanpassen (met `COMMENT ON`)
  3. het ERD opnieuw exporteren via dbdiagram.io naar `db/erd.png`

## Naamgeving en types

| Onderwerp | Conventie |
| --- | --- |
| Tabel- en kolomnamen | Engels, snake_case, enkelvoud (`care_note`, niet `care_notes`) |
| Beschrijvingen | Nederlands: `note` in DBML, `COMMENT ON` in SQL |
| Primaire sleutel | `id uuid DEFAULT gen_random_uuid()`. Enige uitzondering: `access_log.id bigint` |
| Vreemde sleutel | `<tabel>_id`, bv. `resident_id`. Met rol erbij als dat nodig is: `confirmed_by_user_id` |
| Bedragen | `numeric(10,2)` in euro, nooit `float` |
| Optionele relatie | Kolom mag leeg zijn: `>?` (of `-?` bij één-op-één) in DBML. Verplicht: `>` met `not null` |
| Vaste waarden | Postgres-enum (bv. `note_category`). Een nieuwe waarde is een schemawijziging |
| Tijdstippen | `timestamptz`. Een datum zonder tijd is `date` |
| Periodes | `start_date` / `end_date` of `valid_from` / `valid_to`. Leeg einde = lopend |
| Audit | `created_at` en `updated_at` (`timestamptz NOT NULL DEFAULT now()`) |

`updated_at` wordt gezet door de trigger `set_updated_at()`. Die wordt bij het laden van het schema voor alle bestaande tabellen aangemaakt. **Maak je later een tabel aan, voeg de trigger dan zelf toe.**

## Multi-tenant: `care_home_id`

- Elke tabel heeft `care_home_id uuid NOT NULL`, behalve `care_home` zelf en `prompt_version` (globaal).
- **Elke query filtert op `care_home_id`**, ook joins en de queries van de AI-assistent.
- **Verwijzingen tussen klanttabellen zijn samengesteld:** `(care_home_id, x_id)` verwijst naar `parent (care_home_id, id)`. Zo kan een rij nooit naar gegevens van een ander WZC wijzen.
  - Elke oudertabel heeft daarvoor `UNIQUE (care_home_id, id)`.
  - In DBML staan deze relaties als aparte `Ref:`-regels onderaan, niet inline.
  - Verwijzingen naar `care_home` en `prompt_version` blijven gewone foreign keys.
- Een nieuwe tabel volgt hetzelfde patroon.

## Afgeleide gegevens

Wat uit een zorgnotitie volgt, verwijst naar die notitie via `source_care_note_id`:

| Tabel | Afgeleid uit notitie | Feature |
| --- | --- | --- |
| `absence` | "Opgenomen in het ziekenhuis" | Z1 → D1 |
| `supplement` | "Pedicure gehad" | Z1 → D1 |
| `incident` | "Gevallen naast het bed" | Z3 |

Een factuurlijn verwijst naar haar bron (`rate_id`, `supplement_id` of `absence_id`). Een supplement wordt maar één keer gefactureerd (`invoice_line.supplement_id` is uniek).

## AI-uitvoer

- Elke AI-aanroep maakt een rij in `ai_run`, met provider, model, regio (EU), invoer, uitvoer en status.
- Elke tabel met AI-uitvoer verwijst naar die rij via `ai_run_id`: `care_note`, `incident`, `invoice_warning`, `staffing_alert`, `assistant_query` en `voice_recording.transcription_run_id`.
- In `ai_run.input` komt alleen wat nodig is voor de vraag (minimalisatie).
- **`prompt_version` nooit overschrijven.** Een andere prompt is een nieuwe rij met `version + 1`. Zet daarna `is_active` om, met hooguit één actieve versie per `feature` en `name`.

## Privacy en logging

- **`access_log` is alleen toevoegen.** Nooit `UPDATE` of `DELETE`. Log elke toegang tot bewonersgegevens met `resident_id`, en zet `ai_run_id` erbij als de toegang via de AI liep.
- **Audio verwijderen:** na omzetting en bevestiging het bestand wissen, `audio_path = NULL` en `audio_deleted_at = now()`. De rij en het transcript blijven bestaan.
- **Rechten** volgen uit `app_user.role` (`app_role`) en `app_user_unit`:
  - `care` en `head_nurse`: alleen bewoners en notities van hun eigen afdeling(en)
  - `administration`: facturatie en HR
  - `director`: alles
  - `dpo`: toegangslogs en instellingen

## AI-assistent (D3, `assistant_query`)

- De assistent voert **alleen `SELECT`** uit, met een alleen-lezen databaserol of transactie (`SET TRANSACTION READ ONLY`). Weiger alle andere statements (`status = refused`).
- De query draait **binnen de rechten van de vragende gebruiker**: filter op `care_home_id`, en voor zorgrollen op hun units via `app_user_unit`.
- Bewaar `generated_sql`, `result` en `sources` (US12). Zoeken in notities via `note_embedding` filtert ook op `unit_id`.

## Seed- en testdata

- **Nooit echte persoonsgegevens**: geen echte namen, rijksregisternummers, adressen of ziekenfondsnummers.
- Gebruik duidelijk verzonnen namen en vaste UUID's of een seed, zodat tests herhaalbaar zijn.

## Checklist vóór je klaar bent

- [ ] Filtert elke nieuwe query op `care_home_id`, en zijn nieuwe verwijzingen samengesteld?
- [ ] Verwijst nieuwe AI-uitvoer naar `ai_run`?
- [ ] Zijn DBML, SQL en ERD samen bijgewerkt?
- [ ] Is alle testdata synthetisch?
