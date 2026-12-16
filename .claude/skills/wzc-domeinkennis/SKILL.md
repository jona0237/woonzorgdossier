---
name: wzc-domeinkennis
description: Domeinkennis over Vlaamse woonzorgcentra (WZC) voor het woonzorgdossier. Gebruik deze skill bij elke taak die zorgbegrippen, bewoners, personeel, zorgnotities, facturatie, HR of regelgeving raakt, bij het schrijven van UI-teksten, prompts of synthetische testdata, en wanneer je moet beslissen wat de AI wel of niet mag doen.
---

# Domeinkennis woonzorgcentra (Vlaanderen)

Doelgroep: zelfstandige WZC in Vlaanderen met 70-150 bewoners. Een afdeling telt ±36 bewoners en ±25 medewerkers. Product: "één dossier, twee kanten". Zie `docs/prd-v1.md` voor scope en user stories.

## Begrippen

| Begrip | Uitleg | In het schema |
| --- | --- | --- |
| Bewoner | Persoon die in het WZC verblijft | `resident` |
| Afdeling | Deel van het WZC met eigen team. Basis voor toegangsrechten en personeelsnorm | `unit` |
| Kamer | Eén- of tweepersoonskamer of kamer voor kortverblijf, op een afdeling | `room` |
| Verblijf | Periode dat een bewoner in een kamer verblijft. Een kamerwissel is een nieuw verblijf | `stay` |
| Kortverblijf | Tijdelijk verblijf, bv. na een ziekenhuisopname of om mantelzorgers te ontlasten | `stay_type = short_stay` |
| Dagboek | Doorlopende zorgnotities per bewoner, door het zorgpersoneel | `care_note` |
| Overdracht | Mondelinge of schriftelijke doorgave aan het einde van een dienst | Nog niet in schema (hypothese) |
| Verpleegkundige | Bachelor of gegradueerde. Voert verpleegkundige handelingen uit en is eindverantwoordelijk voor de zorg | `staff_role = nurse` |
| Zorgkundige | Geregistreerd. Doet basiszorg en een beperkte lijst handelingen onder toezicht van een verpleegkundige | `care_assistant` |
| Hoofdverpleegkundige | Leidt een afdeling, maakt de planning en kijkt dossiers na | `head_nurse` |
| ADL | Activiteiten van het dagelijks leven: wassen, kleden, eten, toiletgebruik, verplaatsen | `note_category = adl` |
| KATZ-schaal | Meet de afhankelijkheid bij ADL en leidt tot een zorgprofiel (O, A, B, C, Cd, D). Bepaalt mee de financiering en de personeelsnorm | Niet in MVP |
| BelRAI | Uitgebreid beoordelingsinstrument (interRAI) dat in Vlaanderen gefaseerd ingevoerd wordt en de KATZ op termijn vervangt | Afname = non-goal |
| VIP²-indicatoren | Vlaams Indicatorenproject: kwaliteitsindicatoren die WZC rapporteren, bv. vallen, decubitus, ongewenst gewichtsverlies, fixatie | Bron voor D3-vragen |
| Dagprijs | Vaste prijs per verblijfsdag, afhankelijk van kamertype en verblijfstype. Prijswijzigingen zijn gereglementeerd | `rate` |
| Supplementen | Extra kosten bovenop de dagprijs (kapper, pedicure, wasgoed, ...), per levering | `supplement`, `supplement_type` |
| Afwezigheid | Ziekenhuisopname of vakantie. Wordt verrekend op de factuur | `absence` |
| Zorgkas / VSB | De Vlaamse sociale bescherming betaalt via de zorgkassen een tegemoetkoming voor de zorg in het WZC | Export gesimuleerd |
| MyCareNet | Platform voor elektronische uitwisseling met ziekenfondsen en zorgkassen | Non-goal (geen echte koppeling) |
| Personeelsnorm | Minimale bezetting per afdeling, functie en dagdeel | `staffing_norm`, `staffing_alert` |
| Interim | Tijdelijke kracht via een uitzendkantoor, vaak bij tekorten. Kent de bewoners niet | Hypothese: bewonerssamenvatting |
| Sociaal secretariaat | Externe dienst die lonen berekent op basis van prestaties en verlof | Export gesimuleerd |

## Categorieën van zorgnotities (`note_category`)

| Waarde | Label in de UI | Voorbeeld |
| --- | --- | --- |
| `behavior_observation` | Gedragsobservatie | "Mevrouw was onrustig na het middageten en zocht haar man." |
| `wound_care` | Wondzorg | "Wonde linkerhiel verzorgd, verband vervangen." |
| `adl` | ADL | "Zelfstandig gewassen aan de lavabo, hulp bij aankleden." |
| `incident` | Incident | "Gevallen naast het bed om 6u40, geen zichtbaar letsel." |
| `other` | Andere | Alles wat niet in de vorige categorieën past |

In dagboeken gaat het vooral om gedragsobservaties en wondzorg (een zelfstandig WZC, interview 15/12/2026).

## Regels

1. **Alleen synthetische data.** Gebruik nooit echte bewoners- of personeelsgegevens, ook niet "even om te testen". Verzin namen, geboortedata en ziekenfondsnummers die niet herleidbaar zijn.
2. **De AI neemt geen medische beslissingen.** Ze documenteert, structureert en signaleert. Bouw geen wondbeoordeling (ook niet op foto's), geen valrisicovoorspelling en geen diagnose of behandeladvies: dat kan onder de MDR (medische hulpmiddelen) vallen. Weiger zo'n voorstel en verwijs naar de PRD.
3. **Zorgnotities nakijken volgens risico (Z2).**
   - Gewone notitie: bevestigen met één tik (`status = confirmed`).
   - Verplicht nakijken (`review_required = true` met `review_reason`) bij categorie `incident` of `wound_care`, of bij lage `ai_confidence`. Leg de drempel vast als configuratie, niet hardcoded.
   - Een notitie wordt nooit zonder bevestiging door een mens definitief.
4. **Administratie zo automatisch mogelijk (D1, D2).** De AI of de regels verwerken facturen en roosters zelfstandig. De mens behandelt alleen wat gemarkeerd is (`invoice_warning`, `staffing_alert`). Laat de gebruiker niet elke factuur nakijken.
5. **De interface is in het Nederlands.** Gebruik Vlaamse zorgtermen ("zorgkundige", "afdeling", "dagboek"), geen vertalingen uit het Engels. Code en databasenamen blijven Engels.
6. **Non-goals voor de MVP.** Bouw deze niet en stel ze niet voor:
   - echte koppeling met MyCareNet, eHealth of de zorgkas (alleen gesimuleerde export)
   - medicatie en apotheek
   - loonberekening
   - afname van BelRAI
   - familiecommunicatie

## Bij twijfel

Ken je een begrip of regel niet zeker? Zeg dat en markeer het in de code of het document als `TODO(domein)`. Verzin geen regelgeving.
