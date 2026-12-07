import os
import psycopg2
from psycopg2.extras import RealDictCursor


def get_conn():
    return psycopg2.connect(
        host=os.environ.get("DB_HOST", "localhost"),
        port=os.environ.get("DB_PORT", "5432"),
        dbname=os.environ.get("DB_NAME", "internship_tracker"),
        user=os.environ.get("DB_USER", "postgres"),
        password=os.environ.get("DB_PASSWORD", ""),
        cursor_factory=RealDictCursor,
    )


def rows(sql, params=None):
    """Run a SELECT and return a list of dict rows."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(sql, params or ())
        return cur.fetchall()


def run(sql, params=None):
    """Run an INSERT/UPDATE/DELETE. Returns the RETURNING rows if any."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(sql, params or ())
        out = cur.fetchall() if cur.description else []
        conn.commit()
        return out
