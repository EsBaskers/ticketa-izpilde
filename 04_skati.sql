-- Divi līderu saraksti.
-- leaderboard_all_time ir vecais saraksts kopā ar jaunajām sezonām.
-- leaderboard_season rāda jaunāko sezonu, kas jau ir sākusies,
-- un tikai aktīvos kontus. Kad ziema beidzas, saraksts nepazūd,
-- tas paliek, kamēr nesākas nākamā sezona.

CREATE VIEW leaderboard_all_time AS
SELECT
    g.name AS spele,
    p.nickname,
    r.score AS punkti,
    r.duration_seconds AS ilgums_sekundes,
    r.played_at AS spelets,
    s.name AS sezona
FROM results r
JOIN players p ON p.id = r.player_id
JOIN games g ON g.id = r.game_id
JOIN seasons s ON s.id = r.season_id;

CREATE VIEW leaderboard_season AS
SELECT
    g.name AS spele,
    p.nickname,
    r.score AS punkti,
    r.duration_seconds AS ilgums_sekundes,
    r.played_at AS spelets,
    s.name AS sezona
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

-- Kārtošana ir vaicājumā, ne skatā, lai secība tiešām ir pēc punktiem.
-- No 2026-12-01 jaunākā iesāktā sezona ir "Ziema 2026", un tajā vēl nav rindu,
-- tāpēc sezonas skats pēc migrācijas ir tukšs. Vecie 5 paliek skatā
-- leaderboard_all_time. Jauno rezultātu pieliek 06_testi.sql.
SELECT spele, nickname, punkti, sezona
FROM leaderboard_all_time
ORDER BY spele, punkti DESC;

SELECT spele, nickname, punkti, sezona
FROM leaderboard_season
ORDER BY punkti DESC;
