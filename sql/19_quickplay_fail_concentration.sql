-- Purpose : Are quickplay fails concentrated in a few players?
-- Grain   : 1 row = board
-- Notes   : Unit = player x board (players with a start or fail on that board). The median includes players with zero fails.
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH f AS (
  SELECT user_pseudo_id,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'board') AS board,
    COUNTIF(event_name = 'level_fail_quickplay') AS fails,
    COUNTIF(event_name = 'level_start_quickplay') AS starts
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
    AND event_name IN ('level_fail_quickplay','level_start_quickplay')
  GROUP BY 1, 2
),
ranked AS (
  SELECT *,
    ROW_NUMBER() OVER (PARTITION BY board ORDER BY fails DESC) AS rnk,
    COUNT(*) OVER (PARTITION BY board) AS n_players,
    SUM(fails) OVER (PARTITION BY board) AS total_fails
  FROM f
)
SELECT
  board,
  ANY_VALUE(n_players) AS players,
  ANY_VALUE(total_fails) AS total_fails,
  APPROX_QUANTILES(fails, 100)[OFFSET(50)] AS median_fails_per_player,
  ROUND(AVG(fails), 1) AS mean_fails_per_player,
  MAX(fails) AS max_fails_one_player,
  ROUND(100 * SAFE_DIVIDE(SUM(IF(rnk <= CEIL(n_players * 0.01), fails, 0)), ANY_VALUE(total_fails)), 1) AS top1pct_share_of_fails,
  ROUND(100 * SAFE_DIVIDE(SUM(IF(rnk <= CEIL(n_players * 0.10), fails, 0)), ANY_VALUE(total_fails)), 1) AS top10pct_share_of_fails
FROM ranked
GROUP BY board
ORDER BY board;
