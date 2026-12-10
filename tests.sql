-- Vispirms pārbaude, ka vecie 5 rezultāti sakrīt ar kopiju.
-- Jaunais rezultāts tiek pielikts tikai beigās.

SELECT
    (SELECT COUNT(*) FROM results_backup) AS before,
    (SELECT COUNT(*) FROM results) AS after;

SELECT id, player_id, game_id, score, duration_seconds, played_at
FROM results_backup
EXCEPT
SELECT id, player_id, game_id, score, duration_seconds, played_at
FROM results;

SELECT id, player_id, game_id, score, duration_seconds, played_at
FROM results
EXCEPT
SELECT id, player_id, game_id, score, duration_seconds, played_at
FROM results_backup;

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

SELECT r.id, p.nickname, g.name AS game, r.score, s.name AS season
FROM results r
JOIN players p ON p.id = r.player_id
JOIN games g ON g.id = r.game_id
JOIN seasons s ON s.id = r.season_id
ORDER BY r.id;

-- Noraidītie testi ir katrs savā blokā, lai skripts neapstātos pie pirmās kļūdas.
DO $$
BEGIN
    BEGIN
        INSERT INTO players (nickname, email, password_hash, is_active)
        VALUES ('epasta_tests', 'anna.tests@arcade.lv', 'heshs_nevis_parole', TRUE);

        INSERT INTO players (nickname, email, password_hash, is_active)
        VALUES ('epasta_tests_2', 'anna.tests@arcade.lv', 'heshs_nevis_parole', TRUE);

        RAISE EXCEPTION 'duplicate email was accepted';
    EXCEPTION
        WHEN unique_violation THEN
            RAISE NOTICE 'Test 1: duplicate email rejected (UNIQUE). OK';
    END;

    BEGIN
        INSERT INTO players (nickname, email, password_hash, is_active)
        VALUES ('slikts_epasts', 'nav-epasts', 'heshs_nevis_parole', TRUE);

        RAISE EXCEPTION 'email without @ was accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'Test 2: invalid email rejected (CHECK). OK';
    END;

    BEGIN
        INSERT INTO results (player_id, game_id, score, duration_seconds, played_at)
        VALUES (1, 1, 100, 30, TIMESTAMP '2026-12-10 12:00:00');

        RAISE EXCEPTION 'result without season was accepted';
    EXCEPTION
        WHEN not_null_violation THEN
            RAISE NOTICE 'Test 3: result without season rejected (NOT NULL). OK';
    END;

    BEGIN
        INSERT INTO results (player_id, game_id, score, duration_seconds, played_at, season_id)
        VALUES (1, 1, 100, 30, TIMESTAMP '2026-12-10 12:00:00', 999999);

        RAISE EXCEPTION 'missing season was accepted';
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE NOTICE 'Test 4: missing season rejected (FOREIGN KEY). OK';
    END;

    BEGIN
        INSERT INTO seasons (name, start_date, end_date)
        VALUES ('Slikta sezona', DATE '2027-05-01', DATE '2027-04-01');

        RAISE EXCEPTION 'end date before start was accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'Test 5: end date before start rejected (CHECK). OK';
    END;

    BEGIN
        DELETE FROM seasons WHERE name = 'Vēsturiskā sezona';

        RAISE EXCEPTION 'season with results was deleted';
    EXCEPTION
        WHEN foreign_key_violation THEN
            IF SQLERRM LIKE '%fk_results_season%' THEN
                RAISE NOTICE 'Test 6: delete rejected (FOREIGN KEY RESTRICT). OK';
                RAISE NOTICE '%', SQLERRM;
            ELSE
                RAISE EXCEPTION 'unexpected foreign key error: %', SQLERRM;
            END IF;
    END;
END $$;

INSERT INTO players (nickname, email, password_hash, is_active)
SELECT 'kristaps', 'kristaps@arcade.lv', 'heshs_nevis_parole', TRUE
WHERE NOT EXISTS (
    SELECT 1 FROM players WHERE email = 'kristaps@arcade.lv'
);

INSERT INTO results (player_id, game_id, score, duration_seconds, played_at, season_id)
SELECT
    p.id,
    1,
    15400,
    200,
    TIMESTAMP '2026-12-10 18:40:00',
    s.id
FROM players p
JOIN seasons s ON s.name = 'Ziema 2026'
WHERE p.nickname = 'kristaps'
  AND NOT EXISTS (
      SELECT 1
      FROM results r
      WHERE r.player_id = p.id
        AND r.score = 15400
        AND r.season_id = s.id
  );

SELECT game, nickname, score, season
FROM leaderboard_season
ORDER BY score DESC;

SELECT game, nickname, score, season
FROM leaderboard_all_time
ORDER BY game, score DESC;
