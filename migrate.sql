-- Rezerves kopija, pēc tam ALTER TABLE. DROP TABLE nav.
-- Vecās rindas paliek, tām pieliek sezonu.

CREATE TABLE players_backup AS TABLE players;
CREATE TABLE games_backup AS TABLE games;
CREATE TABLE results_backup AS TABLE results;

SELECT
    (SELECT COUNT(*) FROM players_backup) AS players,
    (SELECT COUNT(*) FROM games_backup) AS games,
    (SELECT COUNT(*) FROM results_backup) AS results;

CREATE TABLE seasons (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    CONSTRAINT seasons_end_after_start CHECK (end_date >= start_date)
);

INSERT INTO seasons (name, start_date, end_date) VALUES
    ('Vēsturiskā sezona', DATE '2026-09-01', DATE '2026-11-30'),
    ('Ziema 2026',        DATE '2026-12-01', DATE '2027-02-28');

-- Vecajiem spēlētājiem e-pasta nebija, tāpēc email drīkst būt NULL.
ALTER TABLE players
    ADD COLUMN email TEXT UNIQUE,
    ADD COLUMN password_hash TEXT,
    ADD COLUMN is_active BOOLEAN NOT NULL DEFAULT TRUE;

ALTER TABLE players
    ADD CONSTRAINT players_email_has_at
    CHECK (email IS NULL OR email LIKE '%@%');

ALTER TABLE results
    ADD COLUMN season_id INTEGER;

UPDATE results
SET season_id = (SELECT id FROM seasons WHERE name = 'Vēsturiskā sezona')
WHERE season_id IS NULL;

SELECT COUNT(*) AS without_season FROM results WHERE season_id IS NULL;

ALTER TABLE results
    ALTER COLUMN season_id SET NOT NULL;

ALTER TABLE results
    ADD CONSTRAINT fk_results_season
    FOREIGN KEY (season_id) REFERENCES seasons (id) ON DELETE RESTRICT;

CREATE VIEW leaderboard_all_time AS
SELECT
    g.name AS game,
    p.nickname,
    r.score,
    r.duration_seconds,
    r.played_at,
    s.name AS season
FROM results r
JOIN players p ON p.id = r.player_id
JOIN games g ON g.id = r.game_id
JOIN seasons s ON s.id = r.season_id;

-- Jaunākā sezona, kas jau ir sākusies. No 2026-12-01 tā ir "Ziema 2026",
-- un tajā vēl nav rindu, tāpēc skats ir tukšs, kamēr tests neieliek jaunu rezultātu.
CREATE VIEW leaderboard_season AS
SELECT
    g.name AS game,
    p.nickname,
    r.score,
    r.duration_seconds,
    r.played_at,
    s.name AS season
FROM results r
JOIN players p ON p.id = r.player_id
JOIN games g ON g.id = r.game_id
JOIN seasons s ON s.id = r.season_id
WHERE s.id = (
    SELECT id
    FROM seasons
    WHERE start_date <= CURRENT_DATE
    ORDER BY start_date DESC
    LIMIT 1
)
  AND p.is_active;

SELECT game, nickname, score, season
FROM leaderboard_all_time
ORDER BY game, score DESC;

SELECT game, nickname, score, season
FROM leaderboard_season
ORDER BY score DESC;
