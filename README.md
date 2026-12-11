# Stadt Köln · Ingenieurgeologische & Räumliche Risikoanalyse von Gebäudebeständen im Einflussbereich unterirdischer Stadtbahntrassen (DIN 4123)

[![KBS](https://img.shields.io/badge/KBS-EPSG%3A25832%20(ETRS89%20%2F%20UTM%2032N)-0B3C5D)](https://epsg.io/25832)
[![PostGIS](https://img.shields.io/badge/PostgreSQL%2016-PostGIS%203.5-336791)](https://postgis.net/)
[![QGIS](https://img.shields.io/badge/QGIS-3.44%20LTS-589632)](https://qgis.org/)
[![DSGVO](https://img.shields.io/badge/DSGVO%20%2F%20BDSG-Konform%20(Open%20Data)-15803D)](https://www.opengeodata.nrw.de/)
[![Live Web-GIS](https://img.shields.io/badge/GitHub%20Pages-Live%20Web--GIS-DC2626)](https://halilsertkaya.github.io/koeln-stadtbahn-georisiko-alkis/)

> ⚠️ **Fachlicher & Rechtlicher Hinweis (DSGVO / BDSG / IngG NRW):**  
> Diese Arbeit ist eine unabhängige GIS- und Datenanalyse-Portfoliostudie auf Basis amtlicher Open-Data-Geobasisdaten (**Geobasis NRW – Datenlizenz Deutschland – Zero – Version 2.0**). Es werden keinerlei personenbezogene Eigentümer-, Bewohner- oder Grundbuchdaten verarbeitet (**Art. 4 Nr. 1, Art. 5 Abs. 1 lit. c DSGVO**). Die räumliche Zonierung nach **DIN 4123** dient ausschließlich der methodischen Demonstration und ersetzt kein objektbezogenes Baugrundgutachten oder keinen statischen Standsicherheitsnachweis.

---

## 🇩🇪 Deutsch · Projektübersicht & Methodik

### 1. Zielsetzung
Dieses GIS- und räumliche Datenanalyse-Projekt untersucht den amtlichen **ALKIS-Gebäudebestand** im geotechnischen Einflussbereich der unterirdischen Kölner Stadtbahntrassen (**Nord-Süd Stadtbahn**, **Innenstadttunnel** und **Ringe-Tunnel**). Die Modellierung erfolgt im amtlichen Koordinatenbezugssystem **ETRS89 / UTM Zone 32N (`EPSG:25832`)** in Anlehnung an **DIN 4123** (*Ausschachtungen, Gründungen und Unterfangungen im Bereich bestehender Gebäude*).

### 2. Datengrundlagen & Lizenzkonformität (Geobasis NRW)
* **ALKIS Vereinfacht (`ave:GebaeudeBauwerk`):** Amtliche Gebäudepolygone, Gebäudefunktionen und Geschossanzahlen der Stadt Köln (*Bezirksregierung Köln / Geobasis NRW*, Lizenz: `dl-de/zero-2-0`).
* **ATKIS Basis-DLM INSPIRE (`tn-ra:RailwayLink`):** Topologisch bereinigte unterirdische Tunnelachsen (unter Ausschluss oberirdischer DB-Fernbahngleise und Brückenrampen).
* **Kalibrierte KVB-Haltestellen:** 7 unterirdische Stationen (*Breslauer Platz / Hbf, Dom / Hbf, Appellhofplatz, Neumarkt, Rudolfplatz, Friesenplatz, Chlodwigplatz*), mittels `ST_ClosestPoint` exakt auf die Tunnelachse gesnappt.

### 3. Ergebnisse der PostGIS-Risikomodellierung (`sql/01_stadt_koeln_georisiko_modell.sql`)

| Geotechnische Einflusszone (DIN 4123) | Abstand zur Tunnelachse | Anzahl ALKIS-Gebäude | Sensible Objekte (`Faktor 1,50`) | Handlungsempfehlung |
| :--- | :---: | :---: | :---: | :--- |
| **Zone I (Kernzone)** | `0 – 15 m` | **78** | **2** | Permanentes geodätisches Monitoring & Setzungsmessung |
| **Zone II (Übergangszone)** | `15 – 30 m` | **179** | **2** | Gebäudebeweissicherung & Rissprotokoll vor Vortrieb |
| **Zone III (Monitoringzone)** | `30 – 50 m` | **261** | **2** | Periodische Kontrollmessung |
| **Gesamtbestand** | **`0 – 50 m`** | **518** | **6** | Vollständige geotechnische Bestandserfassung |

### 4. Kartographische Planunterlagen (A3 Querformat · 300 DPI)
*(Klicken Sie auf eine Planvorschau, um das hochauflösende 300-DPI-Original in einem neuen Tab zu öffnen)*

| Übersichtskarte (Maßstab 1:10.000) | Detailplan 1: Dom/Hbf – Appellhofplatz (1:3.500) |
| :---: | :---: |
| [![Übersichtskarte Gesamtkorridor](docs/thumbs/01_koeln_georisiko_uebersicht.png)](docs/01_koeln_georisiko_uebersicht.png) | [![Detailplan 1: Dom/Hbf – Appellhofplatz](docs/thumbs/02_detail_dom_appellhofplatz.png)](docs/02_detail_dom_appellhofplatz.png) |
| **01 · Gesamtkorridor Stadt Köln** ([300 DPI Original](docs/01_koeln_georisiko_uebersicht.png)) | **02 · Nord-Süd / Innenstadt** ([300 DPI Original](docs/02_detail_dom_appellhofplatz.png)) |

| Detailplan 2: Ringe-Tunnel (1:3.500) | Detailplan 3: Südabschnitt Chlodwigplatz (1:3.500) |
| :---: | :---: |
| [![Detailplan 2: Ringe-Tunnel](docs/thumbs/03_detail_friesenplatz_rudolfplatz.png)](docs/03_detail_friesenplatz_rudolfplatz.png) | [![Detailplan 3: Südabschnitt Chlodwigplatz](docs/thumbs/04_detail_chlodwigplatz.png)](docs/04_detail_chlodwigplatz.png) |
| **03 · Friesenplatz – Rudolfplatz** ([300 DPI Original](docs/03_detail_friesenplatz_rudolfplatz.png)) | **04 · Südabschnitt Chlodwigplatz** ([300 DPI Original](docs/04_detail_chlodwigplatz.png)) |

| Detailplan 4: Innenstadttunnel Neumarkt (1:3.500) |
| :---: |
| [![Detailplan 4: Innenstadttunnel Neumarkt](docs/thumbs/05_detail_neumarkt.png)](docs/05_detail_neumarkt.png) |
| **05 · Zentraler Knoten Neumarkt** ([300 DPI Original](docs/05_detail_neumarkt.png)) |
---

## 🇬🇧 English · Project Summary & Spatial Workflow

This spatial SQL and engineering geology portfolio project evaluates **518 official ALKIS buildings** within a `0–50 m` geotechnical settlement influence corridor along Cologne's underground Stadtbahn tunnels (`EPSG:25832`). Built strictly on open government datasets (**Geobasis NRW**, *Datenlizenz Deutschland – Zero – Version 2.0*) with zero personal or ownership data (**GDPR / DSGVO compliant**), the **PostgreSQL 16 / PostGIS 3.5** model (`ST_Buffer`, `ST_Difference`, `ST_Distance`, `ST_DWithin`, `ST_ClosestPoint`) classifies structures into three **DIN 4123** zones (**Zone I:** 78 buildings, **Zone II:** 179 buildings, **Zone III:** 261 buildings) weighted by structural sensitivity (`1.50x` multiplier).

* **Interactive Web-GIS:** [Live Map (EPSG:25832 & WGS84)](https://halilsertkaya.github.io/koeln-stadtbahn-georisiko-alkis/)
* **PostGIS Script:** [`sql/01_stadt_koeln_georisiko_modell.sql`](sql/01_stadt_koeln_georisiko_modell.sql)

---

## 🇹🇷 Türkçe · Proje Özeti ve Mühendislik Metodolojisi

Bu mekansal SQL ve mühendislik jeolojisi projesi, Köln şehir merkezindeki yeraltı metro tünelleri (**Nord-Süd Stadtbahn**, **Innenstadttunnel**, **Ringe-Tunnel**) çevresinde **DIN 4123** standardına göre `0–50 m` geoteknik etki kuşağında yer alan **518 resmi ALKIS yapısının** oturma ve yapısal hassasiyet riskini analiz eder. Tamamı **Geobasis NRW** açık veri lisansı (`dl-de/zero-2-0`) ile **DSGVO / BDSG** veri gizliliği kurallarına uygun olarak kişisel veri içermeden **PostgreSQL 16 / PostGIS 3.5** üzerinde modellenmiş, **QGIS 3.44** ile 1 adet `1:10.000` genel bakış ve 4 adet `1:3.500` kritik bölge detay paftası (`300 dpi`) üretilmiştir.

---

### Bearbeiter / Autor
**Ibrahim Halil Sertkaya** · B.Sc. Geological Engineering (ZAB-Zeugnisbewertung)
[GitHub](https://github.com/halilsertkaya) · [LinkedIn](https://linkedin.com/in/halilsertkaya)