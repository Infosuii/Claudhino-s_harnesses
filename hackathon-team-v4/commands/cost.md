---
description: Usage so far - this clone by model, and the team
---
Run `hk cost` and `hk cost --team` and report in at most 4 lines. If a budget is set (`hk config get budget_usd` is above 0), say how much is left. If usage looks high, run `hk cost --why` (it reads Claude Code's session logs, so it costs no tokens) and pass on its first one or two suggestions as they are; the usual one is the context: `/compact` now, and `hk config set context_cap=200k` so sessions compact by themselves.
