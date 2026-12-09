"""Database access for the claims app (Postgres, plain SQL with psycopg)."""

from contextlib import contextmanager

import psycopg
from psycopg.rows import dict_row

from app.settings import settings

SCHEMA = """
CREATE TABLE IF NOT EXISTS claims (
    id            SERIAL PRIMARY KEY,
    policy_number TEXT NOT NULL,
    customer_name TEXT NOT NULL,
    claim_type    TEXT NOT NULL,
    amount        NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
    description   TEXT NOT NULL DEFAULT '',
    status        TEXT NOT NULL DEFAULT 'submitted',
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
"""


@contextmanager
def get_conn():
    with psycopg.connect(settings.database_url, row_factory=dict_row, connect_timeout=3) as conn:
        # Make sure the table exists on every connection, not only at startup.
        # If the database is replaced by an empty one, the app keeps working
        # and simply shows no claims.
        conn.execute(SCHEMA)
        yield conn


def init_db() -> None:
    with get_conn() as conn:
        conn.execute(SCHEMA)


def db_is_reachable() -> bool:
    try:
        with get_conn() as conn:
            conn.execute("SELECT 1")
        return True
    except psycopg.Error:
        return False
