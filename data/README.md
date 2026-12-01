# data/

CSV exports of the BigQuery results used by `frustration_charts.py`.
File names match the SQL files in `sql/`. To rerun on fresh results, export the
query output from BigQuery (Save results > CSV) over the matching file.

| File | Source query | Columns used |
|---|---|---|
| `03_level_summary.csv` | `sql/03_level_summary.sql` | level_number, unique_players, total_starts, total_failures |
| `04_post_fail_behavior.csv` | `sql/04_post_fail_behavior.sql` | level_number, fails, retried_within_10min, walked_away_30min |
| `06_session_intensity_control.csv` | `sql/06_session_intensity_control.sql` | session_size, fail_share, player_levels, pct_active_d1 |

A full BigQuery export has more columns than listed; the script ignores them.

| File | Source query | Columns used |
|---|---|---|
| `17_quickplay_board_summary.csv` | `sql/17_quickplay_board_summary.sql` | board, starters, failers, fail_events_per_100_starts |
| `19_quickplay_fail_concentration.csv` | `sql/19_quickplay_fail_concentration.sql` | board, top1pct_share_of_fails, top10pct_share_of_fails |
