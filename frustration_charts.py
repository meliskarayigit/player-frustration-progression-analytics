"""
Player Frustration & Progression Analytics - Flood-It! (Firebase public dataset)

Reads the BigQuery result CSVs in data/ and writes 4 figures to figures/.
Run from the repository root:  python frustration_charts.py
"""
from pathlib import Path
import pandas as pd
import matplotlib.pyplot as plt

DATA = Path("data")
OUT = Path("figures")
OUT.mkdir(exist_ok=True)

plt.rcParams.update({
    "figure.dpi": 130, "axes.spines.top": False, "axes.spines.right": False,
    "axes.grid": True, "grid.alpha": 0.25, "font.size": 10,
})
BLUE, RED, GREY, ORANGE = "#2f6fb0", "#c0392b", "#b8bcc2", "#e08e0b"

# ------------------------------------------------------------------ DATA
def read_csv(name, required):
    """Read a BigQuery/Excel CSV export robustly.

    Handles a UTF-8 BOM, comma or semicolon delimiters, decimal commas and
    stray spaces/case differences in column names.
    """
    df = pd.read_csv(DATA / name, sep=None, engine="python", encoding="utf-8-sig")
    df.columns = df.columns.str.strip().str.lower()
    for col in df.columns:  # "27,6" -> 27.6 when Excel saved decimal commas
        if not pd.api.types.is_numeric_dtype(df[col]):
            try:
                df[col] = pd.to_numeric(df[col].str.replace(",", ".", regex=False))
            except (ValueError, AttributeError):
                pass
    missing = [c for c in required if c not in df.columns]
    if missing:
        raise SystemExit(f"{name}: missing columns {missing}. Found: {list(df.columns)}")
    return df


# sql/03_level_summary.sql. Levels 0 and 31 are logging artifacts -> excluded.
lv = read_csv("03_level_summary.csv",
              ["level_number", "unique_players", "total_starts", "total_failures"])
lv = lv[lv.level_number.between(1, 30)].rename(columns={"level_number": "level"})
lv["fail_per_100_starts"] = lv.total_failures / lv.total_starts * 100
lv["starts_per_player"] = lv.total_starts / lv.unique_players

# sql/04_post_fail_behavior.sql
pf = read_csv("04_post_fail_behavior.csv",
              ["level_number", "fails", "retried_within_10min", "walked_away_30min"]
              ).rename(columns={"level_number": "level"})
pf["retry_pct"] = pf.retried_within_10min / pf.fails * 100
pf["walk_pct"] = pf.walked_away_30min / pf.fails * 100

# sql/06_session_intensity_control.sql
sess = read_csv("06_session_intensity_control.csv",
                ["session_size", "fail_share", "player_levels", "pct_active_d1"])
sess["session"] = sess.session_size.str.replace(r"^\w\) ", "", regex=True)

# ------------------------------------------------------------------ FIG 1
fig, ax = plt.subplots(figsize=(11, 5))
hot = set(lv[lv.fail_per_100_starts >= 35].level)
ax.bar(lv.level, lv.fail_per_100_starts, color=[RED if l in hot else BLUE for l in lv.level])
ax.set_ylim(0, 75)
ax.set_xlabel("Level")
ax.set_ylabel("Fail events per 100 starts")
ax.set_xticks(list(lv.level))
ax2 = ax.twinx()
ax2.plot(lv.level, lv.starts_per_player, color=ORANGE, marker="o", ms=4, lw=1.6)
ax2.set_ylabel("Starts per player (orange line)")
ax2.set_ylim(0, 11)
ax2.grid(False)
ax2.spines["right"].set_visible(True)
for l in hot:
    r = lv[lv.level == l].iloc[0]
    ax.text(l, 1.5, f"{r.fail_per_100_starts:.0f}%",
            ha="center", va="bottom", fontsize=8, color="white", fontweight="bold")
ax.set_title("Difficulty comes in blocks (red = 35+ fail events per 100 starts)")
fig.text(0.01, 0.01, "Source: Firebase Flood-It! public dataset, progressive mode. Levels 0 and 31 excluded (logging artifacts).",
         fontsize=8, color="gray")
fig.tight_layout(rect=(0, 0.03, 1, 1))
fig.savefig(OUT / "01_level_difficulty.png")

# ------------------------------------------------------------------ FIG 2
d = pf[pf.fails >= 50].sort_values("level")  # small n is misleading
fig, ax = plt.subplots(figsize=(14, 5))
x = range(len(d))
w = 0.4
ax.bar([i - w / 2 for i in x], d.retry_pct, w, color=BLUE, label="Replayed same level within 10 min")
ax.bar([i + w / 2 for i in x], d.walk_pct, w, color=GREY, label="No level activity for 30+ min")
ax.set_xticks(list(x))
ax.set_xticklabels([f"L{int(l)}\n(n={int(f)})" for l, f in zip(d.level, d.fails)], fontsize=7)
ax.set_ylabel("Share of fails (%)")
ax.set_title("After a fail: most players replay within 10 minutes; the walk-away share is similar across levels")
ax.legend(frameon=False)
fig.text(0.01, 0.01, "n = fails. Levels with 50+ fails only. 'No activity' uses level events only; players browsing menus count as away.",
         fontsize=8, color="gray")
fig.tight_layout(rect=(0, 0.03, 1, 1))
fig.savefig(OUT / "02_post_fail_behavior.png")

# ------------------------------------------------------------------ FIG 3
order = ["1-2 starts", "3-5 starts", "6+ starts"]
s = sess[sess.session.isin(order)
         & sess.fail_share.isin(["high fail share", "low fail share"])
         & (sess.player_levels >= 30)]  # cells with n < 30 are not interpreted
fig, ax = plt.subplots(figsize=(8, 5))
w = 0.38
for j, (share, col) in enumerate([("high fail share", RED), ("low fail share", BLUE)]):
    sub = s[s.fail_share == share].set_index("session").reindex(order)
    pos = [i + (j - 0.5) * w for i in range(3)]
    # 95% CI, treating player-levels as independent (optimistic)
    ci = 196 * ((sub.pct_active_d1 / 100) * (1 - sub.pct_active_d1 / 100) / sub.player_levels) ** 0.5
    bars = ax.bar(pos, sub.pct_active_d1, w, color=col, label=share,
                  yerr=ci, error_kw={"elinewidth": 1, "capsize": 3, "ecolor": "#444"})
    for b, n, v, e in zip(bars, sub.player_levels, sub.pct_active_d1, ci):
        if pd.notna(v):
            ax.text(b.get_x() + b.get_width() / 2, v + e + 0.8, f"{v:.1f}%\nn={int(n)}",
                    ha="center", fontsize=8)
ax.set_xticks(range(3))
ax.set_xticklabels(order)
ax.set_xlabel("Starts on that level on the first-fail day")
ax.set_ylabel("Active next day (%)")
ax.set_ylim(0, 62)
ax.set_title("Next-day return rises with session size; fail share shows no detectable effect")
ax.legend(frameon=False, title="Fail share (fails / starts >= 0.5)")
fig.text(0.01, 0.01, "Error bars: 95% CI treating player-levels as independent (optimistic). Cells with n < 30 omitted.",
         fontsize=8, color="gray")
fig.tight_layout(rect=(0, 0.03, 1, 1))
fig.savefig(OUT / "03_session_intensity_control.png")

# ------------------------------------------------------------------ FIG 4
# sql/17_quickplay_board_summary.sql and sql/19_quickplay_fail_concentration.sql
qb = read_csv("17_quickplay_board_summary.csv",
              ["board", "starters", "failers", "fail_events_per_100_starts"])
qc = read_csv("19_quickplay_fail_concentration.csv",
              ["board", "top1pct_share_of_fails", "top10pct_share_of_fails"])
boards = ["S", "M", "L"]
qb = qb.set_index("board").reindex(boards)
qc = qc.set_index("board").reindex(boards)
qb["failer_pct"] = qb.failers / qb.starters * 100

fig, (a1, a2) = plt.subplots(1, 2, figsize=(12, 5))
w = 0.38
x = list(range(3))
labels = [f"{b}\n({int(n):,} starters)" for b, n in zip(boards, qb.starters)]

bars1 = a1.bar([i - w / 2 for i in x], qb.fail_events_per_100_starts, w, color=RED,
               label="Fail events per 100 starts")
bars2 = a1.bar([i + w / 2 for i in x], qb.failer_pct, w, color=BLUE,
               label="Players who failed at least once (% of starters)")
for b in list(bars1) + list(bars2):
    a1.text(b.get_x() + b.get_width() / 2, b.get_height() + 1, f"{b.get_height():.0f}",
            ha="center", fontsize=8)
a1.set_xticks(x)
a1.set_xticklabels(labels)
a1.set_ylim(0, 95)
a1.set_title("Fail rate by events rises with board size;\nthe share of players who fail does not", fontsize=10)
a1.legend(frameon=False, loc="upper left", fontsize=8)

bars3 = a2.bar([i - w / 2 for i in x], qc.top1pct_share_of_fails, w, color=RED, label="Top 1% of players")
bars4 = a2.bar([i + w / 2 for i in x], qc.top10pct_share_of_fails, w, color=GREY, label="Top 10% of players")
for b in list(bars3) + list(bars4):
    a2.text(b.get_x() + b.get_width() / 2, b.get_height() + 1, f"{b.get_height():.0f}%",
            ha="center", fontsize=8)
a2.set_xticks(x)
a2.set_xticklabels(boards)
a2.set_ylim(0, 115)
a2.set_ylabel("Share of all fails on that board (%)")
a2.set_title("A few players generate most quickplay fails", fontsize=10)
a2.legend(frameon=False, loc="upper left", fontsize=8)

fig.text(0.01, 0.01, "Quickplay mode, boards S / M / L. Players ranked by fails on the board.",
         fontsize=8, color="gray")
fig.tight_layout(rect=(0, 0.03, 1, 1))
fig.savefig(OUT / "04_quickplay_boards_and_concentration.png")

print("Saved 4 figures to figures/")
