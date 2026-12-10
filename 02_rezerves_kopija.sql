-- Rezerves kopija PIRMS tabulu maiņas.
-- CREATE TABLE ... AS TABLE nokopē rindas, bet ne indeksus un ne ierobežojumus.
-- Tā ir tikai datu kopija, ar ko vēlāk salīdzinu, vai vecie ieraksti palika.
-- DROP TABLE šeit nav.

CREATE TABLE players_backup AS TABLE players;
CREATE TABLE games_backup AS TABLE games;
CREATE TABLE results_backup AS TABLE results;

-- Ātra pārbaude, ka kopija nav tukša. Jābūt 4 spēlētājiem, 3 spēlēm, 5 rezultātiem.
SELECT
    (SELECT COUNT(*) FROM players_backup) AS players,
    (SELECT COUNT(*) FROM games_backup) AS games,
    (SELECT COUNT(*) FROM results_backup) AS results;
