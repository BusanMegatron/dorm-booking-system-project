-- 1. Pocet zaznamov v jednotlivych tabulkach

SELECT 'STUDENT' AS Tabulka, COUNT(*) AS Pocet FROM STUDENT
UNION ALL
SELECT 'KATEGORIA_IZBY', COUNT(*) FROM KATEGORIA_IZBY
UNION ALL
SELECT 'ZAMESTNANEC', COUNT(*) FROM ZAMESTNANEC
UNION ALL
SELECT 'IZBA', COUNT(*) FROM IZBA
UNION ALL
SELECT 'SADZOBNIK', COUNT(*) FROM SADZOBNIK
UNION ALL
SELECT 'UBYTOVANIE', COUNT(*) FROM UBYTOVANIE
UNION ALL
SELECT 'ZAMESTNANEC_IZBA', COUNT(*) FROM ZAMESTNANEC_IZBA
UNION ALL
SELECT 'PLATBA', COUNT(*) FROM PLATBA
UNION ALL
SELECT 'POKUTA', COUNT(*) FROM POKUTA;


-- 2. Zoznam ubytovanych studentov

SELECT
    s.meno,
    s.priezvisko,
    i.cislo_izby,
    k.nazov AS kategoria,
    u.datum_od,
    u.datum_do
FROM UBYTOVANIE AS u
JOIN STUDENT AS s
    ON u.id_student = s.id_student
JOIN IZBA AS i
    ON u.id_izba = i.id_izba
JOIN KATEGORIA_IZBY AS k
    ON i.id_kategoria = k.id_kategoria
WHERE u.datum_od <= '2026-12-01'
  AND u.datum_do > '2026-12-01'
ORDER BY i.cislo_izby;


-- 3. Obsadenost izieb

SELECT
    i.cislo_izby,
    k.nazov AS kategoria,
    k.pocet_lozok AS kapacita,
    COUNT(u.id_ubytovanie) AS obsadene,
    k.pocet_lozok - COUNT(u.id_ubytovanie) AS volne
FROM IZBA AS i
JOIN KATEGORIA_IZBY AS k
    ON i.id_kategoria = k.id_kategoria
LEFT JOIN UBYTOVANIE AS u
    ON i.id_izba = u.id_izba
    AND u.datum_od <= '2026-12-01'
    AND u.datum_do > '2026-12-01'
GROUP BY i.id_izba, i.cislo_izby,
         k.nazov, k.pocet_lozok
ORDER BY i.cislo_izby;


-- 4. Aktualny sadzobnik ubytovania

SELECT
    k.nazov AS kategoria,
    k.pocet_lozok,
    s.mesacna_sadzba / 100.0 AS cena_eur,
    s.platnost_od,
    s.platnost_do
FROM SADZOBNIK AS s
JOIN KATEGORIA_IZBY AS k
    ON s.id_kategoria = k.id_kategoria
WHERE s.platnost_od <= '2026-12-01'
  AND s.platnost_do > '2026-12-01'
ORDER BY cena_eur;


-- 5. Zamestnanci zodpovedni za izby

SELECT
    z.meno,
    z.priezvisko,
    z.funkcia,
    i.cislo_izby
FROM ZAMESTNANEC_IZBA AS zi
JOIN ZAMESTNANEC AS z
    ON zi.id_zamestnanec = z.id_zamestnanec
JOIN IZBA AS i
    ON zi.id_izba = i.id_izba
ORDER BY z.priezvisko, i.cislo_izby;


-- 6. Prehlad platieb studentov

SELECT
    s.meno,
    s.priezvisko,
    i.cislo_izby,
    p.obdobie,
    p.datum_platby,
    p.suma / 100.0 AS zaplatene_eur,
    sa.mesacna_sadzba / 100.0 AS sadzba_eur
FROM PLATBA AS p
JOIN UBYTOVANIE AS u
    ON p.id_ubytovanie = u.id_ubytovanie
JOIN STUDENT AS s
    ON u.id_student = s.id_student
JOIN IZBA AS i
    ON u.id_izba = i.id_izba
JOIN SADZOBNIK AS sa
    ON p.id_sadzba = sa.id_sadzba
ORDER BY p.obdobie, s.priezvisko;


-- 7. Celkove prijmy z ubytovania podla mesiacov

SELECT
    obdobie,
    COUNT(*) AS pocet_platieb,
    SUM(suma) / 100.0 AS prijem_eur
FROM PLATBA
GROUP BY obdobie
ORDER BY obdobie;


-- 8. Prehlad vsetkych pokut

SELECT
    s.meno AS meno_studenta,
    s.priezvisko AS priezvisko_studenta,
    p.dovod,
    p.suma / 100.0 AS pokuta_eur,
    p.datum_udelenia,
    p.stav_uhrady,
    z.meno || ' ' || z.priezvisko AS zamestnanec
FROM POKUTA AS p
JOIN UBYTOVANIE AS u
    ON p.id_ubytovanie = u.id_ubytovanie
JOIN STUDENT AS s
    ON u.id_student = s.id_student
JOIN ZAMESTNANEC AS z
    ON p.id_zamestnanec = z.id_zamestnanec
ORDER BY p.datum_udelenia;


-- 9. Neuhradene pokuty

SELECT
    s.meno,
    s.priezvisko,
    p.dovod,
    p.suma / 100.0 AS pokuta_eur,
    p.datum_udelenia
FROM POKUTA AS p
JOIN UBYTOVANIE AS u
    ON p.id_ubytovanie = u.id_ubytovanie
JOIN STUDENT AS s
    ON u.id_student = s.id_student
WHERE p.stav_uhrady = 'neuhradena'
ORDER BY p.datum_udelenia;


-- 10. Celkova financna statistika

SELECT
    (SELECT SUM(suma) FROM PLATBA)
        / 100.0 AS prijmy_z_ubytovania_eur,

    (SELECT SUM(suma) FROM POKUTA)
        / 100.0 AS pokuty_spolu_eur,

    (SELECT SUM(suma) FROM POKUTA
     WHERE stav_uhrady = 'uhradena')
        / 100.0 AS uhradene_pokuty_eur,

    (SELECT SUM(suma) FROM POKUTA
     WHERE stav_uhrady = 'neuhradena')
        / 100.0 AS neuhradene_pokuty_eur;




PRAGMA foreign_key_check;

PRAGMA integrity_check;