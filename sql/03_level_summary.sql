-- Purpose : Per-level difficulty summary (progressive mode).
-- Grain   : 1 row = 1 level
-- Output  : unique_players (any level event), total starts/ends/completions/
--           failures/retries, players_completed, players_failed,
--           avg_starts_per_player, failure/completion events per 100 starts
-- Notes   : Levels 0 and 31 are logging artifacts (no starts) and are
--           excluded downstream (charts, README). `level` is the numeric
--           parameter; `level_name` is missing on ~12% of level_start events.
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH raw_events AS (
    SELECT
        user_pseudo_id,
        event_name,
        event_timestamp,

        COALESCE(
            (
                SELECT value.int_value
                FROM UNNEST(event_params)
                WHERE key = 'level'
            ),
            SAFE_CAST(
                (
                    SELECT value.double_value
                    FROM UNNEST(event_params)
                    WHERE key = 'level'
                ) AS INT64
            )
        ) AS level_number

    FROM
        `firebase-public-project.analytics_153293282.events_*`

    WHERE
        _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
        AND event_name IN (
            'level_start',
            'level_end',
            'level_complete',
            'level_fail',
            'level_retry'
        )
),

player_level AS (
    SELECT
        user_pseudo_id,
        level_number,

        COUNTIF(event_name = 'level_start') AS starts,
        COUNTIF(event_name = 'level_end') AS ends,
        COUNTIF(event_name = 'level_complete') AS completions,
        COUNTIF(event_name = 'level_fail') AS failures,
        COUNTIF(event_name = 'level_retry') AS retries,

        MIN(event_timestamp) AS first_activity,
        MAX(event_timestamp) AS last_activity

    FROM raw_events

    WHERE level_number IS NOT NULL

    GROUP BY
        user_pseudo_id,
        level_number
),

level_summary AS (
    SELECT
        level_number,

        COUNT(DISTINCT user_pseudo_id) AS unique_players,

        SUM(starts) AS total_starts,
        SUM(ends) AS total_ends,
        SUM(completions) AS total_completions,
        SUM(failures) AS total_failures,
        SUM(retries) AS total_retries,

        COUNTIF(completions > 0) AS players_completed,
        COUNTIF(failures > 0) AS players_failed,

        ROUND(AVG(starts), 2) AS avg_starts_per_player,
        ROUND(AVG(failures), 2) AS avg_failures_per_player

    FROM player_level

    GROUP BY level_number
)

SELECT
    *,

    ROUND(
        SAFE_DIVIDE(total_failures, total_starts) * 100,
        2
    ) AS failure_events_per_100_starts,

    ROUND(
        SAFE_DIVIDE(total_completions, total_starts) * 100,
        2
    ) AS completion_events_per_100_starts

FROM level_summary

ORDER BY level_number;
