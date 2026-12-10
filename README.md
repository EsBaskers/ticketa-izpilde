# Arcade Night

Trīs spēles un kopīgs tiešsaistes līderu saraksts.

```
powershell -ExecutionPolicy Bypass -File server.ps1
```

Tad atver http://127.0.0.1:8765/. Segvārds, spēle, un rezultāts aiziet uz serveri. Zālē redz šīs sezonas līderus, lapā Līderi ir arī visi laiki. Vecie pieci rezultāti paliek vēsturē. Jauno rezultātu serveris liek pie sezonas, kas šobrīd ir sākusies.

- Kosmosa skrējiens — bultiņas vai pele
- Ķieģeļu siena — bultiņas vai pele, atstarpe palaiž bumbu
- Čūska — bultiņas

Datubāzes skripti tai pašai struktūrai ir PostgreSQL. Tabulas netiek dzēstas. Tukšā datubāzē:

```
psql -d arcade_night -f schema.sql
psql -d arcade_night -f migrate.sql
psql -d arcade_night -f tests.sql
```

`schema.sql` ir vecā datubāze ar 5 rezultātiem. `migrate.sql` nokopē tabulas un tad ar `ALTER TABLE` pieliek `seasons`, `email`, `password_hash`, `is_active` un `season_id`. `tests.sql` vispirms salīdzina ar kopiju, pēc tam pārbauda ierobežojumus.

## Izmaiņa

Vecie rezultāti tiek piesieti sezonai "Vēsturiskā sezona". Jaunā sezona ir "Ziema 2026". `season_id` vispirms ir tukšs, tad rindas tiek aizpildītas, un tikai pēc tam kolonna ir `NOT NULL` ar ārējo atslēgu `fk_results_season` un `ON DELETE RESTRICT`.

E-pasts ir unikāls. Ja tas ir ierakstīts, tajā jābūt `@`. Vecajiem pseidonīmiem e-pasta nav. Parole glabājas kā `password_hash`.

Skati: `leaderboard_all_time` un `leaderboard_season`. Sezonas skats rāda jaunāko sezonu, kas jau ir sākusies, un tikai aktīvos kontus.

## Ko gaidīt

Pēc `migrate.sql` abās rezultātu tabulās ir 5 rindas, `without_season` ir 0, sezonas skats ir tukšs.

`tests.sql` sākumā `before` un `after` ir 5, abi `EXCEPT` vaicājumi atgriež 0 rindas. Testi 1–6 tiek noraidīti. Tests 7 ieliek kristapa rezultātu 15400. Sezonas sarakstā ir tikai šī rinda, visu laiku sarakstā ir 6.
