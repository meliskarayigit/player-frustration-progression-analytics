-- Purpose : Is group assignment stable per player, and are the groups
--           comparable (size, share of players who installed inside the window)?
-- Grain   : 1 row = property x first observed value x platform
-- Output  : players, players_with_multiple_values, median_first_touch_date,
--           installed_in_window
-- Notes   : Each player is assigned the value on their first event in the
--           window. This checks assignment structure only; it does not prove
--           randomization and does not compare outcomes.
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH props AS (
  SELECT user_pseudo_id, platform, event_timestamp,
         user_first_touch_timestamp AS first_touch,
         up.key AS property,
         COALESCE(up.value.string_value, CAST(up.value.int_value AS STRING)) AS val
  FROM `firebase-public-project.analytics_153293282.events_*`,
       UNNEST(user_properties) AS up
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
    AND up.key IN ('initial_extra_steps','ad_frequency')
),
per_player AS (
  SELECT user_pseudo_id, property,
         ANY_VALUE(platform) AS platform,
         ARRAY_AGG(val ORDER BY event_timestamp LIMIT 1)[OFFSET(0)] AS first_val,
         COUNT(DISTINCT val) AS n_values,
         ANY_VALUE(first_touch) AS first_touch
  FROM props
  GROUP BY 1, 2
)
SELECT
  property, first_val, platform,
  COUNT(*) AS players,
  COUNTIF(n_values > 1) AS players_with_multiple_values,
  DATE(TIMESTAMP_MICROS(APPROX_QUANTILES(first_touch, 100)[OFFSET(50)])) AS median_first_touch_date,
  COUNTIF(TIMESTAMP_MICROS(first_touch) >= TIMESTAMP('2018-06-12')) AS installed_in_window
FROM per_player
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3;
