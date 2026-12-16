---
name: feature-uit-prd
description: Werkwijze om een feature of user story (US1-US12, Z1-Z4, D1-D3) uit docs/prd-v1.md te bouwen, van user story tot geteste code en een notitie in docs/ai-usage.md. Gebruik deze skill wanneer iemand vraagt om een feature, user story of onderdeel van de MVP te implementeren of uit te breiden.
---

# Feature bouwen uit de PRD

Doorloop deze zes stappen in volgorde en sla er geen over. Gebruik daarbij de skills `wzc-domeinkennis` en `datamodel-conventies`.

## 1. Zoek de user story

- Zoek de user story (US1-US12) en de feature (Z1-Z4, D1-D3) op in `docs/prd-v1.md`.
- Vat in 2-3 zinnen samen wat de gebruiker wil, met de prioriteit (M/S/C) en de rij uit de tabel "AI-features" (wat de AI doet, wat de mens doet).
- Valt het verzoek onder de non-goals, of staat het niet in de PRD? **Stop en meld dat.** Bouw het niet "even mee".

## 2. Check het schema

- Ga na welke tabellen, kolommen en enums uit `db/schema.dbml` je nodig hebt.
- Volstaat het schema? Zeg dat en ga verder.
- Volstaat het niet? **Stel eerst een schemawijziging voor en wacht op akkoord.** Geef in het voorstel:
  - wat er ontbreekt en waarom
  - de DBML-wijziging (diff)
  - de gevolgen voor bestaande tabellen en data

  Pas na akkoord: DBML, SQL en ERD bijwerken volgens `datamodel-conventies`.

## 3. Implementeer

- Houd de wijziging klein en beperkt tot de user story.
- Check altijd:
  - filter op `care_home_id` en op de rechten van de gebruiker
  - AI-uitvoer gelogd in `ai_run`, met een `prompt_version`
  - nakijken volgens risico bij zorgnotities; uitzonderingen markeren bij administratie
  - UI-teksten in het Nederlands
- Nieuwe of gewijzigde prompts: maak een nieuwe `prompt_version`, overschrijf nooit een bestaande.

## 4. Maak synthetische testdata en test

- Maak synthetische testdata die de user story dekt, inclusief randgevallen. Voorbeelden:
  - een notitie met lage zekerheid
  - een val zonder letsel
  - een afwezigheid die over een maandgrens loopt
  - een zorgkundige die een andere afdeling probeert te zien
- Schrijf tests voor het gewone pad, een randgeval en een rechtencontrole.
- Voor AI-features: meet tegen de success metric uit de PRD (bv. ≥ 90% juiste categorie op de testset) en noteer het resultaat.
- Draai de tests en meld eerlijk wat faalt.

## 5. Werk de PRD of het schema bij

- Veranderde de scope, een user story of een keuze tijdens het bouwen? Pas `docs/prd-v1.md` aan.
- Veranderde het schema? Werk DBML, SQL en ERD samen bij.
- Is een open vraag uit de PRD beantwoord? Vink ze af.

## 6. Noteer het AI-gebruik

Voeg een rij toe aan `docs/ai-usage.md`, nodig voor het deel "AI usage & transparantie" van het Final Report:

| Datum | Feature | Wat de AI voorstelde | Wat we overnamen of verwierpen, en waarom |
| --- | --- | --- | --- |
| 2026-12-16 | US3 / Z2 | ... | ... |

Wees concreet en eerlijk. Wat verworpen werd, is net zo waardevol als wat overgenomen werd.

## Afronden

Sluit af met een korte samenvatting voor de gebruiker:
- welke user story gebouwd is
- welke bestanden veranderden
- het testresultaat
- wat nog open staat
