# PRD v1 – AI-first woonzorgdossier (groep 8)

Dec 15, 2026 · @Klaas · versie 1 (M2), scope kan nog bijsturen na feedback

## Probleem

In woonzorgcentra gaat te veel tijd naar administratie, zowel bij het zorgpersoneel als bij de directie. De bestaande dossiers zijn gebouwd rond formulieren en zetten AI niet in.

**Zorgpersoneel.** Tijdens de ochtendpiek noteert het personeel niet meteen. Notities worden achteraf uit het hoofd aangevuld, waardoor informatie verloren gaat of laat in het dossier komt (een zelfstandig WZC, interview 15/12/2026). In de dagboeken gaat het vooral om gedragsobservaties en wondzorg.

**Directie.** De directiefuncties van het huidige dossier zijn volgens de bestuurder van een zelfstandig WZC (interview 15/12/2026) "onoverzichtelijk" en "onhandig". Je kan er niet de juiste analyses mee maken zonder zelf in de databases te zoeken. Ook de overheidscomponent is lastig in te stellen. Facturatie en HR noemt hij een grote administratieve last.

**Markt.** De drie grote dossierleveranciers in Vlaanderen ([Care Solutions](https://www.caresolutions.be/software-2/woonzorgmanagement/) van Malta Belgium, [CareConnect into.care](https://www.corilus.be/en/care-connect/into.care) van Corilus, en Feline+ van Cevine) bieden alles-in-één-pakketten: zorgdossier, app, facturatie en koppelingen met HR en boekhouding. Geen van hen toont publiek spraak- of AI-functies.

| Bewijs | Bron |
| --- | --- |
| Informatie gaat verloren tijdens de ochtendpiek | Een zelfstandig WZC (interview 15/12/2026) |
| "Dictafoon belangrijk", met AI die het automatisch in het systeem zet | Een zelfstandig WZC (interview 15/12/2026) \[27:20\] |
| Directiekant onoverzichtelijk, geen juiste analyses mogelijk | Een zelfstandig WZC (interview 15/12/2026) |
| Facturatie en HR zijn een grote administratieve last voor de directie | Een zelfstandig WZC (interview 15/12/2026) |
| Zorgkant van het huidige dossier werkt goed, geen klachten van verpleging | Een zelfstandig WZC (interview 15/12/2026) |
| Afdeling van ±36 bewoners met ±25 medewerkers | Een zelfstandig WZC (interview 15/12/2026) |

Dit probleem steunt voorlopig op één diepte-interview. Hoeveel tijd de administratie precies kost, toetsen we bij de volgende leads.

## Doelgroep, ICP en persona's

**ICP:** zelfstandige woonzorgcentra in Vlaanderen (start rond Leuven) met 70 tot 150 bewoners, die al digitaal werken en personeelstekort en administratieve druk ervaren. Bij een zelfstandig huis of vzw beslist de directeur of eigenaar zelf. Bij een groep loopt de aankoop vaak centraal, dus die zijn secundair.

| Persona | Rol in de aankoop | Gebruikt | Doel |
| --- | --- | --- | --- |
| Directeur / eigenaar | Beslisser, budgethouder | Directiekant (D1-D3) | Overzicht, juiste analyses, minder administratie |
| Administratief medewerker | Gebruiker | Facturatie (D1), HR (D2) | Foutloos en snel factureren en plannen |
| Hoofdverpleegkundige / zorgcoördinator | Beïnvloeder, aanspreekpunt | Zorgkant + AI-assistent | Volledige dossiers, minder papierwerk voor het team |
| Verpleegkundige / zorgkundige | Eindgebruiker | Zorgkant (Z1-Z4) | Tijd bij de bewoner in plaats van achter het scherm |
| ICT-verantwoordelijke / DPO | Poortwachter | – | GDPR, veiligheid, integratie |

**Prijsmodel (uit M1):** vaste prijs per bed per maand, zodat het hele team het kan gebruiken zonder kosten per gebruiker.

## Scope en non-goals

**Visie:** een nieuw woonzorgdossier dat vanaf de grond met AI gebouwd is. Spraak staat centraal voor het zorgpersoneel; de directie krijgt facturatie, HR en een AI-assistent over alle data.

**Eén dossier, twee kanten.** Wat het personeel inspreekt, voedt automatisch de directiekant. Zo hoeft niemand iets dubbel in te geven:

- Een afwezigheid of extra zorg in een notitie wordt een afwezigheid of supplement op de factuur (Z1 → D1).
- Een val in een notitie wordt een incident dat de directie in haar analyses ziet (Z3 → D3).
- Wie welke notities maakt en wanneer, toont of de bezetting op een afdeling klopt met het rooster (Z1 → D2).

### Zorgkant: app voor het zorgpersoneel

- **Z1. Spraaknotitie.** Notitie inspreken bij een bewoner; de AI maakt er een gestructureerde dagboeknotitie van met categorie (gedragsobservatie, wondzorg, ADL, incident) en ingevulde velden. *(werkende AI)*
- **Z2. Slim nakijken.** Gewone notities bevestig je met één tik; bij incidenten, wondzorg of twijfel van de AI moet je nakijken.
- **Z3. Incident herkennen.** Een val in een notitie wordt automatisch een incidentregistratie.
- **Z4. Basisdossier.** Bewoners, kamers, afdelingen en de notities per bewoner.

### Directiekant: webapp voor directie en administratie

- **D1. Bewonersfacturatie.** Maandfactuur op basis van dagprijs, supplementen en afwezigheden. De AI controleert op fouten en ontbrekende gegevens. Export naar de zorgkas gesimuleerd.
- **D2. HR.** Personeel, roosters, verlof en controle van de personeelsnorm per afdeling. De AI signaleert tekorten. Export naar het sociaal secretariaat gesimuleerd.
- **D3. AI-assistent.** Vragen in gewone taal over bewoners, notities, facturen en personeel. Alleen lezen. *(werkende AI)*

### Non-goals voor de MVP

- Echte koppelingen met MyCareNet, eHealth en de zorgkas
- Medicatie en apotheek, loonberekening, afname van BelRAI
- Wondfoto's beoordelen of valrisico voorspellen (MDR-risico), familiecommunicatie
- Gegevens overzetten uit andere dossiers, andere talen dan Nederlands

### Hypotheses om bij andere leads te toetsen

- Automatische overdracht op het einde van de dienst
- Bewonerssamenvatting voor interim- en nieuwe medewerkers
- Taken uit spraak (bv. "wonde kamer 8 morgen opnieuw verbinden")
- KATZ of BelRAI vooraf laten invullen

## User stories

Prioriteit: **M** = must voor de MVP, **S** = should, **C** = could.

| ID | Als ... | wil ik ... | zodat ... | Feature | Prio |
| --- | --- | --- | --- | --- | --- |
| US1 | zorgkundige | bij een bewoner een notitie inspreken terwijl ik nog op de kamer ben | ik niets vergeet tijdens de ochtendpiek | Z1 | M |
| US2 | zorgkundige | dat mijn ingesproken notitie automatisch in de juiste categorie en velden staat | ik niet achteraf moet typen | Z1 | M |
| US3 | zorgkundige | een gewone notitie met één tik bevestigen | nakijken weinig tijd kost | Z2 | M |
| US4 | verpleegkundige | dat notities over incidenten en wondzorg altijd door mij nagekeken worden | er geen fouten in het dossier komen | Z2 | M |
| US5 | verpleegkundige | dat een val in een notitie automatisch een incidentregistratie wordt | ik niets dubbel moet invullen | Z3 | S |
| US6 | zorgkundige | per bewoner alle recente notities zien | ik weet wat er speelt bij de start van mijn dienst | Z4 | M |
| US7 | administratief medewerker | maandfacturen automatisch laten opmaken uit dagprijs, supplementen en afwezigheden | facturatie minder tijd en fouten kost | D1 | M |
| US8 | administratief medewerker | vóór het versturen een lijst met mogelijke fouten en ontbrekende gegevens zien | ik geen foute facturen verstuur | D1 | S |
| US9 | directeur | roosters en verlof per afdeling beheren | ik op één plek zie wie wanneer werkt | D2 | M |
| US10 | directeur | een waarschuwing krijgen als een afdeling onder de personeelsnorm zakt | ik tijdig interim of vervanging kan regelen | D2 | S |
| US11 | directeur | in gewone taal vragen stellen zoals "welke bewoners vielen deze maand meer dan één keer?" | ik geen SQL of exports nodig heb | D3 | M |
| US12 | directeur | bij elk AI-antwoord zien op welke gegevens het gebaseerd is | ik het antwoord kan vertrouwen en controleren | D3 | M |

## AI-features

Twee AI-functies werken echt in de MVP: spraak naar gestructureerde notitie (Z1) en de AI-assistent (D3). De AI-controles in facturatie en HR zijn eenvoudiger en mogen regelgebaseerd starten.

| Feature | Wat de AI doet | Wat de mens doet | Invoer → uitvoer |
| --- | --- | --- | --- |
| Z1 Spraaknotitie | Spraak omzetten naar tekst (Nederlands, Vlaamse uitspraak, zorgjargon) en structureren: categorie, bewoner, velden | Spreekt in | Audio → transcript → gestructureerde notitie (JSON volgens het datamodel) |
| Z2 Slim nakijken | Geeft per notitie een zekerheidsscore en markeert incident en wondzorg | Bevestigt met één tik, of past aan bij verplicht nakijken | Notitie + score → status "bevestigd" |
| Z3 Incident herkennen | Herkent een val of ander incident in de notitie en vult een incidentregistratie voor | Kijkt de registratie na | Notitie → incident-concept |
| D1 Facturatiecontrole | Zoekt afwijkingen: ontbrekende afwezigheden, supplementen zonder notitie, ongewone bedragen | Behandelt alleen de gemarkeerde uitzonderingen; de rest gaat automatisch | Facturen → lijst met waarschuwingen |
| D2 Personeelsnorm | Vergelijkt rooster met norm per afdeling en signaleert tekorten | Plant bij | Rooster → waarschuwingen |
| D3 AI-assistent | Zet een vraag in gewone taal om naar een query op de eigen database, alleen lezen, en geeft antwoord met tabel of grafiek en de gebruikte gegevens | Stelt de vraag, controleert de bron | Vraag → query → antwoord + bron |

**Ontwerpkeuze over nakijken.** De bestuurder van een zelfstandig WZC (interview 15/12/2026) wil af van "de mens die de AI moet controleren" in het administratieve werk van de directie, zoals facturen. Daarom verwerkt de AI facturatie en administratie zoveel mogelijk zelfstandig: de directie of administratie behandelt alleen de uitzonderingen die de AI markeert. Voor zorgnotities kiezen we zelf voor nakijken volgens risico: één tik bij gewone notities, verplicht nakijken bij incidenten, wondzorg of lage zekerheid. Volledig automatisch opslaan is daar te riskant voor medische informatie.

**Transparantie.** Alle AI-uitvoer wordt gelogd met model, prompt-versie, invoer, uitvoer en wie bevestigde. Zo is elke notitie en elk antwoord terug te volgen.

## Success metrics

De doelen zijn eerste inschattingen. We meten ze in een test met synthetische data en, waar mogelijk, met een pilootgebruiker.

| Metric | Doel MVP | Hoe gemeten |
| --- | --- | --- |
| Tijd om een notitie vast te leggen | < 1 minuut (basislijn: typen achteraf, nog te meten) | Tijd tussen start opname en bevestiging |
| Notities zonder aanpassing bevestigd | ≥ 80% | Aandeel notities met één tik bevestigd |
| Juiste categorie door de AI | ≥ 90% | Testset van 100 synthetische notities |
| Herkende incidenten | ≥ 95% van de vallen in de testset | Testset met gekende incidenten |
| Correcte antwoorden AI-assistent | ≥ 85% op 30 testvragen van directeurs | Vergelijking met handmatige query |
| Tijd voor maandfacturatie | -50% tegenover de huidige werkwijze (basislijn nog te bevragen) | Navragen bij pilootgebruiker |
| Tevredenheid gebruikers | ≥ 4/5 | Korte bevraging na demo of piloot |

## Privacy, GDPR en zorgspecifieke vereisten

We verwerken gezondheidsgegevens, een bijzondere categorie onder artikel 9 van de GDPR. Dat bepaalt de architectuur van bij het begin.

- **Rollen.** Het woonzorgcentrum is verwerkingsverantwoordelijke, wij zijn verwerker. Er is een verwerkersovereenkomst nodig, en subverwerkers (bv. de AI-provider) worden vermeld.
- **DPIA.** Een gegevensbeschermingseffectbeoordeling is verplicht, omdat we op grote schaal gezondheidsdata van kwetsbare personen verwerken.
- **Hosting.** Alle data en AI-verwerking blijven in de EU. De AI-provider mag de gegevens niet gebruiken om modellen te trainen.
- **Audio.** Opnames worden na omzetting en bevestiging verwijderd. We bewaren alleen het transcript en de notitie.
- **Toegang.** Rollen per gebruiker: zorgpersoneel ziet bewoners van de eigen afdeling, administratie ziet facturatie en HR, de directie ziet alles. De AI-assistent respecteert dezelfde rechten en kan alleen lezen.
- **Logging.** Elke toegang en elke AI-actie wordt gelogd (wie, wat, wanneer).
- **Minimalisatie.** In de AI-prompts zitten alleen de gegevens die nodig zijn voor die vraag.
- **AI Act.** De AI ondersteunt documentatie en neemt geen medische beslissingen. Wondbeoordeling of risicovoorspelling bouwen we bewust niet, omdat die onder de MDR (medische hulpmiddelen) kunnen vallen.
- **Projectregel.** We gebruiken nooit echte bewoners- of personeelsgegevens, enkel synthetische data. Interviews nemen we alleen op met toestemming.

## Risico's, aannames en open vragen

| Risico | Gevolg | Aanpak |
| --- | --- | --- |
| Overstappen naar een nieuw dossier is duur (migratie, opleiding) | WZC's twijfelen | Pilootaanbod, eenvoudige app, migratie na de MVP |
| Grote spelers voegen zelf AI toe (Corilus kondigt het aan) | Minder onderscheid | Focus op spraak en een bruikbare directiekant, snel itereren |
| Echte facturatie vraagt erkende koppelingen (MyCareNet, zorgkas) | Geen echte facturatie in de MVP | Export simuleren, erkenning na de MVP |
| Spraakherkenning faalt bij dialect of zorgjargon | Veel aanpassingen nodig | Testen met Vlaamse opnames, woordenlijst zorgjargon |
| Het probleem steunt op één interview | Verkeerde prioriteiten | Toetsen bij 2 à 3 extra directeurs vóór M3 |

**Open vragen**

- [ ] Hoeveel tijd kosten rapportering, facturatie en HR per week? (volgende interviews)
- [ ] Kan je bij de huidige leveranciers modules los opzeggen, en wat kosten ze?
- [ ] Welke AI-functies wil het zorgpersoneel naast spraak? (hypotheses in de scope)
- [ ] Wie keurt een nieuw dossier goed, en hoe lang duurt dat?
- [ ] Waar bewaren we de zekerheidsdrempel voor Z2 (vanaf welke `ai_confidence` een notitie verplicht nagekeken wordt)? Voorlopig als app-config, niet in de database.
