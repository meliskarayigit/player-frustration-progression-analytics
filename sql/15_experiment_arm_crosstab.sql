-- Purpose : Cross-tabulate the two experiment-like properties for players who
--           installed inside the window. If assignments are independent, every
--           combination should hold a similar number of players.
-- Grain   : 1 row = platform x initial_extra_steps x ad_frequency
-- Output  : players
-- Notes   : Each player gets the value of the property on their first event in
--           the window. Players whose first touch is before 2018-06-13 are
--           excluded. NULL means the property was never observed.
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH props AS (
  SELECT user_pseudo_id, platform, event_timestamp,
         DATE(TIMESTAMP_MICROS(user_first_touch_timestamp)) AS first_touch_date,
         up.key AS property,
         COALESCE(up.value.string_value, CAST(up.value.int_value AS STRING)) AS val
  FROM `firebase-public-project.analytics_153293282.events_*`,
       UNNEST(user_properties) AS up
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
    AND up.key IN ('initial_extra_steps','ad_frequency')
),
per_player AS (
  SELECT user_pseudo_id,
    ANY_VALUE(platform) AS platform,
    ANY_VALUE(first_touch_date) AS first_touch_date,
    ARRAY_AGG(IF(property = 'initial_extra_steps', val, NULL) IGNORE NULLS
              ORDER BY event_timestamp LIMIT 1)[SAFE_OFFSET(0)] AS init_steps,
    ARRAY_AGG(IF(property = 'ad_frequency', val, NULL) IGNORE NULLS
              ORDER BY event_timestamp LIMIT 1)[SAFE_OFFSET(0)] AS ad_freq
  FROM props
  GROUP BY 1
)
SELECT platform, init_steps, ad_freq, COUNT(*) AS players
FROM per_player
WHERE first_touch_date >= DATE '2018-06-13'
GROUP BY 1, 2, 3
ORDER BY 1, SAFE_CAST(init_steps AS INT64), SAFE_CAST(ad_freq AS INT64);
