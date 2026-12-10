-- Klienta izmaiņa: tiešsaistes līderu saraksts.
-- Spēle paliek uz tās pašas datubāzes, tikai klāt nāk sezonas un konti.
-- Tabulas netiek mestas ārā. Vecās rindas paliek, tām pieliek sezonu.

-- 1. Sezonas. Nosaukums unikāls, beigu datums nevar būt pirms sākuma.
CREATE TABLE seasons (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    CONSTRAINT ck_seasons_datumi CHECK (end_date >= start_date)
);

INSERT INTO seasons (name, start_date, end_date) VALUES
    ('Vēsturiskā sezona', DATE '2026-09-01', DATE '2026-11-30'),
    ('Ziema 2026',        DATE '2026-12-01', DATE '2027-02-28');

-- 2. Spēlētāja konts. Vecajiem pseidonīmiem e-pasta nebija,
-- tāpēc email drīkst būt NULL. Jauns konts e-pastu ieliek pats.
-- UNIQUE tukšās vērtības PostgreSQL neuzskata par dublikātu.
ALTER TABLE players
    ADD COLUMN email TEXT UNIQUE,
    ADD COLUMN password_hash TEXT,
    ADD COLUMN is_active BOOLEAN NOT NULL DEFAULT TRUE;

ALTER TABLE players
    ADD CONSTRAINT ck_players_email
    CHECK (email IS NULL OR email LIKE '%@%');

-- 3. Rezultātam piesien sezonu. Vispirms kolonna ir tukša,
-- tad vecās rindas dabū "Vēsturiskā sezona", un tikai pēc tam NOT NULL.
-- Ja kāda rinda paliktu bez sezonas, SET NOT NULL apstātos un nekas netiktu izmests.
ALTER TABLE results
    ADD COLUMN season_id INTEGER;

UPDATE results
SET season_id = (SELECT id FROM seasons WHERE name = 'Vēsturiskā sezona')
WHERE season_id IS NULL;

SELECT COUNT(*) AS bez_sezonas FROM results WHERE season_id IS NULL;

ALTER TABLE results
    ALTER COLUMN season_id SET NOT NULL;

ALTER TABLE results
    ADD CONSTRAINT fk_results_season
    FOREIGN KEY (season_id) REFERENCES seasons (id) ON DELETE RESTRICT;
