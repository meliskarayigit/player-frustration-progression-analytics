# Player Frustration & Progression Analytics

Where do players get stuck in a mobile puzzle game, what do they do right after failing, and does failing cost the game players? An event-level analysis of the public Firebase Flood-It! dataset in BigQuery.

**Stack:** BigQuery SQL, Python (pandas, matplotlib). **Scope:** descriptive, observational analysis. No ML model and no simulated experiment results.

## Questions

1. Which levels create the most friction, and is it spread across players or concentrated?
2. What do players do in the minutes after a fail?
3. Does failing predict not coming back, or does fail count only reflect how much someone played?
4. Do players use in-game help (extra steps, rewarded ads) where friction is highest?
5. Do the same patterns hold in the quickplay mode, where most players are?

## Key results

| Question | Result | Confidence |
|---|---|---|
| Where is friction? | Three level blocks (about 5-10, 17-20, 24-30). Peaks at levels 27 and 29: 57 and 61 fail events per 100 starts | High (large counts) |
| Is level 27 broadly hard? | 75% of its starters fail at least once and 37% complete, but the median player has 1-3 fails. The top 50 players (7%) produce 43% of its fails | High |
| After a fail | 62-76% replay the same level within 10 minutes on hard levels, versus about 50% on easy ones. Only 7-18% show no level activity for 30+ minutes | Medium (depends on event semantics) |
| Does fail share predict next-day return? | No detectable effect once session size is held constant (differences of -1.5 and +1.1 points, intervals about ±5 and ±7) | Medium (intervals are optimistic) |
| Help usage | Extra-step use per fail falls from 16-28 per 100 fails (levels 5-8) to 9-15 at levels 9-29. Running out of steps rises with level | Low-medium (event-count ratios, unverified semantics) |
| Quickplay: board difficulty | Fail events per 100 starts rise with board size (22.6, 37.0, 52.4 for S, M, L), but the share of players who fail at least once is flat (59-61%). The top 1% of players produce 54-69% of fails, so board rates mostly describe a few very active players | High for concentration, low for the board comparison |
| Quickplay: after a fail, and return | 65-67% replay within 10 minutes, 7-9% inactive for 30+ minutes. Next-day return rises with session size (15% to 35%); fail share shows no detectable effect within a session size | Medium |
| Product-change groups (initial extra steps, ad frequency) | No consistent effect on difficulty or return. One iOS lead for ad frequency (+5.8 points D1, pooled after the fact) | Low |
| Purchases | 27 purchase events from 27 players. Not analyzed beyond describing the data | n/a |

## Data and scope

- **Source:** `firebase-public-project.analytics_153293282.events_*`, Android and iOS. The window, 2018-06-12 to 2018-10-03 (114 days), is the full range of the dataset (`sql/01_event_inventory.sql`), not a selection.
- **Players:** about 14K players with screen events. 12,121 have a level start: 1,955 progressive only, 7,347 quickplay only and 2,819 both (4,774 in progressive and 10,166 in quickplay in total).
- **Two game modes.** Findings 1-6 cover the progressive 30-level mode (39% of players with a level start). The quickplay mode, with boards S, M and L (84% of them), has its own section.
- **Day-based metrics** use `event_date`, which Firebase assigns in the app's reporting time zone, so it can differ from the UTC date of the timestamp. Day boundaries are approximate.

### Definitions

| Term | Definition |
|---|---|
| Fail events per 100 starts | `level_fail` events divided by `level_start` events, times 100. A ratio of event counts, not a probability |
| Starters / failers / completers | Distinct players with at least one `level_start` / `level_fail` / `level_complete` on the level. Completers and failers are not restricted to starters, so shares are approximate |
| Replay within 10 min | The next level event of the player is a `level_retry` or `level_start` of the same level less than 10 minutes after the fail |
| No level activity 30+ min | No later level event within 30 minutes (or none at all). Menu browsing counts as away |
| Next-day return (D1) | Player has any event on the calendar day after the first-fail day. D1-7 = any event in days 1 to 7 |
| Session size | `level_start` events on that level on the first-fail day |

### Data quality notes

- Level 0 has fails but no starts, and level 31 has retries but no starts. Both are logging artifacts and are excluded.
- `level_start` carries the numeric `level` on all 74,417 events but the string `level_name` on only 65,667 (88%); `level_fail` shows a similar gap. I key on `level`. An analysis keyed on `level_name` counts fewer starters and fails while completions barely change, which makes completion rates look higher.
- Most players have a `first_open_time` before the window, so the data is mostly long-time players, not new installs.

## Figures

![Level difficulty](figures/01_level_difficulty.png)
![Post-fail behavior](figures/02_post_fail_behavior.png)
![Session intensity control](figures/03_session_intensity_control.png)

## Findings

### 1. Friction comes in blocks

| Level | Fail events / 100 starts | Starters | Failed at least once | Completed |
|---|---|---|---|---|
| 1 | 0.2 | 3,509 | 0.3% | 79.5% |
| 5 | 27.6 | 2,325 | 30.1% | 68.7% |
| 9 | 41.5 | 1,179 | 42.4% | 66.1% |
| 18 | 38.0 | 817 | 35.9% | 75.3% |
| 27 | 57.3 | 731 | 74.8% | 36.5% |
| 29 | 60.5 | 397 | 69.3% | 46.3% |
| 30 | 38.6 | 275 | 41.5% | 68.7% |

Levels 1-4 stay below 5.1 and levels 11-14 and 21-23 below 1.3. I could not tell whether those are genuinely easy or a logging gap, so I treat it as an open question. Levels 27 and 29 also have the most starts per player (9.0 and 7.3), so they are where players spend the most effort.

### 2. Level 27 is a heavy-tail problem

- 733 players produced any level-27 event; 731 have a `level_start`. 6,629 starts, 3,795 fails.
- Top 10 players: 615 fails (16.2%). Top 50: 1,617 fails (42.6%). The median player has 1-3 fails depending on how they arrived and the platform.
- The heaviest player came back on 32 different days, failed 104 times and never passed. Six of the top ten never completed it. Their activity is spread over days rather than bursts, so it is consistent with persistent players; I cannot rule out automated play.
- **The level funnel is not linear.** 73% of level-27 players had not completed level 26 before their first level-27 event (44% touched it without completing, 29% had no level-26 event). A `level_select` screen appears among the screen classes of level events, which is consistent with out-of-order access, but incomplete logging could also contribute. Between-level funnels would mislead, so I report per-level metrics.
- Completion by arrival path: 55-63% for players who completed level 26 first, 24-42% for those who touched it, 11-20% for those with no level-26 event. iOS is below Android in each group. I do not know why (version, country and language mix are candidates).

### 3. After a fail, players mostly replay quickly

| Level | Fails | Replay within 10 min | No level activity 30+ min |
|---|---|---|---|
| 2-4 | about 185 each | 48 - 54% | 11 - 14% |
| 5 | 1,371 | 62.5% | 12.2% |
| 27 | 3,795 | 74.9% | 12.0% |
| 29 | 1,759 | 72.4% | 14.7% |

Players who reach hard levels are a more committed subset, so this does not show that failing is motivating.

### 4. Failing and coming back

Unit: first fail of a player on a level, then activity on day +1 and days +1 to +7.

- **By past activity** (fails counted on the first-fail day only): players with 3+ fails return more the next day than players with 1-2 fails in every tier, for example 32.0% vs 38.9% and 50.2% for players with 1-3 prior active days. The gradient between 3-4 and 5+ fails is not consistent across tiers.
- **By session size**, the gradient disappears:

| Starts that day on that level | High fail share | Low fail share |
|---|---|---|
| 3-5 | 37.3% (n=1,396) | 38.8% (n=624) |
| 6+ | 45.4% (n=707) | 44.3% (n=307) |

The differences are -1.5 points (95% interval about ±4.6) and +1.1 points (about ±6.7). These intervals treat player-levels as independent, so the true ones are wider and a difference of a few points cannot be ruled out. In the 1-2 start group nearly everyone has a high fail share by construction, so no comparison is possible there.

Next-day return rises with session size (about 28% for 1-2 starts, 38% for 3-5, 45% for 6+). The reading I find most plausible is that fail count mostly reflects how much someone played. It does not show that failing is harmless, only that I could not detect an effect of fail share on return once session size is held constant.

### 5. Help usage

Players who run out of moves can use extra steps, which come from an in-game supply or from rewarded ads. 1,193 players trigger `no_more_extra_steps`, 1,884 `use_extra_steps`, 354 `ad_reward`. About 70% of these events carry level 0. Looking at each player's latest level event in the 10 minutes before a help event shows that 96-97% of the level-0 events follow a quickplay event and 98% of the events with a level above 0 follow a progressive event, so level 0 means quickplay and the field is a level number otherwise (`sql/21`). The table covers progressive levels only.

| Level (500+ fails) | Fails | Extra-step uses per 100 fails | Out-of-steps events per 100 uses |
|---|---|---|---|
| 5 | 1,371 | 28 | 22 |
| 9 | 1,570 | 14 | 20 |
| 18 | 888 | 11 | 28 |
| 27 | 3,795 | 9 | 33 |
| 29 | 1,759 | 11 | 36 |

Extra-step use per fail is highest in the first hard block and lowest at level 27. Running out of steps becomes more common at later levels. These are ratios of event counts, not of players, and the heavy tail at level 27 can depress the first ratio. A possible reading is that the step supply is exhausted by the time players reach levels 27-29; this needs testing. Across modes, extra-step use is much rarer per fail in quickplay (6,199 uses against 137,035 fails, 4.5 per 100) than in progressive (2,746 uses against 17,210 fails, 16.0 per 100); these are event-count ratios and the two modes may not log help the same way.

### 6. Purchases

27 purchase events from 27 players, four product IDs (one ad-removal and three extra-step packs), prices stored as integer micro-units in several currencies, and a `validated` flag on 16 of the 27. No revenue total is reported, and purchases are not analyzed beyond this description.

## Quickplay mode

Quickplay is the mode most players use: 10,166 players start a quickplay game against 4,774 in progressive, and 7,347 play quickplay only. A game is played on a small, medium or large board (S, M, L) and there are no levels. Quickplay produces about seven times more level-start events than progressive (523,430 vs 74,417).

| Board | Starters | Starts | Fail events / 100 starts | Complete events / 100 starts | Reset events / 100 starts | Failed at least once | Completed |
|---|---|---|---|---|---|---|---|
| S | 9,212 | 441,639 | 22.6 | 37.8 | 25.5 | 61.0% | 54.4% |
| M | 786 | 37,290 | 37.0 | 37.5 | 10.7 | 58.7% | 59.4% |
| L | 892 | 44,501 | 52.4 | 23.2 | 13.2 | 59.6% | 44.5% |

![Quickplay boards and concentration](figures/04_quickplay_boards_and_concentration.png)

- **Event rates and player shares disagree.** Fail events per 100 starts more than double from S to L, but the share of starters who fail at least once is about 60% on every board. The gap comes from a few very active players.
- **Fails are extremely concentrated.** The median player has 1 fail on a board, the mean is 10.8 (S), 17.5 (M) and 26.2 (L), and the top 1% of players produce 54%, 54% and 69% of fails (the top 10% produce 86%, 90% and 92%). One player has 6,435 fails on the L board, 28% of that board's total. For comparison, the top 7% of players at progressive level 27 produce 43% of its fails. I have not checked whether these accounts are automated.
- **Resets.** The S board has more reset events per start (25.5 per 100) than M (10.7) and L (13.2). What `level_reset_quickplay` records is not documented, so I only note it as a lead.
- **After a fail:** 65-67% of fails are followed by a replay on the same board within 10 minutes (S 65.1%, M 65.3%, L 67.4%) and 7-9% by 30+ minutes without a quickplay event (7.9%, 8.5%, 7.1%). That is close to progressive, with a lower walk-away share.
- **Failing and coming back.** Unit: the player's first quickplay-fail day. Next-day return rises with session size, and fail share shows no detectable effect within a session size:

| Quickplay starts that day | Players (high / low fail share) | High fail share | Low fail share |
|---|---|---|---|
| 1-2 | 1,725 / none | 15.4% | not possible by construction |
| 3-5 | 991 / 1,076 | 17.9% | 19.0% |
| 6-10 | 427 / 777 | 21.5% | 24.8% |
| 11+ | 377 / 892 | 36.3% | 34.9% |

The differences are -1.1 (95% interval about ±3.3), -3.3 (about ±4.9) and +1.4 points (about ±5.8). Here the unit is a player, so observations are independent and these intervals are less optimistic than the progressive ones. 41 players with no logged start (22.0% return) are left out. The result matches the progressive mode: how much a player plays tracks return, and I could not detect an effect of fail share.

## Evidence and interpretation

| Fact | Interpretation | Hypothesis | Recommendation |
|---|---|---|---|
| Level 27: median 1-3 fails, top 50 players = 43% of fails | Average difficulty is overstated by a persistent tail | Players in the tail are stuck, not leaving | Trigger help by fail count rather than by level |
| 62-76% replay within 10 min on hard levels | Players keep trying right after failing | Help offered then is seen before they stop | Test help around the 3rd fail |
| Fail share does not change next-day return within a session size | Fail count mostly reflects how much someone played | No sign here that failing is the main driver of lost players | Do not use fail count alone as a churn signal |
| Quickplay: top 1% of players produce 54-69% of fails, while the share of players who fail is flat across boards | Board-level event rates mostly describe a few extremely active players | Board difficulty differences may be overstated | Use per-player measures and flag extreme accounts |
| Out-of-steps events per 100 uses rise from 22 (level 5) to 33-36 (levels 27, 29) | Players may run out of extra steps late | A step-supply or reward change would matter most at 27-29 | Review the extra-step economy at late levels |

## Recommendations (untested hypotheses)

| # | Idea | Supporting metric |
|---|---|---|
| 1 | Offer help (hint, extra steps, rewarded-ad moves) around the 3rd fail on a level | Median level-27 player has 1-3 fails while a tail accumulates dozens |
| 2 | Review the step supply at levels 27-29 | Out-of-steps events per 100 uses: 22 at level 5, 33-36 at levels 27 and 29 |
| 3 | Review the level 5 step and the 5-10 block; compare level 27 with its neighbors | Fail events per 100 starts: ~5 at level 4, 28 at level 5; level 28 sits at 20 between 57 and 61 |
| 4 | Add `level_quit` and session-duration events, fix `level_name` gaps, flag extreme single-account activity, and document when `level_start`, `level_retry` and `level_reset_quickplay` fire | Unfinished starts cannot be separated into quit, restart or crash; one account has 6,435 quickplay fails |
| 5 | Investigate the iOS vs Android completion gap at level 27 | Lower completion on iOS in every arrival group |
| 6 | Run a clean randomized test of ad frequency on iOS before changing ad cadence | Pooled D1 lead of +5.8 points, confounded with install timing and initial extra steps |
| 7 | Look at why the S board has twice the reset rate of M and L | 25.5 vs 10.7 and 13.2 reset events per 100 starts |

None of these is tested. A test of #1 would be a randomized experiment:

- **Unit and trigger:** player, assigned at the 3rd fail on a level (levels 5+). Roughly 1.7K player-levels reach 3+ fails over the window, and about 730 players reach level 27, so a level-27-only test would be underpowered.
- **Primary metric:** completing that level within 24 hours of the trigger. **Secondary:** next-day return, extra-step and rewarded-ad use. **Guardrails:** error rate, abandonment, purchases.
- **Sizing:** baseline, minimum detectable effect and sample size to be computed from fresh baseline data.

## Experiment-like groups: assignment and outcomes (exploratory)

Players carry user properties that look like experiment arms: `initial_extra_steps` (3, 5, 10, 20), `ad_frequency` (2, 3, 4, 8, 16) and `firebase_exp_*`. I gave each player the value on their first event and compared outcomes for players who installed inside the window (first touch on or after 2018-06-13, first active day on or before 2018-09-25, so days 1-7 are observable).

**Assignment** (`sql/13`, `sql/15`)

- Both properties are stable per player (2 of about 12.7K players show more than one `initial_extra_steps` value).
- On Android the two properties cross almost evenly: each combination of initial steps (5, 10, 20) and ad frequency (2, 4, 8, 16) holds 181-203 new players, consistent with two independent random splits. Initial steps 3 and ad frequency 3 behave like older defaults.
- On iOS they do not. Ad frequency 2 and 3 dominate and their mix depends on initial steps: 357 of 650 players with 3 initial steps have ad frequency 2, 264 of 484 with 5 have ad frequency 3, and 331 of 488 with 20 have ad frequency 2. iOS arms cannot be read one property at a time.

**Outcomes** (`sql/16`). Fail rate is fail events per 100 starts on progressive levels 1-30; D1 and D1-7 are shares of players active on those days.

| Android, initial extra steps | Players | Fail / 100 starts | Extra steps used | D1 | D1-7 |
|---|---|---|---|---|---|
| 3 | 1,004 | 23.6 | 0.45 | 22.8% | 41.8% |
| 5 | 694 | 22.5 | 0.80 | 20.7% | 39.3% |
| 10 | 715 | 24.4 | 1.03 | 23.2% | 39.2% |
| 20 | 700 | 22.8 | 1.13 | 25.1% | 40.3% |

| iOS, initial extra steps | Players | Fail / 100 starts | Extra steps used | D1 | D1-7 |
|---|---|---|---|---|---|
| 3 | 607 | 30.9 | 0.51 | 15.5% | 32.1% |
| 5 | 451 | 23.7 | 0.73 | 21.7% | 37.0% |
| 10 | 424 | 32.7 | 1.07 | 21.9% | 37.3% |
| 20 | 458 | 27.9 | 1.34 | 19.4% | 37.1% |

| Android, ad frequency | Players | Fail / 100 starts | D1 | D1-7 |
|---|---|---|---|---|
| 2 | 720 | 25.3 | 22.5% | 41.0% |
| 4 | 745 | 21.7 | 24.8% | 41.9% |
| 8 | 711 | 25.4 | 23.9% | 41.4% |
| 16 | 761 | 23.3 | 22.9% | 39.7% |

| iOS, ad frequency | Players | Fail / 100 starts | D1 | D1-7 |
|---|---|---|---|---|
| 2 | 754 | 31.3 | 16.7% | 33.0% |
| 3 | 641 | 27.1 | 17.9% | 34.5% |
| 4 | 186 | 29.3 | 22.6% | 37.1% |
| 8 | 204 | 22.7 | 21.6% | 38.2% |
| 16 | 197 | 35.7 | 24.9% | 38.6% |

(Ad frequency 3 on Android has 10 players and is omitted.)

**Reading**

- **Initial extra steps, Android:** the mechanism is visible (extra steps used per player rises from 0.45 to 1.13 as the gift grows), but fail rate, D1 and D1-7 show no ordered pattern. The 4.4-point D1 spread between arms is about what sampling noise gives for 700 players per arm (roughly ±4.4 for one pair, and six pairs are compared). A player uses about one extra step against about 12 level starts, so a small dose is a plausible reason for no visible effect.
- **Initial extra steps, iOS:** the arm with 3 steps has the lowest D1 (15.5% vs 19-22%), but the pattern is not ordered (20 steps is below 5 and 10) and iOS arms are confounded with ad frequency. I do not interpret it.
- **Ad frequency, Android:** flat across arms.
- **Ad frequency, iOS:** the three newer arms (4, 8, 16) have higher D1 than values 2 and 3. Pooled, D1 is 23.0% (n=587) vs 17.3% (n=1,395), a difference of about 5.8 points with an interval of roughly ±3.9, and D1-7 is 38.0% vs 33.7% (difference 4.3, interval about ±4.6). This is a lead, not a finding: pooling was chosen after seeing the data, the newer arms are mostly recent installs, Android shows no such pattern, and I do not know what the values mean.

Overall, I find no consistent effect of initial extra steps or ad frequency on difficulty or return in this data, and one iOS lead worth a clean test. Caveats: the assignment rule is unknown, comparisons are observational, many arms are compared, and metrics other than D1 and D1-7 accumulate over each player's observed period, which differs by install date. `extra_steps_used` counts all modes, and about 70% of extra-step events carry level 0.

## Limitations

- **Observational data.** Comparisons are associations.
- **Survivorship.** Hard-level fail rates are measured on players who stayed (starters fall from 3,509 at level 1 to 275 at level 30).
- **Non-independent units.** The unit is player x level, so one player can appear in several rows and confidence intervals are optimistic.
- **Event semantics unverified.** When `level_start` and `level_retry` fire is not documented. Retry counts include voluntary replays, so post-fail behavior is derived from event order. `use_extra_steps` and `spend_virtual_currency` are almost identical per level and probably log the same action.
- **Level field on help events** is inferred to be a level number; level 0 corresponds to quickplay (finding 5).
- **Quickplay:** a few players generate most fails (one player has 6,435 on the L board), so board-level event rates are dominated by them and are not adjusted for it. Quickplay outcomes of the experiment-like groups are not analyzed.
- **Walk-away** considers level events only.
- **Experiment-like groups:** assignment rule unknown, iOS arms confounded with each other, many comparisons, and one pooled comparison chosen after seeing the data.
- **Not covered:** purchases beyond description and app-version effects.
- **Old, demo-grade data** (2018, device fields masked). Findings describe this dataset, not a current game.
- Cells with n < 30 are not interpreted.

## Adapting the method to match-based games

The same questions apply to a match-based game such as a shooter. This mapping is my assumption about how such games are instrumented and should be checked against a real schema.

| Flood-It! concept | Match-based equivalent (assumed) |
|---|---|
| Level start / complete / fail | Match start / win / loss |
| Replay within 10 min | Rematch or re-queue within 10 min |
| Difficulty curve | Win rate and loss streaks by map, mode or skill tier |
| Fail-count thresholds | Loss-streak length (for example 3+ in a row) |
| Heavy-tail players | Players stuck at a rank or tier |
| Session-size control | Matches per session as the confounder for retention |
| Extra steps, rewarded ads | Continues, boosts, revives |

## Repository layout

```
sql/        queries 01-22 (see header comment in each file)
data/       BigQuery result CSVs used by the charts
figures/    the three charts
frustration_charts.py
requirements.txt
```

## Reproduce

1. Run the SQL files in BigQuery against the public dataset.
2. Export the results of `03`, `04` and `06` as CSV into `data/` (see `data/README.md`).
3. `pip install -r requirements.txt && python frustration_charts.py` from the repo root.
