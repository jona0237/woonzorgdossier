# AI-first woonzorgdossier (groep 8)

Eén dossier, twee kanten: spraaknotities van het zorgpersoneel voeden automatisch facturatie, HR en de AI-assistent van de directie.

| Bestand | Inhoud |
| --- | --- |
| `docs/prd-v1.md` | Product requirements, versie 1 |
| `db/schema.dbml` | Datamodel v1 in DBML (open in [dbdiagram.io](https://dbdiagram.io) voor het diagram) |
| `db/schema.sql` | Hetzelfde schema voor PostgreSQL 16 met pgvector en btree_gist |
| `db/erd.png` | ERD, geëxporteerd uit dbdiagram.io |

## Schema laden

```sh
createdb woonzorgdossier
psql -d woonzorgdossier -f db/schema.sql
```

Vereist de extensies `vector` (pgvector) en `btree_gist`.

## Afspraken

- Tabel- en kolomnamen in het Engels (snake_case), beschrijvingen in het Nederlands.
- Elke tabel heeft `care_home_id` (meerdere woonzorgcentra in één database), behalve `care_home` en `prompt_version`. Verwijzingen gebruiken `(care_home_id, x_id)`, zodat gegevens van verschillende woonzorgcentra nooit gemengd raken.
- `note_embedding.embedding` is voorlopig `vector(1536)`; aanpassen zodra het embeddingmodel (EU-hosting) gekozen is.
- Enkel synthetische data, nooit echte bewoners- of personeelsgegevens.
