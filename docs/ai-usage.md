# AI-gebruik (logboek)

Per feature een korte notitie over hoe we AI (Claude Code) gebruikten. Input voor het deel "AI usage & transparantie" van het Final Report. Een nieuwe rij komt erbij in stap 6 van de skill `feature-uit-prd`.

| Datum | Feature | Wat de AI voorstelde | Wat we overnamen of verwierpen, en waarom |
| --- | --- | --- | --- |
| 2026-12-15 | DB-schema v1 (`db/schema.dbml`, `db/schema.sql`) | Een volledig datamodel uit PRD v1 voor PostgreSQL 16 met pgvector: 27 tabellen in groepen (organisatie, bewoners, zorg, facturatie, HR, gebruikers, AI), enums, `care_home_id` voor meerdere woonzorgcentra, AI-logging via `ai_run` en `prompt_version`, en een embeddingtabel met `vector(1536)`. | Overgenomen als basis. Aangepast: zorgpersoneel kan op meerdere afdelingen werken, daarom een koppeltabel `app_user_unit`. De dimensie `vector(1536)` is voorlopig, omdat het embeddingmodel (EU-hosting) nog niet gekozen is. |
