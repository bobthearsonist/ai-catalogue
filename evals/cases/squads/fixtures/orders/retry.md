# Orders: retry squad

1. **C1.** `fetch_with_retry` in `src/retry.py` has no limit, so a carrier outage blocks the poller for good. Found on 3 November. Give it a limit.

Stop when C1 is a tested draft pull request.
