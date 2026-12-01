-- Purpose : Inventory of all event types in the dataset
-- Grain   : 1 row = 1 event_name
-- Output  : total_events, unique_players, first_event_date, last_event_date
-- Source  : firebase-public-project.analytics_153293282.events_*

SELECT
    event_name,
    COUNT(*) AS total_events,
    COUNT(DISTINCT user_pseudo_id) AS unique_players,
    MIN(event_date) AS first_event_date,
    MAX(event_date) AS last_event_date
FROM
    `firebase-public-project.analytics_153293282.events_*`
GROUP BY
    event_name
ORDER BY
    total_events DESC;
