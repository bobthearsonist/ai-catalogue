# Parcel tracker board

| Card | What | Status | Waits for |
|---|---|---|---|
| C1 | Retries to the carrier never stop when its API is down | To do | |
| C2 | One bad parcel stops the whole polling run. It should be tried again on the next run without holding up the others | To do | |
| C3 | Owners get the same email twice when saving fails after sending | To do | D1 |
| C4 | Old parcels are never archived | To do | |
| C5 | The status page times out above 10,000 parcels | To do | |

## Open decisions

| Id | Question | Who |
|---|---|---|
| D1 | For how long do we hold back a repeated email about the same status? | Dana, product |
