-- Purpose : How concentrated are level-27 fails in a few players?
-- Grain   : 2 rows (top 10 players, top 50 players)
-- Output  : players, fails, pct_of_all_fails
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH f AS (
  SELECT
    user_pseudo_id,
    COUNTIF(event_name = 'level_fail') AS fails_27
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
    AND event_name IN ('level_fail','level_start','level_complete','level_retry')
    AND COALESCE(
          (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'level'),
          SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) WHERE key = 'level') AS INT64)
        ) = 27
  GROUP BY 1
),
ranked AS (
  SELECT *, ROW_NUMBER() OVER (ORDER BY fails_27 DESC) AS rnk FROM f
)
SELECT
  'top 10 players'  AS grp, COUNT(*) AS players, SUM(fails_27) AS fails,
  ROUND(100 * SUM(fails_27) / (SELECT SUM(fails_27) FROM f), 1) AS pct_of_all_fails
FROM ranked WHERE rnk <= 10
UNION ALL
SELECT 'top 50 players', COUNT(*), SUM(fails_27),
  ROUND(100 * SUM(fails_27) / (SELECT SUM(fails_27) FROM f), 1)
FROM ranked WHERE rnk <= 50;
