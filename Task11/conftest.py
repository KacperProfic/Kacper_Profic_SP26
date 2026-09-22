import pytest
import psycopg2


DB_CONFIG = {
    "dbname": "dwh_src_hw_db",
    "user": "postgres",
    "password": "1337",
    "host": "localhost",
    "port": "5432"
}

@pytest.fixture(scope="session")
def db_connection():
    print("\nEstablishing DB connection")
    conn = psycopg2.connect(**DB_CONFIG)
    
    yield conn
    
    print("\nClosing DB connection")
    conn.close()

@pytest.fixture(scope="function")
def db_cursor(db_connection):
    cursor = db_connection.cursor()
    yield cursor
    cursor.close()