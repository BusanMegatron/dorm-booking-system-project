-- 1. Kontrola UNIQUE
-- Duplicitny email studenta

INSERT INTO STUDENT
(id_student, meno, priezvisko, email)
VALUES
(99, 'Test', 'Student', 'anna.novakova@example.com');


-- 2. Kontrola FOREIGN KEY
-- Neexistujuca kategoria izby

INSERT INTO IZBA
(id_izba, cislo_izby, poschodie, id_kategoria)
VALUES
(99, '999', 3, 999);


-- 3. Kontrola NOT NULL
-- Student bez mena

INSERT INTO STUDENT
(id_student, meno, priezvisko, email)
VALUES
(99, NULL, 'Test', 'test@example.com');


-- 4. Kontrola CHECK
-- Zaporny pocet lozok

INSERT INTO KATEGORIA_IZBY
(id_kategoria, nazov, pocet_lozok, vybavenie)
VALUES
(99, 'Testovacia', -2, 'Wi-Fi');


-- 5. Kontrola kapacity izby
-- Izba 101 je uz plne obsadena

INSERT INTO UBYTOVANIE
(id_ubytovanie, cislo_zmluvy, datum_od,
 datum_do, id_student, id_izba)
VALUES
(99, 'TEST-001', '2026-09-01',
 '2026-10-01', 6, 1);


-- 6. Kontrola prekryvania ubytovania
-- Student uz ma ubytovanie

INSERT INTO UBYTOVANIE
(id_ubytovanie, cislo_zmluvy, datum_od,
 datum_do, id_student, id_izba)
VALUES
(99, 'TEST-002', '2026-10-01',
 '2026-12-01', 1, 5);


-- 7. Kontrola prekryvania sadzieb

INSERT INTO SADZOBNIK
(id_sadzba, mesacna_sadzba, platnost_od,
 platnost_do, id_kategoria)
VALUES
(99, 15000, '2026-10-01',
 '2027-01-01', 2);


-- 8. Kontrola nespravnej sadzby

INSERT INTO PLATBA
(id_platba, suma, datum_platby,
 obdobie, id_ubytovanie, id_sadzba)
VALUES
(99, 18000, '2026-10-05',
 '2026-10', 1, 1);


-- 9. Kontrola nespravneho datumu

INSERT INTO POKUTA
(id_pokuta, dovod, suma, datum_udelenia,
 stav_uhrady, id_ubytovanie, id_zamestnanec)
VALUES
(99, 'Test', 1000, '2026-02-30',
 'neuhradena', 1, 1);


-- 10. Kontrola ochrany pouzitej sadzby

UPDATE SADZOBNIK
SET mesacna_sadzba = 20000
WHERE id_sadzba = 2;

PRAGMA foreign_key_check;

PRAGMA integrity_check;