/* ============================================================================
   PROJEKT: Ingenieurgeologische & Räumliche Risikoanalyse von Gebäudebeständen
            im Einflussbereich unterirdischer Stadtbahntrassen (Stadt Köln)
   DATEI:   01_stadt_koeln_georisiko_model.sql
   AUTOR:   Ibrahim Halil Sertkaya (B.Sc. Geological Engineering – ZAB-Zeugnisbewertung | GIS & PostGIS)
   CRS:     EPSG:25832 (ETRS89 / UTM Zone 32N)
   DATEN:   Geobasis NRW (ALKIS Vereinfacht & ATKIS Basis-DLM INSPIRE)
   NORMEN:  DIN 4123 (Ausschachtungen, Gründungen und Unterfangungen im Bereich
            bestehender Gebäude) & DSGVO-konforme Geobasisdatenverarbeitung
   ============================================================================ */

-- 1. SCHEMA & POSTGIS-ERWEITERUNG INITIALISIEREN
CREATE SCHEMA IF NOT EXISTS stadt_koeln_gis;
CREATE EXTENSION IF NOT EXISTS postgis;

-- 2. TOPOLOGISCHE EXTRAKTION DER UNTERIRDISCHEN STADTBAHNTRASSEN (EPSG:25832)
-- Bereinigte Erfassung der Kölner Innenstadttunnel aus Geobasis NRW ATKIS RailwayLink
DROP TABLE IF EXISTS stadt_koeln_gis.stadtbahn_tunnel_trasse CASCADE;

CREATE TABLE stadt_koeln_gis.stadtbahn_tunnel_trasse AS
WITH korridor_geometrie AS (
    SELECT ST_Buffer(
        ST_GeomFromText(
            'MULTILINESTRING(
                (356225 5645520, 356115 5645265, 355920 5644965, 355625 5644650, 355180 5644535),
                (355180 5644535, 355195 5645015),
                (356055 5643310, 356015 5643750)
            )',
            25832
        ),
        55.0
    ) AS maske_geom
),
gefilterte_links AS (
    SELECT DISTINCT
        b.fid,
        b.id::text AS railway_id,
        b.inspireid_identifier_localid::text AS local_id,
        ST_Multi(
            ST_CollectionExtract(
                ST_Intersection(
                    ST_MakeValid(ST_Force2D(ST_Transform(b.geom, 25832))),
                    m.maske_geom
                ),
                2
            )
        )::geometry(MultiLineString, 25832) AS geom
    FROM stadt_koeln_gis.roh_bahnstrecke b
    CROSS JOIN korridor_geometrie m
    WHERE ST_Intersects(ST_Transform(b.geom, 25832), m.maske_geom)
      -- Ausschluss der oberirdischen DB-Fernbahngleise und der Hohenzollernbrücke
      AND NOT ST_Intersects(
          ST_Transform(b.geom, 25832),
          ST_MakeEnvelope(356275, 5645230, 357600, 5645650, 25832)
      )
)
SELECT
    ROW_NUMBER() OVER (ORDER BY local_id) AS tunnel_id,
    railway_id,
    local_id,
    'underground (Stadtbahn-Tunnel Köln)'::text AS lage_status,
    ROUND(ST_Length(geom)::numeric, 2) AS laenge_m,
    geom
FROM gefilterte_links
WHERE NOT ST_IsEmpty(geom) AND ST_Length(geom) > 3.0;

ALTER TABLE stadt_koeln_gis.stadtbahn_tunnel_trasse ADD PRIMARY KEY (tunnel_id);
CREATE INDEX idx_stadtbahn_tunnel_geom ON stadt_koeln_gis.stadtbahn_tunnel_trasse USING GIST (geom);

-- 3. GEOREFERENZIERTE POSITIONIERUNG DER UNTERIRDISCHEN HALTESTELLEN
-- Kalibrierte ETRS89 / UTM Zone 32N (EPSG:25832) Stationsmittelpunkte der KVB-U-Bahnhöfe
-- mit exaktem topologischem Snapping (ST_ClosestPoint) auf die bereinigte Tunnelachse
DROP TABLE IF EXISTS stadt_koeln_gis.stadtbahn_haltestellen CASCADE;

CREATE TABLE stadt_koeln_gis.stadtbahn_haltestellen AS
WITH kalibrierte_stationen AS (
    SELECT
        haltestelle_id,
        haltestelle_name,
        linie_korridor,
        ST_SetSRID(ST_MakePoint(easting, northing), 25832) AS soll_geom
    FROM (VALUES
        (1, 'Breslauer Platz / Hbf', 'Nord-Süd Stadtbahn',    356225.0, 5645520.0),
        (2, 'Dom / Hbf',             'Nord-Süd / Innenstadt', 356115.0, 5645265.0),
        (3, 'Appellhofplatz',        'Innenstadttunnel',      355920.0, 5644965.0),
        (4, 'Neumarkt',              'Innenstadttunnel',      355625.0, 5644650.0),
        (5, 'Rudolfplatz',           'Innenstadt / Ringe',    355180.0, 5644535.0),
        (6, 'Friesenplatz',          'Ringe-Tunnel',          355195.0, 5645015.0),
        (7, 'Chlodwigplatz',         'Nord-Süd Stadtbahn',    356055.0, 5643310.0)
    ) AS v(haltestelle_id, haltestelle_name, linie_korridor, easting, northing)
),
trasse_union AS (
    SELECT ST_Union(geom) AS geom FROM stadt_koeln_gis.stadtbahn_tunnel_trasse
)
SELECT
    s.haltestelle_id,
    s.haltestelle_name,
    s.linie_korridor,
    ST_ClosestPoint(t.geom, s.soll_geom)::geometry(Point, 25832) AS geom
FROM kalibrierte_stationen s
CROSS JOIN trasse_union t;

ALTER TABLE stadt_koeln_gis.stadtbahn_haltestellen ADD PRIMARY KEY (haltestelle_id);
CREATE INDEX idx_haltestellen_geom ON stadt_koeln_gis.stadtbahn_haltestellen USING GIST (geom);

-- 4. GEOTECHNISCHE EINFLUSSZONEN NACH DIN 4123 / SETZUNGSMULDEN-MODELL
-- Zone I   (0 – 15 m):  Direktes Setzungsrisiko / Permanentes geodätisches Monitoring
-- Zone II  (15 – 30 m): Erweiterter Einflussbereich / Beweissicherung & Rissprotokoll
-- Zone III (30 – 50 m): Äußere Monitoringzone / Periodische Kontrolle
DROP TABLE IF EXISTS stadt_koeln_gis.geotechnische_einflusszonen CASCADE;

CREATE TABLE stadt_koeln_gis.geotechnische_einflusszonen AS
WITH vereinigte_trasse AS (
    SELECT ST_Union(geom) AS geom
    FROM stadt_koeln_gis.stadtbahn_tunnel_trasse
)
SELECT
    1 AS zone_rang,
    'Zone I (0–15 m)' AS zone_name,
    'Direktes Setzungsrisiko – Permanentes geodätisches Monitoring' AS handlungsempfehlung,
    ST_Multi(ST_Buffer(geom, 15.0))::geometry(MultiPolygon, 25832) AS geom
FROM vereinigte_trasse
UNION ALL
SELECT
    2 AS zone_rang,
    'Zone II (15–30 m)' AS zone_name,
    'Erweiterter Einflussbereich – Beweissicherung & Rissprotokoll' AS handlungsempfehlung,
    ST_Multi(ST_Difference(ST_Buffer(geom, 30.0), ST_Buffer(geom, 15.0)))::geometry(MultiPolygon, 25832) AS geom
FROM vereinigte_trasse
UNION ALL
SELECT
    3 AS zone_rang,
    'Zone III (30–50 m)' AS zone_name,
    'Äußere Monitoringzone – Periodische Kontrolle' AS handlungsempfehlung,
    ST_Multi(ST_Difference(ST_Buffer(geom, 50.0), ST_Buffer(geom, 30.0)))::geometry(MultiPolygon, 25832) AS geom
FROM vereinigte_trasse;

ALTER TABLE stadt_koeln_gis.geotechnische_einflusszonen ADD PRIMARY KEY (zone_rang);
CREATE INDEX idx_einflusszonen_geom ON stadt_koeln_gis.geotechnische_einflusszonen USING GIST (geom);

-- 5. ALKIS-GEBÄUDEBESTAND STANDARDISIEREN & GEOTECHNISCHE RISIKOBEWERTUNG
-- Berechnung des exakten Minimalabstands (ST_Distance), der Grundfläche (m²)
-- sowie der Gebäudesensibilität (Faktor 1.50 für Denkmalschutz, Schulen, Krankenhäuser, Öffentliche Gebäude)
DROP TABLE IF EXISTS stadt_koeln_gis.gebaeude_georisiko_analyse CASCADE;

CREATE TABLE stadt_koeln_gis.gebaeude_georisiko_analyse AS
WITH bereinigte_gebaeude AS (
    SELECT
        fid,
        identifier::text AS alkis_id,
        COALESCE(NULLIF(TRIM(funktion::text), ''), 'Sonstiges Gebäude') AS gebaeude_funktion,
        COALESCE(NULLIF(TRIM(gebnutzbez::text), ''), 'Keine Angabe') AS nutzungsbezeichnung,
        NULLIF(TRIM(name::text), '') AS gebaeude_name,
        anzahlgs AS geschosszahl,
        ST_Multi(ST_MakeValid(ST_Force2D(ST_Transform(geom, 25832))))::geometry(MultiPolygon, 25832) AS geom
    FROM stadt_koeln_gis.roh_alkis_gebaeude
    WHERE geom IS NOT NULL
),
vereinigte_trasse AS (
    SELECT ST_Union(geom) AS geom
    FROM stadt_koeln_gis.stadtbahn_tunnel_trasse
),
abstand_berechnung AS (
    SELECT
        g.fid,
        g.alkis_id,
        g.gebaeude_funktion,
        g.nutzungsbezeichnung,
        g.gebaeude_name,
        g.geschosszahl,
        ROUND(ST_Area(g.geom)::numeric, 2) AS grundflaeche_m2,
        ROUND(ST_Distance(g.geom, t.geom)::numeric, 2) AS tunnel_abstand_m,
        g.geom
    FROM bereinigte_gebaeude g
    CROSS JOIN vereinigte_trasse t
    WHERE ST_DWithin(g.geom, t.geom, 50.0)
)
SELECT
    ROW_NUMBER() OVER (ORDER BY tunnel_abstand_m ASC) AS analyse_id,
    alkis_id,
    gebaeude_funktion,
    nutzungsbezeichnung,
    gebaeude_name,
    geschosszahl,
    grundflaeche_m2,
    tunnel_abstand_m,
    CASE
        WHEN tunnel_abstand_m <= 15.0 THEN 'Zone I (0–15 m)'
        WHEN tunnel_abstand_m <= 30.0 THEN 'Zone II (15–30 m)'
        ELSE 'Zone III (30–50 m)'
    END AS risiko_zone,
    CASE
        WHEN gebaeude_funktion ~* '(Denkmal|Kirche|Museum|Schule|Hochschule|Krankenhaus|Rathaus|Verwaltung|Öffentlich|Kultur)'
          OR nutzungsbezeichnung ~* '(Denkmal|Kirche|Museum|Schule|Hochschule|Krankenhaus|Rathaus|Verwaltung|Öffentlich|Kultur)'
        THEN 1.50
        ELSE 1.00
    END AS sensibilitaet_faktor,
    ROUND((
        (CASE
            WHEN tunnel_abstand_m <= 15.0 THEN 100.0
            WHEN tunnel_abstand_m <= 30.0 THEN 65.0
            ELSE 35.0
        END) *
        (CASE
            WHEN gebaeude_funktion ~* '(Denkmal|Kirche|Museum|Schule|Hochschule|Krankenhaus|Rathaus|Verwaltung|Öffentlich|Kultur)'
              OR nutzungsbezeichnung ~* '(Denkmal|Kirche|Museum|Schule|Hochschule|Krankenhaus|Rathaus|Verwaltung|Öffentlich|Kultur)'
            THEN 1.50
            ELSE 1.00
        END)
    )::numeric, 1) AS risiko_index,
    CASE
        WHEN tunnel_abstand_m <= 15.0 AND (
            gebaeude_funktion ~* '(Denkmal|Kirche|Museum|Schule|Hochschule|Krankenhaus|Rathaus|Verwaltung|Öffentlich|Kultur)'
            OR nutzungsbezeichnung ~* '(Denkmal|Kirche|Museum|Schule|Hochschule|Krankenhaus|Rathaus|Verwaltung|Öffentlich|Kultur)'
        ) THEN 'SOFORTMASSNAHME: Permanentes geodätisches Monitoring & Setzungsmessung (Sensibles Objekt)'
        WHEN tunnel_abstand_m <= 15.0 THEN 'PRIORITÄT 1: Permanentes geodätisches Monitoring & Beweissicherung'
        WHEN tunnel_abstand_m <= 30.0 THEN 'PRIORITÄT 2: Gebäudebeweissicherung & Rissprotokoll vor Vortrieb'
        ELSE 'PRIORITÄT 3: Periodische Kontrollmessung (Monitoringzone)'
    END AS handlungsempfehlung,
    geom
FROM abstand_berechnung;

ALTER TABLE stadt_koeln_gis.gebaeude_georisiko_analyse ADD PRIMARY KEY (analyse_id);
CREATE INDEX idx_gebaeude_georisiko_geom ON stadt_koeln_gis.gebaeude_georisiko_analyse USING GIST (geom);

-- 6. STATISTISCHE AUSWERTUNGSTABELLE (DELIVERABLE 2)
SELECT
    risiko_zone AS "Geotechnische Einflusszone",
    COUNT(*) AS "Anzahl Gebäude",
    SUM(CASE WHEN sensibilitaet_faktor > 1.0 THEN 1 ELSE 0 END) AS "Sensible Objekte (Faktor 1.50)",
    ROUND(SUM(grundflaeche_m2)::numeric, 2) AS "Gesamtgrundfläche (m²)",
    ROUND(AVG(tunnel_abstand_m)::numeric, 2) AS "Mittlerer Tunnelabstand (m)",
    ROUND(MAX(risiko_index)::numeric, 1) AS "Max. Risiko-Index"
FROM stadt_koeln_gis.gebaeude_georisiko_analyse
GROUP BY risiko_zone
ORDER BY MIN(tunnel_abstand_m);