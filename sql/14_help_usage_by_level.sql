-- Purpose : Where do players use extra steps, run out of them, or spend them?
--           Assumes `no_more_extra_steps.value` and `use_extra_steps.item_name`
--           hold the level number (see Notes).
-- Grain   : 1 row = level_guess
-- Output  : out_of_steps_events, use_extra_steps_events, spend_events
-- Notes   : The level assumption is supported by the output: events cluster on
--           the levels with the most fails. About 70% of these events carry
--           level 0, which is not a progressive-mode level (likely non-level
--           play; unverified). use_extra_steps and spend_virtual_currency are
--           almost identical per level and probably log the same action twice,
--           so do not add them together.
-- Source  : firebase-public-project.analytics_153293282.events_*

SELECT
  CASE WHEN event_name = 'no_more_extra_steps'
       THEN (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'value')
       ELSE SAFE_CAST((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'item_name') AS INT64)
  END AS level_guess,
  COUNTIF(event_name = 'no_more_extra_steps') AS out_of_steps_events,
  COUNTIF(event_name = 'use_extra_steps') AS use_extra_steps_events,
  COUNTIF(event_name = 'spend_virtual_currency') AS spend_events
FROM `firebase-public-project.analytics_153293282.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
  AND event_name IN ('no_more_extra_steps','use_extra_steps','spend_virtual_currency')
GROUP BY 1
ORDER BY 1;
