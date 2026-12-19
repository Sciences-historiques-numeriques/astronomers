
# Structure of SQL query and CSV columns

The columns of the CSV file resulting from the export must have these names


``` SQL
WITH RECURSIVE
cnt(x,y) AS (
    SELECT 1781,1801
    UNION ALL
    SELECT x+20, y+20 FROM cnt
    WHERE x < 2021
),
tw1 AS (
	SELECT wikidata_uri, birth_year+40 begin_year,
	birth_year+65 end_year
	FROM person
	)
SELECT (io.org_label || '_' || io.begin_year ) org_label_year, x || '_' || y period,  COUNT(*) effectif_total 
FROM import_memberships im, import_organisations io, cnt, tw1
WHERE io.organisation = im.organisation 
and tw1.wikidata_uri = im.person 
and io.organisation in 
	-- subquery that only uses bigger organisations
	(SELECT im.organisation
	from import_memberships im 
	group BY im.organisation
	having count(*) >= 300 )
and tw1.end_year >= cnt.x 
AND tw1.begin_year < cnt.y
GROUP BY x,y, io.org_label, io.begin_year;
```



# Qwenn 4 and Cline agents (19.12.2026)

Everything is verified. Here's a summary of what was done:

## Summary

**Goal:** adapt `/home/francesco/kDrive/python_notebooks/astronomers/docs/academies_line_chart.html` so its JavaScript consumes the SQL query's **long-format export** (`org_label_year,period,effectif_total`) instead of the wide-format CSV previously hardcoded in the page.

### Changes to `docs/academies_line_chart.html`

1. **New parser `parseLongFormat(rows)`** — reads the long-format CSV produced by your query:
   - Each repeated header row `org_label_year,period,effectif_total,,,…` starts a new **block**; a note in a trailing column (e.g. `Biggest > 300`, `Biggest > 200`) becomes the block title.
   - Blank rows and trailing empty lines are skipped automatically.
   - Pivots each block in memory: periods sorted chronologically, organisations sorted by total descending, missing `(org, period)` combinations become gaps (`null`) so lines break instead of dropping to zero.

2. **`build()` / `render()` split** — `build()` parses the file and sets up a **"Jeu de données" dropdown** (shown only when the file contains several blocks, i.e. your `> 300` and `> 200` datasets); `render()` draws the selected block. All existing features are unchanged: filter, Tout/Tout masquer/Top 5, linear/log scale, hover highlight, "Charger un autre CSV…".

3. **Embedded demo data replaced** with the actual content of `data_queries/Wikidata/20261215_data_visualisation_orgnaisations.csv` (both blocks), so the page works immediately on open. The old wide-format parsing was removed as requested; unrecognized formats now show an explicit alert instead of silently mis-rendering.

### Validation

Ran the page's full inline script under node with DOM/Chart.js stubs — **22/22 checks pass**, including:
- 2 blocks detected with titles "Biggest > 300" / "Biggest > 200";
- 11 period labels (1821–1841 … 2021–2041);
- Block 1: 15 organisations, block 2: 21 organisations;
- Spot values match the CSV exactly (Royal Society 74/57, IAU 1777 in 1981–2001, total 5228, Prusse 36/1/null-gap, Academia Europaea null before 1941);
- Loading the real CSV file through the file-input path gives identical results.

**To use:** just open the HTML file in a browser — it loads the embedded export by default, and "Charger un autre CSV…" accepts any future export of the same query (with or without multiple blocks).

One note: the wide-format fallback was intentionally dropped per your request — if you ever feed it the old wide CSV, the page will show "Format non reconnu" rather than guess.


All 25 checks pass. The dataset-selector menu has been completely removed.

## Summary of changes to `docs/academies_line_chart.html`

1. **HTML** — removed the "Jeu de données" dropdown (`<span id="blockwrap">` / `<select id="blocksel">`) from the options bar. The bar is back to just: Échelle (Linéaire / Logarithmique) + "Charger un autre CSV…".

2. **JS** — simplified to a single-dataset model:
   - `parseLongFormat()` no longer splits the file into titled blocks. It reads **one dataset** from the long-format CSV: every row whose first cell is `org_label_year` (header, possibly repeated) or that is blank is skipped; trailing columns (like the old "Biggest > 300" note) are ignored; everything else becomes an `(org, period) → value` cell. Periods are sorted chronologically, organisations by total descending.
   - `build()` / `render()` now use a single `data` object — no `blocks`, no `blockIndex`, no selector wiring.
   - Fixed the variable-name collision this introduced (the per-organisation series array is now `d`, so `data:` and `total:` in the dataset definition refer to the right thing).

3. **Behaviour with your current CSV** — since the file still contains both sections, they are simply **merged into one chart** (21 organisations: the union of both sections; duplicate rows carry identical values, so nothing conflicts). The chart shows all 11 periods, missing `(org, period)` combinations remain as line gaps.

**Validation** (node run of the page's full inline script with DOM/Chart stubs, 25/25 PASS): default embedded data and reloading the real CSV both give 1 dataset of 21 orgs / 11 periods; spot values correct (Royal Society 74/57, IAU 1981–2001 = 1777, Prusse gaps as `null`); a single-block CSV works; an unrecognised format raises the "Format non reconnu" alert without breaking the existing chart; and no trace of `blocksel`/`blockwrap` remains in the file.