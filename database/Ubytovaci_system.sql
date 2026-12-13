PRAGMA foreign_keys = ON;

CREATE TABLE STUDENT (
    id_student INTEGER PRIMARY KEY,
    meno TEXT NOT NULL,
    priezvisko TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    telefon TEXT
);

CREATE TABLE KATEGORIA_IZBY (
    id_kategoria INTEGER PRIMARY KEY,
    nazov TEXT NOT NULL UNIQUE,
    pocet_lozok INTEGER NOT NULL
        CHECK (pocet_lozok > 0),
    vybavenie TEXT NOT NULL
);

CREATE TABLE ZAMESTNANEC (
    id_zamestnanec INTEGER PRIMARY KEY,
    meno TEXT NOT NULL,
    priezvisko TEXT NOT NULL,
    funkcia TEXT NOT NULL,
    email TEXT NOT NULL,
    telefon TEXT
);

CREATE TABLE IZBA (
    id_izba INTEGER PRIMARY KEY,
    cislo_izby TEXT NOT NULL UNIQUE,
    poschodie INTEGER NOT NULL
        CHECK (poschodie >= 0),
    id_kategoria INTEGER NOT NULL,

    FOREIGN KEY (id_kategoria)
        REFERENCES KATEGORIA_IZBY(id_kategoria)
);

CREATE TABLE SADZOBNIK (
    id_sadzba INTEGER PRIMARY KEY,
    mesacna_sadzba INTEGER NOT NULL
        CHECK (mesacna_sadzba > 0),
    platnost_od TEXT NOT NULL,
    platnost_do TEXT NOT NULL,
    id_kategoria INTEGER NOT NULL,

    CHECK (platnost_do > platnost_od),

    FOREIGN KEY (id_kategoria)
        REFERENCES KATEGORIA_IZBY(id_kategoria)
);

CREATE TABLE UBYTOVANIE (
    id_ubytovanie INTEGER PRIMARY KEY,
    cislo_zmluvy TEXT NOT NULL UNIQUE,
    datum_od TEXT NOT NULL,
    datum_do TEXT NOT NULL,
    id_student INTEGER NOT NULL,
    id_izba INTEGER NOT NULL,

    CHECK (datum_do > datum_od),

    FOREIGN KEY (id_student)
        REFERENCES STUDENT(id_student),

    FOREIGN KEY (id_izba)
        REFERENCES IZBA(id_izba)
);

CREATE TABLE ZAMESTNANEC_IZBA (
    id_zamestnanec INTEGER NOT NULL,
    id_izba INTEGER NOT NULL,

    PRIMARY KEY (id_zamestnanec, id_izba),

    FOREIGN KEY (id_zamestnanec)
        REFERENCES ZAMESTNANEC(id_zamestnanec),

    FOREIGN KEY (id_izba)
        REFERENCES IZBA(id_izba)
);

CREATE TABLE PLATBA (
    id_platba INTEGER PRIMARY KEY,
    suma INTEGER NOT NULL
        CHECK (suma > 0),
    datum_platby TEXT NOT NULL,
    obdobie TEXT NOT NULL,
    id_ubytovanie INTEGER NOT NULL,
    id_sadzba INTEGER NOT NULL,

    FOREIGN KEY (id_ubytovanie)
        REFERENCES UBYTOVANIE(id_ubytovanie),

    FOREIGN KEY (id_sadzba)
        REFERENCES SADZOBNIK(id_sadzba)
);

CREATE TABLE POKUTA (
    id_pokuta INTEGER PRIMARY KEY,
    dovod TEXT NOT NULL,
    suma INTEGER NOT NULL
        CHECK (suma > 0),
    datum_udelenia TEXT NOT NULL,
    stav_uhrady TEXT NOT NULL
        DEFAULT 'neuhradena'
        CHECK (stav_uhrady IN (
            'uhradena', 'neuhradena'
        )),
    id_ubytovanie INTEGER NOT NULL,
    id_zamestnanec INTEGER NOT NULL,

    FOREIGN KEY (id_ubytovanie)
        REFERENCES UBYTOVANIE(id_ubytovanie),

    FOREIGN KEY (id_zamestnanec)
        REFERENCES ZAMESTNANEC(id_zamestnanec)
);

-- kontrola prekryvania ubytovania pri INSERT
CREATE TRIGGER trg_ubytovanie_student_insert
BEFORE INSERT ON UBYTOVANIE
FOR EACH ROW
WHEN EXISTS (
    SELECT 1
    FROM UBYTOVANIE
    WHERE id_student = NEW.id_student
      AND NEW.datum_od < datum_do
      AND NEW.datum_do > datum_od
)
BEGIN
    SELECT RAISE(ABORT,
        'Student uz ma ubytovanie v tomto obdobi.');
END;

-- kontrola prekryvania ubytovania pri UPDATE
CREATE TRIGGER trg_ubytovanie_student_update
BEFORE UPDATE ON UBYTOVANIE
FOR EACH ROW
WHEN EXISTS (
    SELECT 1
    FROM UBYTOVANIE
    WHERE id_student = NEW.id_student
      AND id_ubytovanie <> OLD.id_ubytovanie
      AND NEW.datum_od < datum_do
      AND NEW.datum_do > datum_od
)
BEGIN
    SELECT RAISE(ABORT,
        'Student uz ma ubytovanie v tomto obdobi.');
END;

-- kontrola kapacity izby pri INSERT
CREATE TRIGGER trg_kapacita_insert
BEFORE INSERT ON UBYTOVANIE
FOR EACH ROW
WHEN EXISTS (
    SELECT 1
    FROM (
        SELECT NEW.datum_od AS kontrolny_datum

        UNION

        SELECT datum_od
        FROM UBYTOVANIE
        WHERE id_izba = NEW.id_izba
          AND datum_od >= NEW.datum_od
          AND datum_od < NEW.datum_do
    ) AS terminy
    WHERE (
        SELECT COUNT(*)
        FROM UBYTOVANIE AS u
        WHERE u.id_izba = NEW.id_izba
          AND u.datum_od <= terminy.kontrolny_datum
          AND u.datum_do > terminy.kontrolny_datum
    ) >= (
        SELECT k.pocet_lozok
        FROM IZBA AS i
        JOIN KATEGORIA_IZBY AS k
            ON i.id_kategoria = k.id_kategoria
        WHERE i.id_izba = NEW.id_izba
    )
)
BEGIN
    SELECT RAISE(ABORT,
        'Maximalna kapacita izby bola dosiahnuta.');
END;

-- kontrola kapacity izby pri UPDATE
CREATE TRIGGER trg_kapacita_update
BEFORE UPDATE ON UBYTOVANIE
FOR EACH ROW
WHEN EXISTS (
    SELECT 1
    FROM (
        SELECT NEW.datum_od AS kontrolny_datum

        UNION

        SELECT datum_od
        FROM UBYTOVANIE
        WHERE id_izba = NEW.id_izba
          AND id_ubytovanie <> OLD.id_ubytovanie
          AND datum_od >= NEW.datum_od
          AND datum_od < NEW.datum_do
    ) AS terminy
    WHERE (
        SELECT COUNT(*)
        FROM UBYTOVANIE AS u
        WHERE u.id_izba = NEW.id_izba
          AND u.id_ubytovanie <> OLD.id_ubytovanie
          AND u.datum_od <= terminy.kontrolny_datum
          AND u.datum_do > terminy.kontrolny_datum
    ) >= (
        SELECT k.pocet_lozok
        FROM IZBA AS i
        JOIN KATEGORIA_IZBY AS k
            ON i.id_kategoria = k.id_kategoria
        WHERE i.id_izba = NEW.id_izba
    )
)
BEGIN
    SELECT RAISE(ABORT,
        'Maximalna kapacita izby bola dosiahnuta.');
END;

-- kontrola prekryvania sadzieb pri INSERT
CREATE TRIGGER trg_sadzba_insert
BEFORE INSERT ON SADZOBNIK
FOR EACH ROW
WHEN EXISTS (
    SELECT 1
    FROM SADZOBNIK
    WHERE id_kategoria = NEW.id_kategoria
      AND NEW.platnost_od < platnost_do
      AND NEW.platnost_do > platnost_od
)
BEGIN
    SELECT RAISE(ABORT,
        'Obdobia platnosti sadzieb sa prekryvaju.');
END;

-- kontrola prekryvania sadzieb pri UPDATE
CREATE TRIGGER trg_sadzba_update
BEFORE UPDATE ON SADZOBNIK
FOR EACH ROW
WHEN EXISTS (
    SELECT 1
    FROM SADZOBNIK
    WHERE id_kategoria = NEW.id_kategoria
      AND id_sadzba <> OLD.id_sadzba
      AND NEW.platnost_od < platnost_do
      AND NEW.platnost_do > platnost_od
)
BEGIN
    SELECT RAISE(ABORT,
        'Obdobia platnosti sadzieb sa prekryvaju.');
END;

-- kontrola spravnosti sadzby pri INSERT
CREATE TRIGGER trg_platba_insert
BEFORE INSERT ON PLATBA
FOR EACH ROW
WHEN NOT EXISTS (
    SELECT 1
    FROM UBYTOVANIE AS u
    JOIN IZBA AS i
        ON u.id_izba = i.id_izba
    JOIN SADZOBNIK AS s
        ON s.id_kategoria = i.id_kategoria
    WHERE u.id_ubytovanie = NEW.id_ubytovanie
      AND s.id_sadzba = NEW.id_sadzba
      AND NEW.obdobie || '-01' >= s.platnost_od
      AND NEW.obdobie || '-01' < s.platnost_do
      AND date(NEW.obdobie || '-01', '+1 month')
          > u.datum_od
      AND NEW.obdobie || '-01' < u.datum_do
)
BEGIN
    SELECT RAISE(ABORT,
        'Nespravna sadzba alebo obdobie platby.');
END;

-- kontrola spravnosti sadzby pri UPDATE
CREATE TRIGGER trg_platba_update
BEFORE UPDATE ON PLATBA
FOR EACH ROW
WHEN NOT EXISTS (
    SELECT 1
    FROM UBYTOVANIE AS u
    JOIN IZBA AS i
        ON u.id_izba = i.id_izba
    JOIN SADZOBNIK AS s
        ON s.id_kategoria = i.id_kategoria
    WHERE u.id_ubytovanie = NEW.id_ubytovanie
      AND s.id_sadzba = NEW.id_sadzba
      AND NEW.obdobie || '-01' >= s.platnost_od
      AND NEW.obdobie || '-01' < s.platnost_do
      AND date(NEW.obdobie || '-01', '+1 month')
          > u.datum_od
      AND NEW.obdobie || '-01' < u.datum_do
)
BEGIN
    SELECT RAISE(ABORT,
        'Nespravna sadzba alebo obdobie platby.');
END;

-- kontrola zmeny kapacity kategorie
CREATE TRIGGER trg_kategoria_kapacita_update
BEFORE UPDATE OF pocet_lozok ON KATEGORIA_IZBY
FOR EACH ROW
WHEN NEW.pocet_lozok < OLD.pocet_lozok
AND EXISTS (
    SELECT 1
    FROM IZBA AS i
    JOIN UBYTOVANIE AS u
        ON i.id_izba = u.id_izba
    WHERE i.id_kategoria = OLD.id_kategoria
      AND (
          SELECT COUNT(*)
          FROM UBYTOVANIE AS u2
          WHERE u2.id_izba = i.id_izba
            AND u2.datum_od <= u.datum_od
            AND u2.datum_do > u.datum_od
      ) > NEW.pocet_lozok
)
BEGIN
    SELECT RAISE(ABORT,
        'Nie je mozne znizit kapacitu kategorie.');
END;

-- kontrola zmeny kategorie izby
CREATE TRIGGER trg_izba_kategoria_update
BEFORE UPDATE OF id_kategoria ON IZBA
FOR EACH ROW
WHEN NEW.id_kategoria <> OLD.id_kategoria
AND EXISTS (
    SELECT 1
    FROM UBYTOVANIE
    WHERE id_izba = OLD.id_izba
)
BEGIN
    SELECT RAISE(ABORT,
        'Izba s evidovanym ubytovanim nemoze zmenit kategoriu.');
END;

-- ochrana pouzitej sadzby
CREATE TRIGGER trg_sadzba_ochrana_update
BEFORE UPDATE ON SADZOBNIK
FOR EACH ROW
WHEN (
    NEW.mesacna_sadzba <> OLD.mesacna_sadzba
    OR NEW.id_kategoria <> OLD.id_kategoria
    OR NEW.platnost_od <> OLD.platnost_od
    OR NEW.platnost_do <> OLD.platnost_do
)
AND EXISTS (
    SELECT 1
    FROM PLATBA
    WHERE id_sadzba = OLD.id_sadzba
)
BEGIN
    SELECT RAISE(ABORT,
        'Pouzitu sadzbu nie je mozne zmenit.');
END;

-- ochrana ubytovania s platbami
CREATE TRIGGER trg_ubytovanie_ochrana_update
BEFORE UPDATE ON UBYTOVANIE
FOR EACH ROW
WHEN (
    NEW.id_student <> OLD.id_student
    OR NEW.id_izba <> OLD.id_izba
    OR NEW.datum_od <> OLD.datum_od
    OR NEW.datum_do <> OLD.datum_do
)
AND EXISTS (
    SELECT 1
    FROM PLATBA
    WHERE id_ubytovanie = OLD.id_ubytovanie
)
BEGIN
    SELECT RAISE(ABORT,
        'Ubytovanie s evidovanymi platbami nie je mozne zmenit.');
END;

-- kontrola formatu datumov ubytovania
CREATE TRIGGER trg_ubytovanie_datum_insert
BEFORE INSERT ON UBYTOVANIE
FOR EACH ROW
WHEN date(NEW.datum_od, '+0 days') IS NOT NEW.datum_od
  OR date(NEW.datum_do, '+0 days') IS NOT NEW.datum_do
BEGIN
    SELECT RAISE(ABORT,
        'Nespravny format datumu ubytovania.');
END;

CREATE TRIGGER trg_ubytovanie_datum_update
BEFORE UPDATE ON UBYTOVANIE
FOR EACH ROW
WHEN date(NEW.datum_od, '+0 days') IS NOT NEW.datum_od
  OR date(NEW.datum_do, '+0 days') IS NOT NEW.datum_do
BEGIN
    SELECT RAISE(ABORT,
        'Nespravny format datumu ubytovania.');
END;

-- kontrola udajov sadzobnika
CREATE TRIGGER trg_sadzba_format_insert
BEFORE INSERT ON SADZOBNIK
FOR EACH ROW
WHEN date(NEW.platnost_od, '+0 days') IS NOT NEW.platnost_od
  OR date(NEW.platnost_do, '+0 days') IS NOT NEW.platnost_do
  OR typeof(NEW.mesacna_sadzba) <> 'integer'
BEGIN
    SELECT RAISE(ABORT,
        'Nespravny datum alebo hodnota sadzby.');
END;

CREATE TRIGGER trg_sadzba_format_update
BEFORE UPDATE ON SADZOBNIK
FOR EACH ROW
WHEN date(NEW.platnost_od, '+0 days') IS NOT NEW.platnost_od
  OR date(NEW.platnost_do, '+0 days') IS NOT NEW.platnost_do
  OR typeof(NEW.mesacna_sadzba) <> 'integer'
BEGIN
    SELECT RAISE(ABORT,
        'Nespravny datum alebo hodnota sadzby.');
END;

-- kontrola formatu platby
CREATE TRIGGER trg_platba_format_insert
BEFORE INSERT ON PLATBA
FOR EACH ROW
WHEN date(NEW.datum_platby, '+0 days') IS NOT NEW.datum_platby
  OR strftime('%Y-%m', NEW.obdobie || '-01')
     IS NOT NEW.obdobie
  OR typeof(NEW.suma) <> 'integer'
BEGIN
    SELECT RAISE(ABORT,
        'Nespravny format udajov platby.');
END;

CREATE TRIGGER trg_platba_format_update
BEFORE UPDATE ON PLATBA
FOR EACH ROW
WHEN date(NEW.datum_platby, '+0 days') IS NOT NEW.datum_platby
  OR strftime('%Y-%m', NEW.obdobie || '-01')
     IS NOT NEW.obdobie
  OR typeof(NEW.suma) <> 'integer'
BEGIN
    SELECT RAISE(ABORT,
        'Nespravny format udajov platby.');
END;

-- kontrola formatu pokuty
CREATE TRIGGER trg_pokuta_format_insert
BEFORE INSERT ON POKUTA
FOR EACH ROW
WHEN date(NEW.datum_udelenia, '+0 days')
     IS NOT NEW.datum_udelenia
  OR typeof(NEW.suma) <> 'integer'
BEGIN
    SELECT RAISE(ABORT,
        'Nespravny datum alebo suma pokuty.');
END;

CREATE TRIGGER trg_pokuta_format_update
BEFORE UPDATE ON POKUTA
FOR EACH ROW
WHEN date(NEW.datum_udelenia, '+0 days')
     IS NOT NEW.datum_udelenia
  OR typeof(NEW.suma) <> 'integer'
BEGIN
    SELECT RAISE(ABORT,
        'Nespravny datum alebo suma pokuty.');
END;

-- kontrola celociselnej kapacity
CREATE TRIGGER trg_kategoria_format_insert
BEFORE INSERT ON KATEGORIA_IZBY
FOR EACH ROW
WHEN typeof(NEW.pocet_lozok) <> 'integer'
BEGIN
    SELECT RAISE(ABORT,
        'Pocet lozok musi byt cele cislo.');
END;

CREATE TRIGGER trg_kategoria_format_update
BEFORE UPDATE ON KATEGORIA_IZBY
FOR EACH ROW
WHEN typeof(NEW.pocet_lozok) <> 'integer'
BEGIN
    SELECT RAISE(ABORT,
        'Pocet lozok musi byt cele cislo.');
END;

-- Kontrola celociselneho poschodia
CREATE TRIGGER trg_izba_format_insert
BEFORE INSERT ON IZBA
FOR EACH ROW
WHEN typeof(NEW.poschodie) <> 'integer'
BEGIN
    SELECT RAISE(ABORT,
        'Poschodie musi byt cele cislo.');
END;

CREATE TRIGGER trg_izba_format_update
BEFORE UPDATE ON IZBA
FOR EACH ROW
WHEN typeof(NEW.poschodie) <> 'integer'
BEGIN
    SELECT RAISE(ABORT,
        'Poschodie musi byt cele cislo.');
END;


-- 1. STUDENT

INSERT INTO STUDENT
(id_student, meno, priezvisko, email, telefon)
VALUES
(1, 'Anna', 'Nováková', 'anna.novakova@example.com', '+421900000001'),
(2, 'Peter', 'Kováč', 'peter.kovac@example.com', '+421900000002'),
(3, 'Lucia', 'Horváthová', 'lucia.horvathova@example.com', NULL),
(4, 'Martin', 'Varga', 'martin.varga@example.com', '+421900000004'),
(5, 'Eva', 'Balážová', 'eva.balazova@example.com', NULL),
(6, 'Tomáš', 'Molnár', 'tomas.molnar@example.com', '+421900000006');


-- 2. KATEGORIA_IZBY

INSERT INTO KATEGORIA_IZBY
(id_kategoria, nazov, pocet_lozok, vybavenie)
VALUES
(1, 'Jednolôžková', 1, 'Vlastná kúpeľňa, Wi-Fi'),
(2, 'Dvojlôžková', 2, 'Spoločná kúpeľňa, Wi-Fi'),
(3, 'Trojlôžková', 3, 'Spoločná kúpeľňa, Wi-Fi'),
(4, 'Dvojlôžková Premium', 2, 'Vlastná kúpeľňa, chladnička, Wi-Fi');


-- 3. ZAMESTNANEC

INSERT INTO ZAMESTNANEC
(id_zamestnanec, meno, priezvisko, funkcia, email, telefon)
VALUES
(1, 'Jana', 'Malá', 'Správca internátu', 'jana.mala@example.com', '+421900000011'),
(2, 'Michal', 'Král', 'Údržbár', 'michal.kral@example.com', '+421900000012'),
(3, 'Zuzana', 'Bieliková', 'Ubytovacia referentka', 'zuzana.bielikova@example.com', NULL);


-- 4. IZBA

INSERT INTO IZBA
(id_izba, cislo_izby, poschodie, id_kategoria)
VALUES
(1, '101', 1, 2),
(2, '102', 1, 3),
(3, '103', 1, 1),
(4, '201', 2, 4),
(5, '202', 2, 2),
(6, '203', 2, 1);


-- 5. SADZOBNIK

INSERT INTO SADZOBNIK
(id_sadzba, mesacna_sadzba, platnost_od, platnost_do, id_kategoria)
VALUES
(1, 18000, '2026-09-01', '2027-09-01', 1),
(2, 12000, '2026-09-01', '2027-09-01', 2),
(3,  9000, '2026-09-01', '2027-09-01', 3),
(4, 16000, '2026-09-01', '2027-09-01', 4),
(5, 10000, '2025-09-01', '2026-09-01', 2);


-- 6. UBYTOVANIE

INSERT INTO UBYTOVANIE
(id_ubytovanie, cislo_zmluvy, datum_od, datum_do, id_student, id_izba)
VALUES
(1, 'ZML-2026-001', '2026-09-01', '2027-07-01', 1, 1),
(2, 'ZML-2026-002', '2026-09-01', '2027-07-01', 2, 1),
(3, 'ZML-2026-003', '2026-09-01', '2027-07-01', 3, 2),
(4, 'ZML-2026-004', '2026-09-01', '2027-07-01', 4, 3),
(5, 'ZML-2026-005', '2026-09-01', '2027-07-01', 5, 4),
(6, 'ZML-2026-006', '2026-10-01', '2027-07-01', 6, 2);


-- 7. ZAMESTNANEC_IZBA

INSERT INTO ZAMESTNANEC_IZBA
(id_zamestnanec, id_izba)
VALUES
(1, 1),
(1, 2),
(1, 3),
(2, 1),
(2, 4),
(3, 5),
(3, 6);


-- 8. PLATBA

INSERT INTO PLATBA
(id_platba, suma, datum_platby, obdobie, id_ubytovanie, id_sadzba)
VALUES
(1, 12000, '2026-09-03', '2026-09', 1, 2),
(2, 12000, '2026-10-03', '2026-10', 1, 2),
(3, 12000, '2026-09-05', '2026-09', 2, 2),
(4,  9000, '2026-09-04', '2026-09', 3, 3),
(5, 18000, '2026-09-02', '2026-09', 4, 1),
(6, 16000, '2026-09-06', '2026-09', 5, 4),
(7,  9000, '2026-10-05', '2026-10', 6, 3),
(8,  6000, '2026-11-05', '2026-11', 1, 2);


-- 9. POKUTA

INSERT INTO POKUTA
(id_pokuta, dovod, suma, datum_udelenia, stav_uhrady, id_ubytovanie, id_zamestnanec)
VALUES
(1, 'Porušenie nočného pokoja', 1500, '2026-10-12', 'uhradena', 2, 1),
(2, 'Poškodenie vybavenia izby', 3500, '2026-11-03', 'neuhradena', 3, 2),
(3, 'Porušenie ubytovacieho poriadku', 2000, '2026-11-15', 'neuhradena', 5, 1),
(4, 'Strata kľúča od izby', 1000, '2026-12-01', 'uhradena', 4, 1);