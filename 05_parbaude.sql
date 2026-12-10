-- Pierādījums, ka vecie ieraksti saglabājās.
-- Palaiž pēc 03_migracija.sql un pirms 06_testi.sql,
-- jo tests pieliek vienu jaunu rezultātu un tad rindu skaits vairs nav 5.

-- Rindu skaits. Gaidu: pirms = 5, pec = 5.
SELECT
    (SELECT COUNT(*) FROM results_backup) AS pirms,
    (SELECT COUNT(*) FROM results) AS pec;

-- Kas bija kopijā, bet vairs nav rezultātos. Gaidu: 0 rindas.
SELECT id, player_id, game_id, score, duration_seconds, played_at
FROM results_backup
EXCEPT
SELECT id, player_id, game_id, score, duration_seconds, played_at
FROM results;

-- Kas ir rezultātos, bet nebija kopijā. Gaidu: 0 rindas.
-- Jauna ir tikai kolonna season_id, vecās kolonnas sakrīt.
SELECT id, player_id, game_id, score, duration_seconds, played_at
FROM results
EXCEPT
SELECT id, player_id, game_id, score, duration_seconds, played_at
FROM results_backup;

-- Pseidonīmi un spēles arī nav aiztikti.
SELECT id, nickname, created_at
FROM players_backup
EXCEPT
SELECT id, nickname, created_at
FROM players;

SELECT id, name, description
FROM games_backup
EXCEPT
SELECT id, name, description
FROM games;

-- Visi pieci vecie rezultāti karājas pie "Vēsturiskā sezona".
SELECT r.id, p.nickname, g.name AS spele, r.score, s.name AS sezona
FROM results r
JOIN players p ON p.id = r.player_id
JOIN games g ON g.id = r.game_id
JOIN seasons s ON s.id = r.season_id
ORDER BY r.id;
