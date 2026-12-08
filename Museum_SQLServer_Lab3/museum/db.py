"""Подключение к SQL Server Express с проверкой подлинности Windows."""

from sqlalchemy.engine import Engine, URL
from sqlmodel import create_engine


DEFAULT_SERVER = r".\SQLEXPRESS"
DATABASE_NAME = "MuseumLab3"
ODBC_DRIVER = "ODBC Driver 18 for SQL Server"


def make_engine(server: str = DEFAULT_SERVER) -> Engine:
    """Создать подключение к локальному учебному экземпляру SQL Server."""
    url = URL.create(
        "mssql+pyodbc",
        host=server,
        database=DATABASE_NAME,
        query={
            "driver": ODBC_DRIVER,
            "Encrypt": "yes",
            "TrustServerCertificate": "yes",
        },
    )
    return create_engine(url, connect_args={"timeout": 8})
