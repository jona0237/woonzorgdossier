-- =====================================================================
-- AI-first woonzorgdossier – DB-schema v1 (PostgreSQL 16 + pgvector)
-- Gebaseerd op docs/prd-v1.md. Bron van waarheid voor het model: db/schema.dbml
-- Conventies: Engelse snake_case-namen, Nederlandse beschrijvingen (COMMENT ON),
-- UUID-sleutels, bedragen als numeric(10,2), care_home_id op elke tabel (behalve care_home en
-- prompt_version) en samengestelde FK's (care_home_id, x_id) zodat verwijzingen binnen één WZC blijven.
-- Enkel synthetische data gebruiken (projectregel uit de PRD).
-- =====================================================================

BEGIN;

CREATE EXTENSION IF NOT EXISTS vector;      -- pgvector voor note_embedding
CREATE EXTENSION IF NOT EXISTS btree_gist;  -- exclusion constraint op verblijven

-- =====================================================================
-- Enums
-- =====================================================================

CREATE TYPE room_type        AS ENUM ('single', 'double', 'short_stay');
CREATE TYPE stay_type        AS ENUM ('permanent', 'short_stay', 'day_care');
CREATE TYPE absence_type     AS ENUM ('hospital', 'holiday', 'other');
CREATE TYPE staff_role       AS ENUM ('nurse', 'head_nurse', 'care_assistant', 'paramedic', 'logistics', 'administration', 'director');
CREATE TYPE app_role         AS ENUM ('care', 'head_nurse', 'administration', 'director', 'dpo');
CREATE TYPE recording_status AS ENUM ('uploaded', 'transcribed', 'structured', 'failed');
CREATE TYPE note_category    AS ENUM ('behavior_observation', 'wound_care', 'adl', 'incident', 'other');
CREATE TYPE note_status      AS ENUM ('draft', 'confirmed', 'edited', 'rejected');
CREATE TYPE incident_type    AS ENUM ('fall', 'aggression', 'medication_error', 'wandering', 'other');
CREATE TYPE severity_level   AS ENUM ('low', 'medium', 'high');
CREATE TYPE review_status    AS ENUM ('draft', 'confirmed', 'closed');
CREATE TYPE invoice_status   AS ENUM ('draft', 'checked', 'approved', 'sent', 'exported', 'cancelled');
CREATE TYPE invoice_line_type AS ENUM ('daily_rate', 'supplement', 'absence_credit', 'correction');
CREATE TYPE warning_type     AS ENUM ('missing_absence', 'supplement_without_note', 'unusual_amount', 'missing_rate', 'missing_data', 'other');
CREATE TYPE alert_severity   AS ENUM ('info', 'warning', 'blocking');
CREATE TYPE check_source     AS ENUM ('rule', 'ai');
CREATE TYPE alert_status     AS ENUM ('open', 'resolved', 'dismissed');
CREATE TYPE shift_type       AS ENUM ('early', 'late', 'night', 'day', 'other');
CREATE TYPE shift_status     AS ENUM ('planned', 'worked', 'cancelled');
CREATE TYPE leave_type       AS ENUM ('vacation', 'sick', 'training', 'other');
CREATE TYPE leave_status     AS ENUM ('requested', 'approved', 'rejected');
CREATE TYPE day_part         AS ENUM ('early', 'late', 'night');
CREATE TYPE access_action    AS ENUM ('view', 'create', 'update', 'delete', 'export', 'ai_query', 'login');
CREATE TYPE ai_feature       AS ENUM ('z1_transcription', 'z1_structuring', 'z3_incident_detection', 'd1_invoice_check', 'd2_staffing_check', 'd3_assistant', 'embedding');
CREATE TYPE ai_run_status    AS ENUM ('success', 'error', 'refused');
CREATE TYPE query_status     AS ENUM ('answered', 'refused', 'error');

COMMENT ON TYPE room_type        IS 'Kamertype: eenpersoons, tweepersoons, kortverblijf';
COMMENT ON TYPE stay_type        IS 'Verblijfstype: vast verblijf, kortverblijf, dagverzorging';
COMMENT ON TYPE absence_type     IS 'Soort afwezigheid: ziekenhuis, vakantie/familie, andere';
COMMENT ON TYPE staff_role       IS 'Functie: verpleegkundige, hoofdverpleegkundige, zorgkundige, paramedicus, logistiek, administratie, directeur';
COMMENT ON TYPE app_role         IS 'Gebruikersrol: zorg (eigen afdelingen), hoofdverpleging, administratie (facturatie en HR), directie (alles), DPO';
COMMENT ON TYPE recording_status IS 'Status spraakopname: ontvangen, omgezet naar tekst, gestructureerd, mislukt';
COMMENT ON TYPE note_category    IS 'Categorie notitie: gedragsobservatie, wondzorg, ADL, incident, andere';
COMMENT ON TYPE note_status      IS 'Status notitie: concept, bevestigd (één tik), bevestigd na aanpassing, afgewezen';
COMMENT ON TYPE incident_type    IS 'Soort incident: val, agressie, medicatiefout, dwaalgedrag, andere';
COMMENT ON TYPE severity_level   IS 'Ernst: laag, gemiddeld, hoog';
COMMENT ON TYPE review_status    IS 'Nakijkstatus: concept, bevestigd, afgehandeld';
COMMENT ON TYPE invoice_status   IS 'Factuurstatus: concept, gecontroleerd, goedgekeurd, verstuurd, geëxporteerd (gesimuleerd), geannuleerd';
COMMENT ON TYPE invoice_line_type IS 'Soort factuurlijn: dagprijs, supplement, verrekening afwezigheid, correctie';
COMMENT ON TYPE warning_type     IS 'Soort factuurwaarschuwing: ontbrekende afwezigheid, supplement zonder notitie, ongewoon bedrag, geen dagprijs, ontbrekende gegevens, andere';
COMMENT ON TYPE alert_severity   IS 'Ernst van een waarschuwing: info, waarschuwing, blokkerend';
COMMENT ON TYPE check_source     IS 'Bron van een controle: regel of AI';
COMMENT ON TYPE alert_status     IS 'Status van een signaal: open, opgelost, genegeerd';
COMMENT ON TYPE shift_type       IS 'Soort dienst: vroeg, laat, nacht, dag, andere';
COMMENT ON TYPE shift_status     IS 'Status dienst: gepland, gewerkt, geannuleerd';
COMMENT ON TYPE leave_type       IS 'Soort verlof: vakantie, ziekte, opleiding, andere';
COMMENT ON TYPE leave_status     IS 'Status verlof: aangevraagd, goedgekeurd, geweigerd';
COMMENT ON TYPE day_part         IS 'Dagdeel voor de personeelsnorm: vroeg, laat, nacht';
COMMENT ON TYPE access_action    IS 'Actie in de toegangslog: bekijken, aanmaken, wijzigen, verwijderen, exporteren, AI-vraag, aanmelden';
COMMENT ON TYPE ai_feature       IS 'AI-functie uit de PRD: Z1 spraak/structuur, Z3 incident, D1 facturatie, D2 personeelsnorm, D3 assistent, embeddings';
COMMENT ON TYPE ai_run_status    IS 'Resultaat van een AI-aanroep: gelukt, fout, geweigerd';
COMMENT ON TYPE query_status     IS 'Status van een vraag aan de assistent: beantwoord, geweigerd, fout';

-- =====================================================================
-- Organisatie
-- =====================================================================

CREATE TABLE care_home (
    id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name              text NOT NULL,
    enterprise_number text,
    street            text,
    postal_code       text,
    city              text,
    bed_count         int CHECK (bed_count >= 0),
    created_at        timestamptz NOT NULL DEFAULT now(),
    updated_at        timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE  care_home IS 'Woonzorgcentrum (klant/tenant). Alle andere gegevens horen bij één woonzorgcentrum.';
COMMENT ON COLUMN care_home.name IS 'Naam van het woonzorgcentrum';
COMMENT ON COLUMN care_home.enterprise_number IS 'KBO-ondernemingsnummer';
COMMENT ON COLUMN care_home.bed_count IS 'Aantal erkende bedden (basis voor prijs per bed)';

CREATE TABLE unit (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id uuid NOT NULL REFERENCES care_home(id),
    name         text NOT NULL,
    code         text,
    active       boolean NOT NULL DEFAULT true,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),
    UNIQUE (care_home_id, name),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
COMMENT ON TABLE  unit IS 'Afdeling binnen een woonzorgcentrum (±36 bewoners). Basis voor toegangsrechten en personeelsnorm.';
COMMENT ON COLUMN unit.name IS 'Naam van de afdeling';
COMMENT ON COLUMN unit.code IS 'Korte code, bv. "A1"';

CREATE TABLE room (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id uuid NOT NULL REFERENCES care_home(id),
    unit_id      uuid NOT NULL,
    number       text NOT NULL,
    room_type    room_type NOT NULL DEFAULT 'single',
    capacity     smallint NOT NULL DEFAULT 1 CHECK (capacity > 0),
    active       boolean NOT NULL DEFAULT true,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),
    UNIQUE (care_home_id, number),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, unit_id) REFERENCES unit (care_home_id, id),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
CREATE INDEX ON room (unit_id);
COMMENT ON TABLE  room IS 'Kamer op een afdeling.';
COMMENT ON COLUMN room.number IS 'Kamernummer zoals gebruikt op de afdeling';
COMMENT ON COLUMN room.room_type IS 'Kamertype, bepaalt mee de dagprijs';
COMMENT ON COLUMN room.capacity IS 'Aantal bedden in de kamer';

-- =====================================================================
-- Bewoners
-- =====================================================================

CREATE TABLE resident (
    id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id          uuid NOT NULL REFERENCES care_home(id),
    first_name            text NOT NULL,
    last_name             text NOT NULL,
    birth_date            date,
    gender                text,
    health_insurer        text,
    insurer_member_number text,
    billing_contact       text,
    created_at            timestamptz NOT NULL DEFAULT now(),
    updated_at            timestamptz NOT NULL DEFAULT now(),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
CREATE INDEX ON resident (care_home_id, last_name, first_name);
COMMENT ON TABLE  resident IS 'Bewoner. Enkel synthetische data in de MVP. De huidige kamer volgt uit het lopende verblijf (stay).';
COMMENT ON COLUMN resident.gender IS 'Vrij veld (m/v/x)';
COMMENT ON COLUMN resident.health_insurer IS 'Ziekenfonds (voor gesimuleerde export naar de zorgkas)';
COMMENT ON COLUMN resident.insurer_member_number IS 'Aansluitingsnummer bij het ziekenfonds';
COMMENT ON COLUMN resident.billing_contact IS 'Naam en adres van wie de factuur ontvangt';

CREATE TABLE stay (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id uuid NOT NULL REFERENCES care_home(id),
    resident_id  uuid NOT NULL,
    room_id      uuid NOT NULL,
    stay_type    stay_type NOT NULL DEFAULT 'permanent',
    start_date   date NOT NULL,
    end_date     date,
    end_reason   text,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),
    CHECK (end_date IS NULL OR end_date >= start_date),
    -- Een bewoner kan geen twee verblijven tegelijk hebben
    EXCLUDE USING gist (resident_id WITH =, daterange(start_date, end_date, '[]') WITH &&),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, resident_id) REFERENCES resident (care_home_id, id),
    FOREIGN KEY (care_home_id, room_id) REFERENCES room (care_home_id, id),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
CREATE INDEX ON stay (room_id);
COMMENT ON TABLE  stay IS 'Verblijf van een bewoner in een kamer. Een kamerwissel = nieuw verblijf. Overlappende verblijven per bewoner zijn uitgesloten.';
COMMENT ON COLUMN stay.start_date IS 'Eerste dag van het verblijf';
COMMENT ON COLUMN stay.end_date IS 'Laatste dag; leeg = lopend verblijf';
COMMENT ON COLUMN stay.end_reason IS 'Bv. overlijden, ontslag, kamerwissel';

-- =====================================================================
-- HR: medewerkers (vroeg aangemaakt omdat zorg en gebruikers ernaar verwijzen)
-- =====================================================================

CREATE TABLE staff_member (
    id                      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id            uuid NOT NULL REFERENCES care_home(id),
    home_unit_id            uuid,
    first_name              text NOT NULL,
    last_name               text NOT NULL,
    role                    staff_role NOT NULL,
    contract_hours_per_week numeric(4,1) CHECK (contract_hours_per_week >= 0),
    employment_start        date,
    employment_end          date,
    active                  boolean NOT NULL DEFAULT true,
    created_at              timestamptz NOT NULL DEFAULT now(),
    updated_at              timestamptz NOT NULL DEFAULT now(),
    CHECK (employment_end IS NULL OR employment_start IS NULL OR employment_end >= employment_start),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, home_unit_id) REFERENCES unit (care_home_id, id),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
CREATE INDEX ON staff_member (care_home_id, role);
CREATE INDEX ON staff_member (home_unit_id);
COMMENT ON TABLE  staff_member IS 'Medewerker van het woonzorgcentrum. Enkel synthetische data in de MVP.';
COMMENT ON COLUMN staff_member.home_unit_id IS 'Vaste afdeling; extra afdelingen via app_user_unit';
COMMENT ON COLUMN staff_member.role IS 'Functie, gebruikt voor de personeelsnorm';
COMMENT ON COLUMN staff_member.contract_hours_per_week IS 'Contracturen per week';

-- =====================================================================
-- Gebruikers
-- =====================================================================

CREATE TABLE app_user (
    id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id    uuid NOT NULL REFERENCES care_home(id),
    staff_member_id uuid,
    email           text NOT NULL UNIQUE,
    display_name    text NOT NULL,
    role            app_role NOT NULL,
    active          boolean NOT NULL DEFAULT true,
    last_login_at   timestamptz,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, staff_member_id) REFERENCES staff_member (care_home_id, id),
    -- Eén gebruiker per medewerker (gelijk aan uniek staff_member_id door de samengestelde FK)
    UNIQUE (care_home_id, staff_member_id),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
COMMENT ON TABLE  app_user IS 'Gebruiker van de app of webapp, met rol.';
COMMENT ON COLUMN app_user.staff_member_id IS 'Koppeling met medewerker (leeg voor bv. externe DPO)';
COMMENT ON COLUMN app_user.role IS 'Bepaalt wat de gebruiker (en de AI-assistent namens de gebruiker) mag zien';

CREATE TABLE app_user_unit (
    care_home_id uuid NOT NULL REFERENCES care_home(id),
    app_user_id uuid NOT NULL,
    unit_id     uuid NOT NULL,
    created_at  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (app_user_id, unit_id),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, app_user_id) REFERENCES app_user (care_home_id, id) ON DELETE CASCADE,
    FOREIGN KEY (care_home_id, unit_id) REFERENCES unit (care_home_id, id)
);
CREATE INDEX ON app_user_unit (unit_id);
COMMENT ON TABLE app_user_unit IS 'Afdelingen waartoe een gebruiker toegang heeft (zorgpersoneel kan op meerdere afdelingen werken). Directie en administratie hebben geen rijen nodig.';

-- =====================================================================
-- AI-data: prompts en aanroepen (vroeg aangemaakt omdat andere tabellen ernaar verwijzen)
-- =====================================================================

CREATE TABLE prompt_version (
    id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    feature            ai_feature NOT NULL,
    name               text NOT NULL,
    version            int NOT NULL CHECK (version > 0),
    model              text NOT NULL,
    system_prompt      text,
    template           text NOT NULL,
    output_schema      jsonb,
    parameters         jsonb,
    is_active          boolean NOT NULL DEFAULT false,
    created_by_user_id uuid REFERENCES app_user(id),
    created_at         timestamptz NOT NULL DEFAULT now(),
    UNIQUE (feature, name, version)
);
-- Max. één actieve versie per feature en naam
CREATE UNIQUE INDEX prompt_version_one_active ON prompt_version (feature, name) WHERE is_active;
COMMENT ON TABLE  prompt_version IS 'Versie van een prompt. Globaal (niet per woonzorgcentrum), nooit overschrijven: nieuwe versie maken.';
COMMENT ON COLUMN prompt_version.name IS 'Naam van de prompt binnen de feature';
COMMENT ON COLUMN prompt_version.model IS 'Modelnaam waarvoor de prompt bedoeld is';
COMMENT ON COLUMN prompt_version.template IS 'Prompttekst met placeholders';
COMMENT ON COLUMN prompt_version.output_schema IS 'JSON-schema van de verwachte uitvoer (bv. velden van de notitie)';
COMMENT ON COLUMN prompt_version.parameters IS 'Temperatuur, max tokens, ...';
COMMENT ON COLUMN prompt_version.is_active IS 'Max. één actieve versie per feature en naam';

CREATE TABLE ai_run (
    id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id      uuid NOT NULL REFERENCES care_home(id),
    feature           ai_feature NOT NULL,
    prompt_version_id uuid REFERENCES prompt_version(id),
    app_user_id       uuid,
    provider          text NOT NULL,
    model             text NOT NULL,
    region            text,
    input             jsonb,
    output            jsonb,
    input_tokens      int CHECK (input_tokens >= 0),
    output_tokens     int CHECK (output_tokens >= 0),
    latency_ms        int CHECK (latency_ms >= 0),
    cost_eur          numeric(10,4),
    status            ai_run_status NOT NULL,
    error_message     text,
    started_at        timestamptz NOT NULL DEFAULT now(),
    finished_at       timestamptz,
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, app_user_id) REFERENCES app_user (care_home_id, id),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
CREATE INDEX ON ai_run (care_home_id, feature, started_at);
CREATE INDEX ON ai_run (prompt_version_id);
COMMENT ON TABLE  ai_run IS 'Eén AI-aanroep met model, promptversie, invoer en uitvoer. Maakt elke notitie, waarschuwing en elk antwoord traceerbaar.';
COMMENT ON COLUMN ai_run.prompt_version_id IS 'Leeg bij aanroepen zonder prompt (bv. spraak naar tekst)';
COMMENT ON COLUMN ai_run.app_user_id IS 'Gebruiker die de actie startte; leeg bij batchjobs';
COMMENT ON COLUMN ai_run.provider IS 'AI-provider (EU-verwerking, geen training op data)';
COMMENT ON COLUMN ai_run.region IS 'Verwerkingsregio, moet in de EU liggen';
COMMENT ON COLUMN ai_run.input IS 'Invoer (geminimaliseerd: enkel wat nodig is)';
COMMENT ON COLUMN ai_run.output IS 'Ruwe uitvoer van het model';

-- =====================================================================
-- Zorg
-- =====================================================================

CREATE TABLE voice_recording (
    id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id         uuid NOT NULL REFERENCES care_home(id),
    resident_id          uuid,
    staff_member_id      uuid NOT NULL,
    recorded_at          timestamptz NOT NULL,
    duration_seconds     int CHECK (duration_seconds >= 0),
    audio_path           text,
    audio_deleted_at     timestamptz,
    transcript           text,
    transcription_run_id uuid,
    status               recording_status NOT NULL DEFAULT 'uploaded',
    created_at           timestamptz NOT NULL DEFAULT now(),
    updated_at           timestamptz NOT NULL DEFAULT now(),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, resident_id) REFERENCES resident (care_home_id, id),
    FOREIGN KEY (care_home_id, staff_member_id) REFERENCES staff_member (care_home_id, id),
    FOREIGN KEY (care_home_id, transcription_run_id) REFERENCES ai_run (care_home_id, id),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
CREATE INDEX ON voice_recording (staff_member_id, recorded_at);
CREATE INDEX ON voice_recording (resident_id);
COMMENT ON TABLE  voice_recording IS 'Spraakopname (Z1). Audio wordt na omzetting en bevestiging verwijderd; enkel het transcript blijft bewaard.';
COMMENT ON COLUMN voice_recording.resident_id IS 'Bewoner bij wie ingesproken werd (kan door AI aangevuld worden)';
COMMENT ON COLUMN voice_recording.staff_member_id IS 'Wie insprak';
COMMENT ON COLUMN voice_recording.audio_path IS 'Locatie van het audiobestand; leeg na verwijdering';
COMMENT ON COLUMN voice_recording.audio_deleted_at IS 'Tijdstip waarop de audio verwijderd is (GDPR)';

CREATE TABLE care_note (
    id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id         uuid NOT NULL REFERENCES care_home(id),
    resident_id          uuid NOT NULL,
    unit_id              uuid NOT NULL,
    author_staff_id      uuid NOT NULL,
    voice_recording_id   uuid,
    ai_run_id            uuid,
    category             note_category NOT NULL,
    body                 text NOT NULL,
    structured_fields    jsonb,
    ai_confidence        numeric(4,3) CHECK (ai_confidence BETWEEN 0 AND 1),
    review_required      boolean NOT NULL DEFAULT false,
    review_reason        text,
    status               note_status NOT NULL DEFAULT 'draft',
    observed_at          timestamptz NOT NULL,
    confirmed_by_user_id uuid,
    confirmed_at         timestamptz,
    created_at           timestamptz NOT NULL DEFAULT now(),
    updated_at           timestamptz NOT NULL DEFAULT now(),
    -- Bevestigde notities hebben altijd een bevestiger en tijdstip
    CHECK (status NOT IN ('confirmed', 'edited') OR (confirmed_by_user_id IS NOT NULL AND confirmed_at IS NOT NULL)),
    -- Z2: incidenten en wondzorg moeten altijd nagekeken worden
    CONSTRAINT care_note_review_by_risk CHECK (category NOT IN ('incident', 'wound_care') OR review_required),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, resident_id) REFERENCES resident (care_home_id, id),
    FOREIGN KEY (care_home_id, unit_id) REFERENCES unit (care_home_id, id),
    FOREIGN KEY (care_home_id, author_staff_id) REFERENCES staff_member (care_home_id, id),
    FOREIGN KEY (care_home_id, voice_recording_id) REFERENCES voice_recording (care_home_id, id),
    FOREIGN KEY (care_home_id, ai_run_id) REFERENCES ai_run (care_home_id, id),
    FOREIGN KEY (care_home_id, confirmed_by_user_id) REFERENCES app_user (care_home_id, id),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
CREATE INDEX ON care_note (resident_id, observed_at);
CREATE INDEX ON care_note (unit_id, observed_at);
CREATE INDEX ON care_note (author_staff_id, observed_at);
CREATE INDEX ON care_note (care_home_id, status);
COMMENT ON TABLE  care_note IS 'Dagboeknotitie bij een bewoner, ingesproken of getypt. Bron voor afwezigheden, supplementen en incidenten.';
COMMENT ON COLUMN care_note.unit_id IS 'Afdeling op het moment van de notitie (toegang en Z1 → D2)';
COMMENT ON COLUMN care_note.voice_recording_id IS 'Leeg bij getypte notitie';
COMMENT ON COLUMN care_note.ai_run_id IS 'AI-aanroep die de notitie structureerde';
COMMENT ON COLUMN care_note.body IS 'Notitietekst';
COMMENT ON COLUMN care_note.structured_fields IS 'Ingevulde velden per categorie (bv. wondlocatie, grootte, verzorging)';
COMMENT ON COLUMN care_note.ai_confidence IS 'Zekerheidsscore van de AI (0-1)';
COMMENT ON COLUMN care_note.review_required IS 'Verplicht nakijken: incident, wondzorg of lage zekerheid (Z2)';
COMMENT ON COLUMN care_note.observed_at IS 'Moment van de observatie';

CREATE TABLE absence (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id        uuid NOT NULL REFERENCES care_home(id),
    stay_id             uuid NOT NULL,
    absence_type        absence_type NOT NULL,
    start_date          date NOT NULL,
    end_date            date,
    source_care_note_id uuid,
    remarks             text,
    created_at          timestamptz NOT NULL DEFAULT now(),
    updated_at          timestamptz NOT NULL DEFAULT now(),
    CHECK (end_date IS NULL OR end_date >= start_date),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, stay_id) REFERENCES stay (care_home_id, id),
    FOREIGN KEY (care_home_id, source_care_note_id) REFERENCES care_note (care_home_id, id),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
CREATE INDEX ON absence (stay_id);
COMMENT ON TABLE  absence IS 'Afwezigheid tijdens een verblijf (ziekenhuis, vakantie). Wordt verrekend op de maandfactuur.';
COMMENT ON COLUMN absence.end_date IS 'Leeg = nog afwezig';
COMMENT ON COLUMN absence.source_care_note_id IS 'Notitie waaruit de afwezigheid automatisch afgeleid is (Z1 → D1)';

CREATE TABLE incident (
    id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id         uuid NOT NULL REFERENCES care_home(id),
    resident_id          uuid NOT NULL,
    unit_id              uuid NOT NULL,
    source_care_note_id  uuid,
    ai_run_id            uuid,
    reported_by_staff_id uuid,
    incident_type        incident_type NOT NULL,
    severity             severity_level NOT NULL DEFAULT 'low',
    occurred_at          timestamptz NOT NULL,
    location             text,
    description          text NOT NULL,
    actions_taken        text,
    injury               boolean,
    status               review_status NOT NULL DEFAULT 'draft',
    reviewed_by_user_id  uuid,
    reviewed_at          timestamptz,
    created_at           timestamptz NOT NULL DEFAULT now(),
    updated_at           timestamptz NOT NULL DEFAULT now(),
    -- Een nagekeken of afgehandeld incident heeft altijd een nakijker en tijdstip
    CONSTRAINT incident_reviewed_has_reviewer CHECK (status = 'draft' OR (reviewed_by_user_id IS NOT NULL AND reviewed_at IS NOT NULL)),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, resident_id) REFERENCES resident (care_home_id, id),
    FOREIGN KEY (care_home_id, unit_id) REFERENCES unit (care_home_id, id),
    FOREIGN KEY (care_home_id, source_care_note_id) REFERENCES care_note (care_home_id, id),
    FOREIGN KEY (care_home_id, ai_run_id) REFERENCES ai_run (care_home_id, id),
    FOREIGN KEY (care_home_id, reported_by_staff_id) REFERENCES staff_member (care_home_id, id),
    FOREIGN KEY (care_home_id, reviewed_by_user_id) REFERENCES app_user (care_home_id, id)
);
CREATE INDEX ON incident (resident_id, occurred_at);
CREATE INDEX ON incident (care_home_id, incident_type, occurred_at);
COMMENT ON TABLE  incident IS 'Incidentregistratie (bv. val). Door AI voorgesteld als concept, nagekeken door verpleging; zichtbaar in de directie-analyses.';
COMMENT ON COLUMN incident.source_care_note_id IS 'Notitie waaruit het incident herkend is (Z3)';
COMMENT ON COLUMN incident.location IS 'Bv. kamer, badkamer, gang';
COMMENT ON COLUMN incident.injury IS 'Letsel vastgesteld';

-- =====================================================================
-- Facturatie
-- =====================================================================

CREATE TABLE rate (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id uuid NOT NULL REFERENCES care_home(id),
    room_type    room_type NOT NULL,
    stay_type    stay_type NOT NULL,
    daily_price  numeric(10,2) NOT NULL CHECK (daily_price >= 0),
    valid_from   date NOT NULL,
    valid_to     date,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),
    CHECK (valid_to IS NULL OR valid_to >= valid_from),
    -- Geen overlappende dagprijzen voor dezelfde combinatie
    EXCLUDE USING gist (care_home_id WITH =, room_type WITH =, stay_type WITH =,
                        daterange(valid_from, valid_to, '[]') WITH &&),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
COMMENT ON TABLE  rate IS 'Dagprijs per kamertype en verblijfstype, met geldigheidsperiode.';
COMMENT ON COLUMN rate.daily_price IS 'Dagprijs in euro';
COMMENT ON COLUMN rate.valid_to IS 'Leeg = geldt nog';

CREATE TABLE supplement_type (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id uuid NOT NULL REFERENCES care_home(id),
    code         text NOT NULL,
    name         text NOT NULL,
    unit_label   text,
    unit_price   numeric(10,2) NOT NULL CHECK (unit_price >= 0),
    active       boolean NOT NULL DEFAULT true,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),
    UNIQUE (care_home_id, code),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
COMMENT ON TABLE  supplement_type IS 'Catalogus van aanrekenbare supplementen.';
COMMENT ON COLUMN supplement_type.name IS 'Bv. kapper, pedicure, wasgoed';
COMMENT ON COLUMN supplement_type.unit_label IS 'Eenheid, bv. "beurt", "kg"';

CREATE TABLE supplement (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id        uuid NOT NULL REFERENCES care_home(id),
    resident_id         uuid NOT NULL,
    supplement_type_id  uuid NOT NULL,
    delivered_on        date NOT NULL,
    quantity            numeric(8,2) NOT NULL DEFAULT 1 CHECK (quantity > 0),
    unit_price          numeric(10,2) NOT NULL CHECK (unit_price >= 0),
    source_care_note_id uuid,
    remarks             text,
    created_at          timestamptz NOT NULL DEFAULT now(),
    updated_at          timestamptz NOT NULL DEFAULT now(),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, resident_id) REFERENCES resident (care_home_id, id),
    FOREIGN KEY (care_home_id, supplement_type_id) REFERENCES supplement_type (care_home_id, id),
    FOREIGN KEY (care_home_id, source_care_note_id) REFERENCES care_note (care_home_id, id),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
CREATE INDEX ON supplement (resident_id, delivered_on);
COMMENT ON TABLE  supplement IS 'Geleverd supplement bij een bewoner, nog te factureren of gefactureerd via invoice_line.';
COMMENT ON COLUMN supplement.unit_price IS 'Prijs op het moment van levering';
COMMENT ON COLUMN supplement.source_care_note_id IS 'Notitie waaruit het supplement afgeleid is (Z1 → D1)';

CREATE TABLE invoice (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id     uuid NOT NULL REFERENCES care_home(id),
    resident_id      uuid NOT NULL,
    invoice_number   text,
    period_start     date NOT NULL,
    period_end       date NOT NULL,
    status           invoice_status NOT NULL DEFAULT 'draft',
    total_amount     numeric(10,2) NOT NULL DEFAULT 0,
    issued_on        date,
    due_on           date,
    exported_at      timestamptz,
    export_reference text,
    created_at       timestamptz NOT NULL DEFAULT now(),
    updated_at       timestamptz NOT NULL DEFAULT now(),
    CHECK (period_end >= period_start),
    UNIQUE (care_home_id, invoice_number),
    UNIQUE (resident_id, period_start),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, resident_id) REFERENCES resident (care_home_id, id),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
CREATE INDEX ON invoice (care_home_id, status);
COMMENT ON TABLE  invoice IS 'Maandfactuur per bewoner (D1).';
COMMENT ON COLUMN invoice.invoice_number IS 'Toegekend bij goedkeuring';
COMMENT ON COLUMN invoice.exported_at IS 'Gesimuleerde export naar de zorgkas';

CREATE TABLE invoice_line (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id  uuid NOT NULL REFERENCES care_home(id),
    invoice_id    uuid NOT NULL,
    line_type     invoice_line_type NOT NULL,
    description   text NOT NULL,
    quantity      numeric(8,2) NOT NULL DEFAULT 1,
    unit_price    numeric(10,2) NOT NULL,
    amount        numeric(10,2) NOT NULL,
    service_from  date,
    service_to    date,
    rate_id       uuid,
    supplement_id uuid,
    absence_id    uuid,
    created_at    timestamptz NOT NULL DEFAULT now(),
    CHECK (service_to IS NULL OR service_from IS NULL OR service_to >= service_from),
    -- Bedrag = aantal x eenheidsprijs (verrekening: negatieve eenheidsprijs)
    CONSTRAINT invoice_line_amount CHECK (amount = round(quantity * unit_price, 2)),
    -- Elke lijn verwijst naar de juiste bron; een correctie mag zonder bron
    CONSTRAINT invoice_line_source CHECK (
        CASE line_type
            WHEN 'daily_rate'     THEN rate_id IS NOT NULL AND supplement_id IS NULL AND absence_id IS NULL
            WHEN 'supplement'     THEN supplement_id IS NOT NULL AND rate_id IS NULL AND absence_id IS NULL
            WHEN 'absence_credit' THEN absence_id IS NOT NULL AND supplement_id IS NULL
            ELSE true
        END),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, invoice_id) REFERENCES invoice (care_home_id, id) ON DELETE CASCADE,
    FOREIGN KEY (care_home_id, rate_id) REFERENCES rate (care_home_id, id),
    FOREIGN KEY (care_home_id, supplement_id) REFERENCES supplement (care_home_id, id),
    -- Een supplement wordt maar één keer gefactureerd
    UNIQUE (care_home_id, supplement_id),
    FOREIGN KEY (care_home_id, absence_id) REFERENCES absence (care_home_id, id),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
CREATE INDEX ON invoice_line (invoice_id);
COMMENT ON TABLE  invoice_line IS 'Factuurlijn: dagprijs, supplement, verrekening afwezigheid of correctie, met verwijzing naar de bron.';
COMMENT ON COLUMN invoice_line.amount IS 'quantity x unit_price, negatief bij verrekening (afgedwongen met CHECK)';
COMMENT ON COLUMN invoice_line.supplement_id IS 'Uniek via (care_home_id, supplement_id): een supplement wordt maar één keer gefactureerd';

CREATE TABLE invoice_warning (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id        uuid NOT NULL REFERENCES care_home(id),
    invoice_id          uuid NOT NULL,
    invoice_line_id     uuid,
    warning_type        warning_type NOT NULL,
    severity            alert_severity NOT NULL DEFAULT 'warning',
    source              check_source NOT NULL,
    ai_run_id           uuid,
    message             text NOT NULL,
    related_entity      jsonb,
    status              alert_status NOT NULL DEFAULT 'open',
    resolved_by_user_id uuid,
    resolved_at         timestamptz,
    created_at          timestamptz NOT NULL DEFAULT now(),
    updated_at          timestamptz NOT NULL DEFAULT now(),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, invoice_id) REFERENCES invoice (care_home_id, id) ON DELETE CASCADE,
    FOREIGN KEY (care_home_id, invoice_line_id) REFERENCES invoice_line (care_home_id, id) ON DELETE CASCADE,
    FOREIGN KEY (care_home_id, ai_run_id) REFERENCES ai_run (care_home_id, id),
    FOREIGN KEY (care_home_id, resolved_by_user_id) REFERENCES app_user (care_home_id, id)
);
CREATE INDEX ON invoice_warning (invoice_id, status);
COMMENT ON TABLE  invoice_warning IS 'Mogelijke fout of ontbrekend gegeven op een factuur (US8). De administratie behandelt alleen deze uitzonderingen.';
COMMENT ON COLUMN invoice_warning.message IS 'Uitleg voor de administratie';
COMMENT ON COLUMN invoice_warning.related_entity IS 'Verwijzing naar betrokken gegevens (bv. notitie-id)';

-- =====================================================================
-- HR: rooster, verlof, norm
-- =====================================================================

CREATE TABLE shift (
    id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id    uuid NOT NULL REFERENCES care_home(id),
    staff_member_id uuid NOT NULL,
    unit_id         uuid NOT NULL,
    shift_type      shift_type NOT NULL,
    starts_at       timestamptz NOT NULL,
    ends_at         timestamptz NOT NULL,
    status          shift_status NOT NULL DEFAULT 'planned',
    exported_at     timestamptz,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    CHECK (ends_at > starts_at),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, staff_member_id) REFERENCES staff_member (care_home_id, id),
    FOREIGN KEY (care_home_id, unit_id) REFERENCES unit (care_home_id, id)
);
CREATE INDEX ON shift (unit_id, starts_at);
CREATE INDEX ON shift (staff_member_id, starts_at);
COMMENT ON TABLE  shift IS 'Dienst in het rooster.';
COMMENT ON COLUMN shift.unit_id IS 'Afdeling waar de dienst gepresteerd wordt';
COMMENT ON COLUMN shift.exported_at IS 'Tijdstip van (gesimuleerde) export naar het sociaal secretariaat';

CREATE TABLE leave (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id        uuid NOT NULL REFERENCES care_home(id),
    staff_member_id     uuid NOT NULL,
    leave_type          leave_type NOT NULL,
    start_date          date NOT NULL,
    end_date            date NOT NULL,
    status              leave_status NOT NULL DEFAULT 'requested',
    approved_by_user_id uuid,
    exported_at         timestamptz,
    remarks             text,
    created_at          timestamptz NOT NULL DEFAULT now(),
    updated_at          timestamptz NOT NULL DEFAULT now(),
    CHECK (end_date >= start_date),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, staff_member_id) REFERENCES staff_member (care_home_id, id),
    FOREIGN KEY (care_home_id, approved_by_user_id) REFERENCES app_user (care_home_id, id)
);
CREATE INDEX ON leave (staff_member_id, start_date);
COMMENT ON TABLE  leave IS 'Verlof of ziekte van een medewerker.';
COMMENT ON COLUMN leave.exported_at IS 'Tijdstip van (gesimuleerde) export naar het sociaal secretariaat';

CREATE TABLE staffing_norm (
    id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id    uuid NOT NULL REFERENCES care_home(id),
    unit_id         uuid NOT NULL,
    role            staff_role NOT NULL,
    day_part        day_part NOT NULL,
    weekday         smallint CHECK (weekday BETWEEN 1 AND 7),
    min_staff_count numeric(4,1) NOT NULL CHECK (min_staff_count >= 0),
    valid_from      date NOT NULL,
    valid_to        date,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    CHECK (valid_to IS NULL OR valid_to >= valid_from),
    -- Geen twee normen tegelijk voor dezelfde afdeling, functie, dagdeel en weekdag (leeg = elke dag)
    EXCLUDE USING gist (unit_id WITH =, role WITH =, day_part WITH =, (coalesce(weekday, 0)) WITH =,
                        daterange(valid_from, valid_to, '[]') WITH &&),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, unit_id) REFERENCES unit (care_home_id, id),
    -- Doel voor samengestelde verwijzingen (care_home_id, x_id)
    UNIQUE (care_home_id, id)
);
CREATE INDEX ON staffing_norm (unit_id, role, day_part);
COMMENT ON TABLE  staffing_norm IS 'Personeelsnorm per afdeling, functie en dagdeel.';
COMMENT ON COLUMN staffing_norm.role IS 'Functie waarvoor de norm geldt';
COMMENT ON COLUMN staffing_norm.weekday IS '1 = maandag ... 7 = zondag; leeg = elke dag';
COMMENT ON COLUMN staffing_norm.min_staff_count IS 'Minimum aantal aanwezige medewerkers (VTE mag)';
COMMENT ON COLUMN staffing_norm.valid_to IS 'Leeg = geldt nog';

CREATE TABLE staffing_alert (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id        uuid NOT NULL REFERENCES care_home(id),
    unit_id             uuid NOT NULL,
    staffing_norm_id    uuid,
    alert_date          date NOT NULL,
    day_part            day_part NOT NULL,
    role                staff_role NOT NULL,
    required_count      numeric(4,1) NOT NULL,
    planned_count       numeric(4,1) NOT NULL,
    source              check_source NOT NULL DEFAULT 'rule',
    ai_run_id           uuid,
    status              alert_status NOT NULL DEFAULT 'open',
    resolved_by_user_id uuid,
    resolved_at         timestamptz,
    created_at          timestamptz NOT NULL DEFAULT now(),
    updated_at          timestamptz NOT NULL DEFAULT now(),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, unit_id) REFERENCES unit (care_home_id, id),
    FOREIGN KEY (care_home_id, staffing_norm_id) REFERENCES staffing_norm (care_home_id, id),
    FOREIGN KEY (care_home_id, ai_run_id) REFERENCES ai_run (care_home_id, id),
    FOREIGN KEY (care_home_id, resolved_by_user_id) REFERENCES app_user (care_home_id, id)
);
CREATE INDEX ON staffing_alert (unit_id, alert_date);
CREATE INDEX ON staffing_alert (care_home_id, status);
COMMENT ON TABLE  staffing_alert IS 'Signaal dat een afdeling onder de personeelsnorm zakt (US10).';
COMMENT ON COLUMN staffing_alert.required_count IS 'Aantal volgens de norm';
COMMENT ON COLUMN staffing_alert.planned_count IS 'Aantal ingepland (rooster min verlof)';

-- =====================================================================
-- Toegangslog
-- =====================================================================

CREATE TABLE access_log (
    id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    care_home_id uuid NOT NULL REFERENCES care_home(id),
    app_user_id  uuid,
    occurred_at  timestamptz NOT NULL DEFAULT now(),
    action       access_action NOT NULL,
    entity_type  text NOT NULL,
    entity_id    uuid,
    resident_id  uuid,
    ai_run_id    uuid,
    ip_address   inet,
    user_agent   text,
    details      jsonb,
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, app_user_id) REFERENCES app_user (care_home_id, id),
    FOREIGN KEY (care_home_id, resident_id) REFERENCES resident (care_home_id, id),
    FOREIGN KEY (care_home_id, ai_run_id) REFERENCES ai_run (care_home_id, id)
);
CREATE INDEX ON access_log (care_home_id, occurred_at);
CREATE INDEX ON access_log (resident_id, occurred_at);
CREATE INDEX ON access_log (app_user_id, occurred_at);
COMMENT ON TABLE  access_log IS 'Toegangslog (GDPR): wie deed wat, wanneer, met welke gegevens. Alleen toevoegen, nooit wijzigen.';
COMMENT ON COLUMN access_log.app_user_id IS 'Leeg bij systeemacties';
COMMENT ON COLUMN access_log.entity_type IS 'Tabelnaam van het object, bv. "care_note"';
COMMENT ON COLUMN access_log.entity_id IS 'Id van het object';
COMMENT ON COLUMN access_log.resident_id IS 'Bewoner wiens gegevens het betreft (voor GDPR-inzage)';
COMMENT ON COLUMN access_log.ai_run_id IS 'Gevuld als de toegang via een AI-actie gebeurde';

-- Alleen toevoegen: wijzigen, verwijderen en leegmaken worden geweigerd.
-- Opschonen na de bewaartermijn gebeurt bewust apart door een beheerder (trigger tijdelijk uitschakelen).
CREATE FUNCTION access_log_append_only() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'access_log is alleen toevoegen: % is niet toegestaan', TG_OP;
END;
$$;
COMMENT ON FUNCTION access_log_append_only() IS 'Weigert UPDATE, DELETE en TRUNCATE op access_log (GDPR-toegangslog)';
CREATE TRIGGER access_log_no_update_delete BEFORE UPDATE OR DELETE ON access_log
    FOR EACH ROW EXECUTE FUNCTION access_log_append_only();
CREATE TRIGGER access_log_no_truncate BEFORE TRUNCATE ON access_log
    FOR EACH STATEMENT EXECUTE FUNCTION access_log_append_only();

-- =====================================================================
-- AI-assistent en zoekindex
-- =====================================================================

CREATE TABLE assistant_query (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id  uuid NOT NULL REFERENCES care_home(id),
    app_user_id   uuid NOT NULL,
    ai_run_id     uuid,
    question      text NOT NULL,
    generated_sql text,
    answer        text,
    result        jsonb,
    chart_spec    jsonb,
    sources       jsonb,
    row_count     int CHECK (row_count >= 0),
    status        query_status NOT NULL,
    user_rating   smallint CHECK (user_rating BETWEEN 1 AND 5),
    asked_at      timestamptz NOT NULL DEFAULT now(),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, app_user_id) REFERENCES app_user (care_home_id, id),
    FOREIGN KEY (care_home_id, ai_run_id) REFERENCES ai_run (care_home_id, id)
);
CREATE INDEX ON assistant_query (care_home_id, asked_at);
CREATE INDEX ON assistant_query (app_user_id);
COMMENT ON TABLE  assistant_query IS 'Vraag aan de AI-assistent (D3) met query, antwoord en bronnen. Alleen lezen, binnen de rechten van de gebruiker.';
COMMENT ON COLUMN assistant_query.question IS 'Vraag in gewone taal';
COMMENT ON COLUMN assistant_query.generated_sql IS 'Door de AI gegenereerde alleen-lezen query';
COMMENT ON COLUMN assistant_query.answer IS 'Antwoord in gewone taal';
COMMENT ON COLUMN assistant_query.result IS 'Resultaattabel (rijen) zoals getoond';
COMMENT ON COLUMN assistant_query.chart_spec IS 'Grafiekdefinitie, indien van toepassing';
COMMENT ON COLUMN assistant_query.sources IS 'Gebruikte gegevens: tabellen, filters, ids (US12)';
COMMENT ON COLUMN assistant_query.user_rating IS 'Beoordeling door de gebruiker (1-5), voor de success metric';

CREATE TABLE note_embedding (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    care_home_id uuid NOT NULL REFERENCES care_home(id),
    care_note_id uuid NOT NULL,
    resident_id  uuid NOT NULL,
    unit_id      uuid NOT NULL,
    chunk_index  smallint NOT NULL DEFAULT 0,
    content      text NOT NULL,
    embedding    vector(1536) NOT NULL,
    model        text NOT NULL,
    created_at   timestamptz NOT NULL DEFAULT now(),
    UNIQUE (care_note_id, chunk_index, model),
    -- Verwijzingen blijven binnen hetzelfde woonzorgcentrum
    FOREIGN KEY (care_home_id, care_note_id) REFERENCES care_note (care_home_id, id) ON DELETE CASCADE,
    FOREIGN KEY (care_home_id, resident_id) REFERENCES resident (care_home_id, id),
    FOREIGN KEY (care_home_id, unit_id) REFERENCES unit (care_home_id, id)
);
CREATE INDEX ON note_embedding (resident_id);
CREATE INDEX ON note_embedding (unit_id);
CREATE INDEX note_embedding_hnsw ON note_embedding USING hnsw (embedding vector_cosine_ops);
COMMENT ON TABLE  note_embedding IS 'Vectorrepresentatie van zorgnotities voor semantisch zoeken door de AI-assistent.';
COMMENT ON COLUMN note_embedding.resident_id IS 'Dubbel bewaard om snel te filteren';
COMMENT ON COLUMN note_embedding.unit_id IS 'Dubbel bewaard om binnen de toegangsrechten te zoeken';
COMMENT ON COLUMN note_embedding.content IS 'Tekstfragment dat ingebed is';
COMMENT ON COLUMN note_embedding.embedding IS 'Dimensie 1536 is voorlopig: hangt af van het embeddingmodel (nog te kiezen, EU-hosting)';

-- =====================================================================
-- updated_at automatisch bijwerken
-- =====================================================================

CREATE FUNCTION set_updated_at() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END;
$$;
COMMENT ON FUNCTION set_updated_at() IS 'Zet updated_at op het huidige tijdstip bij elke wijziging';

DO $$
DECLARE t text;
BEGIN
    FOR t IN
        SELECT c.table_name FROM information_schema.columns c
        JOIN information_schema.tables tb ON tb.table_name = c.table_name AND tb.table_schema = c.table_schema
        WHERE c.table_schema = 'public' AND c.column_name = 'updated_at' AND tb.table_type = 'BASE TABLE'
    LOOP
        EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE ON %I FOR EACH ROW EXECUTE FUNCTION set_updated_at()',
                       t || '_set_updated_at', t);
    END LOOP;
END;
$$;

COMMIT;
