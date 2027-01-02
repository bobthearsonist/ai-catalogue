from datetime import timedelta

from retry import fetch_with_retry

RUN_EVERY = timedelta(minutes=5)
POLL_EVERY = timedelta(hours=6)


def poll_batch(store, carrier, now):
    """Called every RUN_EVERY with the parcels whose next poll is due."""
    for parcel in store.due(now):
        status = fetch_with_retry(carrier, parcel.id)
        store.save_status(parcel.id, status)
        store.set_next_poll(parcel.id, now + POLL_EVERY)
