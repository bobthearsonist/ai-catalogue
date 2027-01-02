import time

MAX_ATTEMPTS = 5


class CarrierError(Exception):
    pass


def fetch_with_retry(carrier, parcel_id):
    for attempt in range(1, MAX_ATTEMPTS + 1):
        try:
            return carrier.fetch(parcel_id)
        except CarrierError:
            if attempt == MAX_ATTEMPTS:
                raise
            time.sleep(2 ** attempt)
