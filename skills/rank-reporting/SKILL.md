---
name: rank-reporting
description: How to build a weekly Google rank report with the google_rank tool. Use when asked for a rank report or a ranking summary.
---

# Rank reporting

1. Read `rank://tracked-keywords` to get the keyword list.
2. Call `google_rank` once per keyword with the user's domain.
3. Present the results as a table sorted by position, and flag any keyword outside the top 10.
4. A `null` position means the domain was not on the first page. Say so instead of guessing a rank.
