
import os
from pathlib import Path

import psycopg
from psycopg.rows import dict_row
from dotenv import load_dotenv


load_dotenv(Path(__file__).with_name(".env"))

DB_HOST = os.getenv("DB_HOST", "127.0.0.1")
DB_NAME = os.getenv("DB_NAME", "restaurant")
DB_USER = os.getenv("DB_USER", "postgres")
DB_PASSWORD = os.environ["DB_PASSWORD"]

DB_PORTS = {
    0: int(os.getenv("DB_CENTRAL_PORT", "5433")),
    1: int(os.getenv("DB_NODE1_PORT", "5434")),
    2: int(os.getenv("DB_NODE2_PORT", "5435")),
}


def get_connection(node_id: int = 0):
    if node_id not in DB_PORTS:
        raise ValueError(f"Unknown database node: {node_id}")

    return psycopg.connect(
        host=DB_HOST,
        port=DB_PORTS[node_id],
        dbname=DB_NAME,
        user=DB_USER,
        password=DB_PASSWORD,
        row_factory=dict_row,
        connect_timeout=5,
    )


def check_connection(node_id: int):
    with get_connection(node_id) as conn:
        with conn.cursor() as cur:
            cur.execute("""
                SELECT
                    current_database() AS database,
                    version() AS version,
                    current_setting('wal_level') AS wal_level
            """)
            return cur.fetchone()
