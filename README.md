# Where do people leaving Munich go, is anyone building there, and do they still work in Munich?

A short open-data project on Munich and the districts around it, 2020 to 2025. Everything needed to reproduce the figure and the numbers is in this repository: run `Rscript analysis.R` from the repository root.

![Two maps of Oberbayern: net moves from Munich and building permits per 1,000 residents, 2022 to 2025](output/figure_map.png)

## Answer
In four of the eight districts around Munich, households moving out of the city alone would take more than two thirds of the new homes completed each year. In Fürstenfeldbruck they would take more than all of them.

| District (Region 14) | Net movers from Munich per year | As households (census size) | Dwellings completed per year | Share of completions | Share of permits |
|---|---|---|---|---|---|
| Fürstenfeldbruck | 1,720 | 782 | 660 | 118% | 123% |
| Starnberg | 788 | 358 | 454 | 79% | 61% |
| Ebersberg | 718 | 312 | 428 | 73% | 58% |
| München (Landkreis) | 2,218 | 1,008 | 1,478 | 68% | 62% |
| Dachau | 585 | 266 | 530 | 50% | 38% |
| Landsberg am Lech | 385 | 175 | 701 | 25% | 28% |
| Erding | 264 | 115 | 701 | 16% | 13% |
| Freising | 233 | 106 | 745 | 14% | 14% |
| All eight | 6,910 | 3,122 | 5,698 | 55% | 49% |

Yearly averages, 2022 to 2025. Net movers = moves from Munich to the district minus moves from the district to Munich. Households = net movers divided by the district's average household size (Zensus 2022). With 2.5 persons per household instead, Fürstenfeldbruck stays above 100% (104% of completions, 108% of permits).

What this does not show: Munich's movers are only one source of demand (people also arrive from abroad, from the rest of Germany and from new local households), so the shares are a lower bound on the pressure, not a full demand estimate. The census household size describes everyone already living in a district; movers from Munich may live in larger households, which would lower the shares somewhat. The census rounds household size to one decimal, so treat the shares as approximate. No causal claim is made.

## Question
Where do people leaving Munich go, is anyone building there, and do they still work in Munich?

## Scope
- Area: all districts of Oberbayern. The city of Munich is shown in grey on both maps, for orientation; its own figures are in the tables.
- Years: 2020 to 2025 (main period 2022 to 2025, after the 2022 rate turn; 2020 to 2021 as the low-rate baseline, with a COVID caveat).
- Figure: two maps side by side. Left: net moves from Munich per 1,000 residents per year. Right: dwellings approved for construction (building permits) per 1,000 residents per year.

## Definitions
- Permits: approved dwellings, all construction measures (new buildings plus measures on existing buildings), in residential and non-residential buildings. Same definition as the earlier post on Bavarian permits. Measures on existing buildings can be negative (conversions that reduce dwellings).
- Migration: moves with main residence (Hauptwohnsitz) between the city of Munich and each district, as recorded by the city's registration office. Net gain for a district = moves from Munich to the district minus moves from the district to Munich.
- "Unknown" destinations: moves whose origin or destination the register does not know (probably mostly removals from the register, but the source does not say). They do not appear in the district tables, so they cannot distort district flows, but they are large in the city totals and are reported separately (table jt..147).
- Commuters: employees subject to social insurance living in the district and working in Munich, 30 June, rounded to tens.

## Data
| File | Content | Source | URL | Downloaded |
|---|---|---|---|---|
| data/commuters_into_munich_2025.csv | In-commuters to Munich by home district, 30.06.2025 | Bundesagentur für Arbeit via Statistisches Amt München, Statistisches Jahrbuch 2026, Tab. 605 | https://stadt.muenchen.de/dam/jcr:6863d0d2-0b86-41d1-ad4e-98951675b5c7/jt260605.pdf | 2026-12-20 |
| data/oberbayern_districts.gpkg and data/population_oberbayern_2025-12-31.csv | District boundaries (Oberbayern only, cut from layer VG250_KRS, land areas GF = 4) and official population, 31.12.2025 | BKG, Verwaltungsgebiete 1:250 000 mit Einwohnerzahlen (VG250-EW), Stand 31.12.2025, GK3, Shape, Ebenen; population © Destatis 2026 | https://gdz.bkg.bund.de (Open Data, Verwaltungsgebiete) | 2026-12-20 |
| data/migration_munich_oberbayern_2020_2025.csv | Moves between the city of Munich and each Oberbayern district, 2020 to 2025 | Statistisches Amt München (source: LH München, Kreisverwaltungsreferat): Jahrbuch chapters "Bevölkerung" jaz_2021 (2020 to 2021), jaz_2022 (2021 to 2022), jaz_2024 (2023 to 2024); Statistisches Jahrbuch 2026, Tab. 146 (2024 to 2025) | https://lhm.muenchen.swm.de/dam/jcr:9df2f110-1555-4cdf-b18c-253ff259274d/jaz_2021_bevoelkerung.pdf ; https://lhm.muenchen.swm.de/dam/jcr:4f6b2bfc-46ee-4ed9-9f7a-8e5edc4b5350/jaz_2022_bevoelkerung.pdf ; https://stadt.muenchen.de/dam/jcr:c6d0d6d0-c1d1-4b10-8462-ddc8580038a5/jaz_2024_bevoelkerung.pdf ; https://stadt.muenchen.de/dam/jcr:df4772da-94bb-4aa9-bff1-85c11c12ee98/jt260146.pdf | 2026-12-20 |
| data/completions_oberbayern_2020_2025.csv | Completed dwellings by district, 2020 to 2025 (all construction measures) | Bayerisches Landesamt für Statistik, Statistische Berichte F II 2 j 2020 to j 2025 (Baufertigstellungen), table by Kreis | https://www.statistik.bayern.de/mam/produkte/veroffentlichungen/statistische_berichte/f2200c_YYYY00.pdf (YYYY = 2020 to 2025) | 2026-12-20 |
| data/household_size_zensus2022.csv | Average household size by district (persons per private household, rounded to one decimal), 15.05.2022 | Zensus 2022 database, table 5000H-0001 "Haushaltskennzahlen: Durchschnittliche Haushaltsgröße", level "Landkreise u. krsfr. Städte (Stand 15.05.22)"; © Statistische Ämter des Bundes und der Länder, dl-de/by-2-0 | https://ergebnisse.zensus2022.de/datenbank/online/statistic/5000H | 2026-12-20 |
| data/munich_migration_totals_2020_2025.csv | City totals: all moves, rest of Germany, Bavaria, abroad and "unknown", 2020 to 2025 | Same chapters (table "nach Herkunfts- bzw. Zielgebiet") and Statistisches Jahrbuch 2026, Tab. 147 | as above, plus https://stadt.muenchen.de/dam/jcr:4e22c0e5-8eca-448d-89d0-5dc3cfb9b21a/jt260147.pdf | 2026-12-20 |
| data/permits_oberbayern_2020_2025.csv | Approved dwellings by district, 2020 to 2025 (all construction measures) | Bayerisches Landesamt für Statistik, Statistische Berichte F II 1 j 2020 to j 2025, Tab. 4 (2023: corrected edition of 22.11.2024) | https://www.statistik.bayern.de/mam/produkte/veroffentlichungen/statistische_berichte/f2102c_YYYY00.pdf (YYYY = 2020 to 2025) | 2026-12-20 |
| data/mortgage_rate_10y_plus_monthly.csv | Effective rate on new housing loans to households, initial fixation over 10 years, monthly, 2003 to Oct 2026 (text only) | Deutsche Bundesbank, Zinsstatistik s510athyp (status 02.12.2026), series BBIM1.M.DE.B.A2C.P.R.A.2250.EUR.N | https://www.bundesbank.de/de/statistiken/geld-und-kapitalmaerkte/zinssaetze-und-renditen/wohnungsbaukredite-an-private-haushalte-615036 | 2026-12-20 |

## Transcription and checks
- All CSVs were typed or extracted from the PDF text (none was downloaded as a table) and checked against the totals printed in the sources.
- Permits 2020 to 2024: extracted from the PDF text; for every year the 23 district values sum exactly to the report's Oberbayern row (2020 32,106; 2021 28,923; 2022 27,290; 2023 24,449; 2024 22,581).
- Permits 2025: district sums match the report's subtotals (kreisfreie Städte 6,887; Landkreise 13,583; Oberbayern 20,470). Munich city (6,143) matches the city's own figure of about 6,150. The 2025 values are included in data/permits_oberbayern_2020_2025.csv.
- Migration 2020 to 2025: extracted from the PDF text. Every row's printed net equals out minus in; for every year the 22 district rows sum exactly to the Oberbayern in and out totals; years printed in two sources (2021, 2024) agree row by row.
- Completions 2020 to 2025: extracted from the PDF text; for every year the 23 district values sum exactly to the report's Oberbayern row (2020 24,809; 2021 24,618; 2022 23,871; 2023 26,321; 2024 20,854; 2025 15,575). Munich 2025 (4,324) matches the city's own figure.
- City totals: for every year, rest of Germany + abroad + unknown equals the total net. In and out counts for Germany, abroad and unknown are not printed for 2020 and 2023 (net only, taken from the following year's 'previous year' column).
- Commuters: district sum 283,800 against the table's 283,790 (rounding to tens in the source).
- Population: 23 Oberbayern districts, total 4,767,226, read from the VG250_KRS layer (land areas only, GF = 4).
- Mortgage rates: parsed from the Bundesbank PDF; spot checks Oct 2026 = 4.30 and Dec 2021 = 1.34 match the source. Annual averages: 2020 1.22, 2021 1.26, 2022 2.65, 2023 3.80, 2024 3.56, 2025 3.65, Jan to Oct 2026 3.96.

## Known data issues
1. In the migration and commuter tables, the row labelled "München" without ", Stadt" is Landkreis München (09184). Kreisfreie Städte carry ", Stadt"; the city itself cannot be its own origin.
2. Tab. 146 (Jahrbuch 2026) prints Oberbayern's 2024 net as -13,570. Its own in and out figures give -8,155, and -8,155 also reconciles with the Bavaria total (-7,810) and the other Regierungsbezirke (+345). The printed -13,570 is in fact Oberbayern's 2023 net (25,358 in, 38,928 out, Jahrbuch chapter jaz_2024), carried over by mistake. Nets are therefore computed from in and out, never taken from the printed net column.
3. The 2025 Bavaria permit total in the final report is 54,160; an earlier figure of 54,149 (used in the earlier post) appears to be preliminary.
4. The single-table files (jt..146, jt..147) are overwritten each year at the same address: every older file name, on both stadt.muenchen.de and lhm.muenchen.swm.de, now returns the newest table. Older years are taken from the yearbook's chapter files (jaz_YYYY_bevoelkerung.pdf), which keep their content.
5. 2020 to 2021 migration is affected by COVID (Munich's net migration of German citizens was -9,384 in 2020 and -15,037 in 2021; Statistisches Jahrbuch 2026, Tab. 145). 2022 is affected by registrations of refugees from Ukraine.
6. Population: the per-1,000 rates use the official population (Destatis, census 2022 basis). For the city of Munich this is 1,505,036 at 31.12.2025, well below the city's own register count (about 1.6 million). The official figure is used for every district so the rates are comparable; the gap is stated, not corrected.

## Possible extensions
| File | Content | Source | URL |
|---|---|---|---|
| (optional) district migration totals | Moves into and out of each district from all origins, 2020 to 2025 | Bayerisches Landesamt für Statistik (GENESIS-Online Bayern, statistics 12711) or Regionalstatistik | https://www.statistikdaten.bayern.de |

## Licence
Code (analysis.R): MIT licence, see LICENSE. Boundaries: © BKG (2026) dl-de/by-2-0, https://www.govdata.de/dl-de/by-2-0. Statistical tables: official statistics, reproduced with source as permitted by the publishers.

## Method
Run `Rscript analysis.R` from the repository root (packages: sf, dplyr, tidyr, readr, ggplot2, patchwork, scales; av for the animation). The script stops with an error if any of the checks in step 1 fails. The source PDFs are not included in the repository; their addresses are in the Data table.
1. Checks: every migration row's net equals moves out minus moves in; district sums equal the printed Oberbayern totals; 23 districts in permits and population.
2. Gross and net flows: for each district, yearly averages of moves from Munich to the district, moves from the district to Munich, and the net, for 2020 to 2021 and 2022 to 2025; also per 1,000 residents (official population, 31.12.2025).
3. Permits: yearly average of approved dwellings (all construction measures) per 1,000 residents in both periods, and the percentage change between them.
4. Commuters: in-commuters to Munich per 1,000 residents, 30.06.2025.
5. Movers versus permits: net movers from Munich are converted into households using each district's average household size from the Zensus 2022 (2.0 and 2.5 persons are also reported as a range). The census average describes all households already living in a district; households leaving Munich for the Umland are likely to include more families, so the census-based share is probably on the high side (larger households need fewer dwellings per person). The resulting households are compared with dwellings permitted per year, 2022 to 2025 (`output/movers_vs_permits.csv`). The same comparison is made against completed dwellings. Munich's movers are only one source of demand on each district, so this share is a lower bound on the pressure, not a full demand estimate.
6. Where Munich's own residents come from: net migration of the city by rest of Germany, Bavaria, abroad and "unknown", 2020 to 2025.
7. Descriptive rank correlations across the 22 districts (no causal claim).
8. Outputs: `output/district_table.csv`, `output/flows_by_year.csv` (Munich to and from the Region 14 Landkreise and the rest of Oberbayern, with permits), `output/mortgage_rates_by_year.csv`, `output/figure_map.png` (2022 to 2025 average), `output/figure_map_animated.mp4` and `.gif` (one frame per year, 2020 to 2025, fixed colour scale; needs the R package av), `output/district_by_year.csv`, `output/console_log.txt`. Per-1,000 rates for every year use the 31.12.2025 population.
