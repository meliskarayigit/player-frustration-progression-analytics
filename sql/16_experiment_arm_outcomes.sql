-- Purpose : Compare outcomes across the groups of one experiment-like property
--           (set `prop` to 'initial_extra_steps' or 'ad_frequency'; run once
--           per property).
-- Grain   : 1 row = platform x arm
-- Output  : players, avg_level_starts, fail_events_per_100_starts,
--           avg_extra_steps_used, pct_watched_reward_ad, pct_reached_level5,
--           pct_active_d1, pct_active_d1_7
-- Notes   : Players: first touch on or after 2018-06-13 and first active day
--           on or before 2018-09-25 (so days 1-7 are observable). The arm is the
--           value on the player's first event. D1 / D1-7 are anchored on the
--           first active day; the other metrics accumulate over the whole
--           observed period, which differs by install date. Level starts and
--           fails are progressive levels 1-30; extra_steps_used counts all
--           modes. Do not interpret arms with few players, and do not pool
--           platforms.
-- Source  : firebase-public-project.analytics_153293282.events_*

DECLARE prop STRING DEFAULT 'initial_extra_steps';  -- or 'ad_frequency'

WITH ev AS (
  SELECT user_pseudo_id, platform, event_name, event_timestamp,
    PARSE_DATE('%Y%m%d', event_date) AS d,
    user_first_touch_timestamp AS ft,
    (SELECT COALESCE(up.value.string_value, CAST(up.value.int_value AS STRING))
       FROM UNNEST(user_properties) up WHERE up.key = prop) AS arm,
    COALESCE(
      (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'level'),
      SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) WHERE key = 'level') AS INT64)
    ) AS level_number
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
),
players AS (
  SELECT user_pseudo_id,
    ANY_VALUE(platform) AS platform,
    ARRAY_AGG(arm IGNORE NULLS ORDER BY event_timestamp LIMIT 1)[SAFE_OFFSET(0)] AS arm,
    MIN(d) AS first_day,
    ANY_VALUE(ft) AS ft
  FROM ev
  GROUP BY 1
),
new_players AS (
  SELECT * FROM players
  WHERE arm IS NOT NULL
    AND DATE(TIMESTAMP_MICROS(ft)) >= DATE '2018-06-13'
    AND first_day <= DATE '2018-09-25'
),
active_days AS (SELECT DISTINCT user_pseudo_id, d FROM ev),
metrics AS (
  SELECT p.user_pseudo_id,
    COUNTIF(e.event_name = 'level_start' AND e.level_number BETWEEN 1 AND 30) AS starts,
    COUNTIF(e.event_name = 'level_fail'  AND e.level_number BETWEEN 1 AND 30) AS fails,
    COUNTIF(e.event_name = 'use_extra_steps') AS extra_steps_used,
    MAX(IF(e.event_name = 'ad_reward', 1, 0)) AS watched_reward_ad,
    MAX(IF(e.event_name = 'level_start' AND e.level_number BETWEEN 5 AND 30, 1, 0)) AS reached_level5
  FROM new_players p
  JOIN ev e USING (user_pseudo_id)
  GROUP BY 1
)
SELECT
  p.platform, p.arm,
  COUNT(*) AS players,
  ROUND(AVG(m.starts), 1) AS avg_level_starts,
  ROUND(100 * SAFE_DIVIDE(SUM(m.fails), SUM(m.starts)), 1) AS fail_events_per_100_starts,
  ROUND(AVG(m.extra_steps_used), 2) AS avg_extra_steps_used,
  ROUND(100 * AVG(m.watched_reward_ad), 1) AS pct_watched_reward_ad,
  ROUND(100 * AVG(m.reached_level5), 1) AS pct_reached_level5,
  ROUND(100 * AVG(IF(EXISTS(
    SELECT 1 FROM active_days a
    WHERE a.user_pseudo_id = p.user_pseudo_id
      AND a.d = DATE_ADD(p.first_day, INTERVAL 1 DAY)), 1, 0)), 1) AS pct_active_d1,
  ROUND(100 * AVG(IF(EXISTS(
    SELECT 1 FROM active_days a
    WHERE a.user_pseudo_id = p.user_pseudo_id
      AND a.d BETWEEN DATE_ADD(p.first_day, INTERVAL 1 DAY)
                  AND DATE_ADD(p.first_day, INTERVAL 7 DAY)), 1, 0)), 1) AS pct_active_d1_7
FROM new_players p
JOIN metrics m USING (user_pseudo_id)
GROUP BY 1, 2
ORDER BY 1, SAFE_CAST(p.arm AS INT64);
