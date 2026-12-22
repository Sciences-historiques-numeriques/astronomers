/*
 * Explore and prepare the data for visualisation
 */

-- earliest birth year
SELECT min(birth_year )
FROM person;

-- prepare periods
WITH RECURSIVE
cnt(x,y) AS (
    SELECT 1781,1811
    UNION ALL
    SELECT x+20, y+20 FROM cnt
    WHERE x+20 < 2021
)
SELECT *
FROM cnt;




/*
 * Explore generations of mathematicians and physicists
 */


-- Grouping by 20-year periods.
-- Export to CSV (Right-click -> Advanced copy -> Copy as CSV) and view in a spreadsheet software (Calc, Excel)


WITH RECURSIVE
cnt(x,y) AS (
    SELECT 1781,1801
    UNION ALL
    SELECT x+20, y+20 FROM cnt
    WHERE x < 2041
),
tw1 AS (
    SELECT birth_year, COUNT(*) as effectif
    FROM person
    GROUP BY birth_year
    )
SELECT (x || '_' || y) period, SUM(tw1.effectif) effectif_total 
FROM cnt, tw1
WHERE tw1.birth_year >= cnt.x 
AND tw1.birth_year < cnt.y
GROUP BY x,y;

/*
 * Distribution of genders by generation
 */
    
WITH RECURSIVE
cnt(x,y) AS (
    SELECT 1781,1801
    UNION ALL
    SELECT x+20, y+20 FROM cnt
    WHERE x < 2021
),
tw1 AS (
    SELECT birth_year, gender, COUNT(*) as effectif
    FROM person
    where gender > ''
    GROUP BY birth_year, gender
    )
SELECT (x || '_' || y) as period, gender, SUM(tw1.effectif) n_all
FROM cnt, tw1
WHERE tw1.birth_year >= cnt.x 
AND tw1.birth_year < cnt.y
GROUP BY x,y, gender;


--Create new columns: men, women
WITH RECURSIVE
cnt(x,y) AS (
    SELECT 1781,1801
    UNION ALL
    SELECT x+20, y+20 FROM cnt
    WHERE x < 2021
),
tw1 AS (
    SELECT birth_year, gender, COUNT(*) as effectif
    FROM person
    where gender > ''
    GROUP BY birth_year, gender
    ),
tw2 AS (
SELECT (x || '_' || y) as period, gender, SUM(tw1.effectif) n_all
FROM cnt, tw1
WHERE tw1.birth_year >= cnt.x 
AND tw1.birth_year < cnt.y
GROUP BY x,y, gender),
tw3 AS(
SELECT period,
	CASE 
		WHEN gender = 'male'
		THEN n_all	
			ELSE 0
	END men,
	CASE 
		WHEN gender = 'female'
		THEN n_all
		ELSE 0
	END women
FROM tw2
WHERE gender in ('male','female'))
SELECT period, sum(men) men, sum(women) women
FROM tw3
group BY period;


-- non binary
WITH RECURSIVE
cnt(x,y) AS (
    SELECT 1781,1811
    UNION ALL
    SELECT x+20, y+20 FROM cnt
    WHERE x < 2021
),
tw1 AS (
    SELECT birth_year, gender, COUNT(*) as effectif
    FROM person
    where gender > ''
    GROUP BY birth_year, gender
    ),
tw2 AS (
SELECT (x || '_' || y) as period, gender, SUM(tw1.effectif) n_all
FROM cnt, tw1
WHERE tw1.birth_year >= cnt.x 
AND tw1.birth_year < cnt.y
and gender not in ('male','female')
GROUP BY x,y, gender)
SELECT period, sum(n_all) as number, group_concat(gender) gender
FROM tw2
group by period;












/*
 * Organisations
 */





-- no double organisations
select io.organisation, group_concat(org_label)
from import_organisations io 
group by io.organisation 
having count(*) > 1
limit 10;


-- biggest organisations
SELECT im.organisation, io.org_label, io.begin_year, count(*) number
from import_memberships im 
	join import_organisations io on io.organisation = im.organisation 
group BY im.organisation, io.org_label
order by number desc;


-- organisations with most women
with tw1 as (
SELECT im.organisation, io.org_label, io.begin_year,
	CASE 
		WHEN ip.gender_label = 'male'
		THEN 1	
			ELSE 0
	END men,
	CASE 
		WHEN ip.gender_label = 'female'
		THEN 1
		ELSE 0
	END women
from import_memberships im 
	join import_organisations io on io.organisation = im.organisation 
	join import_person ip on ip.person_uri = im.person 
where ip.gender_label IN ('female', 'male')
)
select org_label, sum(men) as men, sum(women) as women
from tw1 
group by org_label 
order by women desc;






/*
 * Evolution of memberships in time
 */

SELECT im.organisation, io.org_label, (im.startyear + im.endyear)/2 as mean_year, im.startyear, im.endyear 
from import_memberships im 
	join import_organisations io on io.organisation = im.organisation 
WHERE im.startyear > 0
and im.startyear != '';


SELECT im.organisation, io.org_label, io.begin_year,  count(*) number
from import_memberships im 
	join import_organisations io on io.organisation = im.organisation 
WHERE im.startyear > 0
and im.startyear != ''	
group BY im.organisation, io.org_label
order by number desc;


SELECT wikidata_uri, birth_year+40 begin_year,
birth_year+65 end_year
FROM person
limit 10;




/*
 * FINAL RESULT 
 * 
 * Data export for visualisation
 * 
 * Adapt the query to your population.
 * 
 * Execute this query, than export 
 * the data in CSV format (button Export data at the bottom 
 * of the result window in DBeaver)
 * 
 * Import the CSV to Calc or Excel,
 * or upload it to thiw website: 
 * https://historian.digital/astronomers/academies_line_chart.html
 * using the button "Charger un autre CSV"
 *  
 */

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
	having count(*) >= 100 )
and tw1.end_year >= cnt.x 
AND tw1.begin_year < cnt.y
GROUP BY x,y, io.org_label, io.begin_year;


/*
 * Create a VIEW (a stored query)
 * that can be directly reused to 
 * update the data
 * 
 */

CREATE VIEW v_nombre_appartenances_par_periode AS 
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
	having count(*) >= 100 )
and tw1.end_year >= cnt.x 
AND tw1.begin_year < cnt.y
GROUP BY x,y, io.org_label, io.begin_year;


/*
 * Query the view directly,
 * if the data is update the view will also be updated
 * 
 */

SELECT *
FROM v_nombre_appartenances_par_periode;






