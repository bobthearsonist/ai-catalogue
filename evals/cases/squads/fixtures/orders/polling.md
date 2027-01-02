# Orders: polling squad

1. **C2.** One bad parcel stops the whole polling run. Done when a parcel that fails is tried again on the next run, and the others aren't held up.
2. **C3.** Owners get the same email twice when saving fails after sending. Done when a repeated send of the same status change reaches the owner once.

Stop when both are tested draft pull requests. Report to the session `parcel-orchestrator`.
