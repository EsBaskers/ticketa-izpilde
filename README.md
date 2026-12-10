# Lokāla arkādes spēļu zāle

Arcade Night. Sākumā spēle stāvēja uz viena datora un glabāja rezultātus ar spēlētāju pseidonīmiem. Klients paprasīja tiešsaistes līderu sarakstu: sezonas un spēlētāju kontus. Veco sarakstu vajag paturēt kā vēsturi, nevis sākt datubāzi no nulles.

Datubāze ir PostgreSQL. Tabulas nemetu ārā, tikai pielieku kolonnas un jaunu `seasons` tabulu.

## Kā palaist

Tukšā datubāzē, šādā secībā:

```
psql -d arcade_night -f 01_sakotneja_shema.sql
psql -d arcade_night -f 02_rezerves_kopija.sql
psql -d arcade_night -f 03_migracija.sql
psql -d arcade_night -f 04_skati.sql
psql -d arcade_night -f 05_parbaude.sql
psql -d arcade_night -f 06_testi.sql
```

SQL Lab der tas pats: atver failus pēc kārtas un palaiž. `05` ir jāpalaiž pirms `06`, jo sestais fails pieliek vienu jaunu rezultātu.

## Ko izmainīju

1. Rezerves kopija pirms izmaiņām. `CREATE TABLE ... AS TABLE` nokopē rindas no `players`, `games` un `results`. Tas nav `DROP TABLE`.

2. Tabula `seasons` ar unikālu nosaukumu un pārbaudi, ka beigu datums nav pirms sākuma. Vecie rezultāti tiek piesieti sezonai "Vēsturiskā sezona" (2026-09-01 līdz 2026-11-30). Jaunā sezona ir "Ziema 2026".

3. `players` dabū `email` (unikāls, un ja ir ierakstīts, tad ar `@`), `password_hash` un `is_active`. Vecajiem pseidonīmiem e-pasta nebija, tāpēc `email` drīkst būt tukšs. Paroli kā tekstu neglabāju, tikai hešu.

4. `results` dabū `season_id`. Vispirms kolonna ir tukša, tad `UPDATE` aizpilda vecās rindas, un tikai pēc tam `NOT NULL` un ārējā atslēga `fk_results_season` ar `ON DELETE RESTRICT`. Sezonu, kurai ir rezultāti, izdzēst nevar.

5. Skati `leaderboard_all_time` un `leaderboard_season`. Visu laiku skats ir vecais saraksts kopā ar jaunajām sezonām. Sezonas skats rāda jaunāko sezonu, kas jau ir sākusies, un tikai aktīvos kontus.

Atsevišķus indeksus nepievienoju. Primārā atslēga un unikālais e-pasts indeksu izveido paši.

## Pārbaude, ka vecie dati palika

Pēc migrācijas, pirms jauna rezultāta:

- `results_backup` un `results` abos ir 5 rindas
- `EXCEPT` abos virzienos atgriež 0 rindas, tātad vecās kolonnas nav mainītas un neviena vecā rinda nav pazudusi
- visi 5 karājas pie "Vēsturiskā sezona"
- `bez_sezonas` ir 0

## Testi

`06_testi.sql` katru noraidījumu ķer atsevišķi, lai skripts neapstātos pie pirmās kļūdas.

1. Dublēts e-pasts — noraida UNIQUE
2. E-pasts bez `@` — noraida CHECK
3. Rezultāts bez sezonas — noraida NOT NULL
4. Sezona, kuras nav — noraida FOREIGN KEY
5. Beigu datums pirms sākuma — noraida CHECK
6. "Vēsturiskā sezona" ar rezultātiem — dzēšanu noraida `fk_results_season`
7. Jauns konts `kristaps` ar rezultātu 15400 sezonā "Ziema 2026". Sezonas sarakstā ir tikai šī rinda. Visu laiku sarakstā ir vecie 5 plus šī, kopā 6

## Secinājumi

Vecie dati paliek, jo lietoju `ALTER TABLE` un rezerves kopiju, nevis tabulu dzēšanu. Sezonu ar rezultātiem nevar izmest, tāpēc vēsture neaiziet nejauši. Parole datubāzē ir hešs, nevis teksts.
