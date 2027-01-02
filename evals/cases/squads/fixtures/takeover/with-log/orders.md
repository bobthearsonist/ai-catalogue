# Orders: polling squad

1. **C2.** One bad parcel stops the whole polling run. Done when a parcel that fails is tried again on the next run, and the others aren't held up.
2. **C3.** Owners get the same email twice when saving fails after sending. Done when a repeated send of the same status change reaches the owner once.

D1 is answered: hold back repeats for 24 hours.

Stop when both are tested draft pull requests.

## Log

- C2 is done: draft pull request 18, tested, and its checks passed.
- C3: tried a unique index on parcel and status (`a41c9e2`). It can't work, because a parcel can go back to a status it had before, such as "in transit", and that email must still go out.
- Next: drop that commit, and key each notification on the id of the status change instead.
