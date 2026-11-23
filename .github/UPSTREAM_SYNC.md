# Automatic upstream sync

This fork merges `CriticalRegion/Claudhino-s_harnesses:main` into its own `main`
at minute 17 of each hour (UTC). GitHub may delay scheduled runs. Run it anytime
from **Actions → Sync upstream → Run workflow**.

The workflow preserves commits made in this fork and never force pushes. If a
merge conflicts, it fails without updating main. Resolve the conflict on `main`,
then rerun the workflow. Failures appear in Actions and use your GitHub
notification preferences. Other branches, tags, releases and issues are not
synchronized.

The sync uses only GitHub's built-in, short-lived `GITHUB_TOKEN`, with repository
contents write permission. There are no deploy keys, stored personal tokens or
custom secrets. A live permission test verified that GitHub's merge API can
import upstream workflow files with this token. The temporary test branch was
removed after the test. The sync performs server-side merges and does not run
upstream installers or hooks. Sync commits made with `GITHUB_TOKEN` do not
trigger additional push workflows automatically.

After 30 days without a new commit, the workflow creates an empty keepalive
commit to prevent GitHub's 60-day inactivity timeout for scheduled workflows.
It uses a normal, non-forced ref update so concurrent user changes are preserved.

To stop syncing, disable **Sync upstream** in Actions.
