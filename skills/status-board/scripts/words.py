"""The words the board shows, and how a board's `terms` replace them."""

TERMS = {
    "whole": "The whole", "pieces": "pieces", "items": "items", "before": "", "anytime": "Any time",
    "later": "later", "needs_you": "Decisions needed", "moving": "In flight or blocked", "ready": "Ready to start",
    "sessions": "Sessions", "other_row": "other", "impact": "impact",
}
LABELS = {"done": "done", "review": "in review", "active": "in progress", "todo": "to do", "blocked": "blocked",
          "parked": "parked", "dropped": "dropped", "unknown": "not read"}


def terms(data):
    out = {**TERMS, **data.get("terms", {})}
    out["before"] = out["before"] or f'Before the {out["pieces"]}'
    return out


def labels(data):
    return {**LABELS, **data.get("terms", {}).get("status", {})}
