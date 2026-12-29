# Architecture

The web site calls `booking` for appointments and `patients` for accounts. Both keep
their data in one PostgreSQL database, and only the service that owns a table writes
to it.
