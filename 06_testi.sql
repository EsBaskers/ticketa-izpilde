-- Testi ierobežojumiem.
-- Parasts skripts apstātos pie pirmās kļūdas, tāpēc noraidītie testi
-- ir katrs savā blokā. Ja tests iziet, ziņojumā ir "OK".

DO $$
BEGIN
    -- Tests 1. Divi konti ar vienu e-pastu.
    BEGIN
        INSERT INTO players (nickname, email, password_hash, is_active)
        VALUES ('epasta_tests', 'anna.tests@arcade.lv', 'heshs_nevis_parole', TRUE);

        INSERT INTO players (nickname, email, password_hash, is_active)
        VALUES ('epasta_tests_2', 'anna.tests@arcade.lv', 'heshs_nevis_parole', TRUE);

        RAISE EXCEPTION 'Tests 1 neizdevās: dublikāts tika pieņemts';
    EXCEPTION
        WHEN unique_violation THEN
            RAISE NOTICE 'Tests 1: dublēts e-pasts — noraidīts (UNIQUE). OK';
    END;

    -- Tests 2. E-pasts bez @.
    BEGIN
        INSERT INTO players (nickname, email, password_hash, is_active)
        VALUES ('slikts_epasts', 'nav-epasts', 'heshs_nevis_parole', TRUE);

        RAISE EXCEPTION 'Tests 2 neizdevās: e-pasts bez @ tika pieņemts';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'Tests 2: nederīgs e-pasts — noraidīts (CHECK). OK';
    END;

    -- Tests 3. Rezultāts bez sezonas.
    BEGIN
        INSERT INTO results (player_id, game_id, score, duration_seconds, played_at)
        VALUES (1, 1, 100, 30, TIMESTAMP '2026-12-10 12:00:00');

        RAISE EXCEPTION 'Tests 3 neizdevās: rezultāts bez sezonas tika pieņemts';
    EXCEPTION
        WHEN not_null_violation THEN
            RAISE NOTICE 'Tests 3: rezultāts bez sezonas — noraidīts (NOT NULL). OK';
    END;

    -- Tests 4. Sezona, kuras nav.
    BEGIN
        INSERT INTO results (player_id, game_id, score, duration_seconds, played_at, season_id)
        VALUES (1, 1, 100, 30, TIMESTAMP '2026-12-10 12:00:00', 999999);

        RAISE EXCEPTION 'Tests 4 neizdevās: neesoša sezona tika pieņemta';
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE NOTICE 'Tests 4: neesoša sezona — noraidīts (FOREIGN KEY). OK';
    END;

    -- Tests 5. Beigu datums pirms sākuma.
    BEGIN
        INSERT INTO seasons (name, start_date, end_date)
        VALUES ('Slikta sezona', DATE '2027-05-01', DATE '2027-04-01');

        RAISE EXCEPTION 'Tests 5 neizdevās: beigu datums pirms sākuma tika pieņemts';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'Tests 5: beigu datums pirms sākuma — noraidīts (CHECK). OK';
    END;

    -- Tests 6. Vēsturisko sezonu nedrīkst izmest, kamēr tai ir rezultāti.
    BEGIN
        DELETE FROM seasons WHERE name = 'Vēsturiskā sezona';

        RAISE EXCEPTION 'Tests 6 neizdevās: sezona ar rezultātiem tika izdzēsta';
    EXCEPTION
        WHEN foreign_key_violation THEN
            IF SQLERRM LIKE '%fk_results_season%' THEN
                RAISE NOTICE 'Tests 6: sezona ar rezultātiem dzēšana — noraidīts (FOREIGN KEY RESTRICT). OK';
                RAISE NOTICE 'Kļūda: %', SQLERRM;
            ELSE
                RAISE EXCEPTION 'Tests 6: FK nostrādāja, bet cits ierobežojums: %', SQLERRM;
            END IF;
    END;
END $$;

-- Tests 7. Jauns konts un jauns rezultāts ziemas sezonā.
-- Parole datubāzē netiek glabāta, tikai hešs.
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

-- Sezonas sarakstā jābūt tikai kristapam. Vecie 5 tur neparādās.
SELECT spele, nickname, punkti, sezona
FROM leaderboard_season
ORDER BY punkti DESC;

-- Visu laiku sarakstā ir vecie 5 un kristaps, kopā 6.
SELECT spele, nickname, punkti, sezona
FROM leaderboard_all_time
ORDER BY spele, punkti DESC;
