def status_changed(store, mailer, parcel, status):
    mailer.send(parcel.owner, f"Your parcel is now {status}")
    store.record_notification(parcel.id, status)
