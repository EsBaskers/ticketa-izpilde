-- Lokāla arkādes spēļu zāle, stāvoklis pirms klienta izmaiņas.
-- Viena spēle uz viena datora: spēles, spēlētāju pseidonīmi un rezultāti.
-- Kontu un sezonu vēl nav. Šo failu palaiž tukšā datubāzē.

CREATE TABLE games (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT
);

CREATE TABLE players (
    id SERIAL PRIMARY KEY,
    nickname TEXT NOT NULL UNIQUE,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE results (
    id SERIAL PRIMARY KEY,
    player_id INTEGER NOT NULL REFERENCES players (id),
    game_id INTEGER NOT NULL REFERENCES games (id),
    score INTEGER NOT NULL CHECK (score >= 0),
    duration_seconds INTEGER NOT NULL CHECK (duration_seconds >= 0),
    played_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Dati, kas zālē jau bija pirms tiešsaistes. Tie ir 5 vecie rezultāti,
-- kurus migrācija nedrīkst pazaudēt.

INSERT INTO games (id, name, description) VALUES
    (1, 'Kosmosa skrējiens', 'Izvairies no šķēršļiem un krāj punktus'),
    (2, 'Ķieģeļu siena', 'Sit bumbu un nojauc ķieģeļus'),
    (3, 'Čūska', 'Klasiska čūska vienā ekrānā');

INSERT INTO players (id, nickname, created_at) VALUES
    (1, 'anna',    TIMESTAMP '2026-10-03 16:00:00'),
    (2, 'markus',  TIMESTAMP '2026-10-04 10:50:00'),
    (3, 'liga',    TIMESTAMP '2026-10-12 15:30:00'),
    (4, 'roberts', TIMESTAMP '2026-11-18 12:55:00');

INSERT INTO results (id, player_id, game_id, score, duration_seconds, played_at) VALUES
    (1, 1, 1, 12500, 186, TIMESTAMP '2026-10-03 16:12:00'),
    (2, 2, 1,  9800, 154, TIMESTAMP '2026-10-04 11:05:00'),
    (3, 3, 2,  4300,  97, TIMESTAMP '2026-10-12 15:40:00'),
    (4, 1, 3,  2100,  64, TIMESTAMP '2026-11-02 18:20:00'),
    (5, 4, 2,  7600, 121, TIMESTAMP '2026-11-18 13:08:00');

-- Lai nākamais INSERT bez id neuzdurtos jau aizņemtajiem numuriem.
SELECT setval('games_id_seq', (SELECT MAX(id) FROM games));
SELECT setval('players_id_seq', (SELECT MAX(id) FROM players));
SELECT setval('results_id_seq', (SELECT MAX(id) FROM results));
