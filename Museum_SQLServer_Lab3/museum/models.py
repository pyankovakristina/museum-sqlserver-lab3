"""Модели пяти таблиц базы MuseumLab3 в Microsoft SQL Server."""

from datetime import date

from sqlalchemy import CheckConstraint
from sqlalchemy.dialects.mssql import DATE, NVARCHAR
from sqlmodel import Field, SQLModel


class Collection(SQLModel, table=True):
    __tablename__ = "collections"
    __table_args__ = {"schema": "dbo"}

    collection_id: int | None = Field(default=None, primary_key=True)
    name: str = Field(sa_type=NVARCHAR(150))
    description: str | None = Field(default=None, sa_type=NVARCHAR())


class Location(SQLModel, table=True):
    __tablename__ = "locations"
    __table_args__ = (
        CheckConstraint(
            "location_type IN (N'Выставочный зал', N'Фондохранилище')",
            name="ck_locations_type",
        ),
        {"schema": "dbo", "implicit_returning": False},
    )

    location_id: int | None = Field(default=None, primary_key=True)
    code: str = Field(sa_type=NVARCHAR(30), unique=True)
    name: str = Field(sa_type=NVARCHAR(150))
    location_type: str = Field(sa_type=NVARCHAR(30))


class MuseumObject(SQLModel, table=True):
    __tablename__ = "museum_objects"
    __table_args__ = {"schema": "dbo"}

    object_id: int | None = Field(default=None, primary_key=True)
    inventory_number: str = Field(sa_type=NVARCHAR(50), unique=True)
    name: str = Field(sa_type=NVARCHAR(200))
    description: str | None = Field(default=None, sa_type=NVARCHAR())
    material: str | None = Field(default=None, sa_type=NVARCHAR(100))
    dating: str | None = Field(default=None, sa_type=NVARCHAR(100))
    acquired_on: date = Field(sa_type=DATE)
    collection_id: int = Field(foreign_key="dbo.collections.collection_id")
    location_id: int = Field(foreign_key="dbo.locations.location_id")


class Exhibition(SQLModel, table=True):
    __tablename__ = "exhibitions"
    __table_args__ = (
        CheckConstraint("starts_on <= ends_on", name="ck_exhibitions_dates"),
        {"schema": "dbo", "implicit_returning": False},
    )

    exhibition_id: int | None = Field(default=None, primary_key=True)
    name: str = Field(sa_type=NVARCHAR(200))
    description: str | None = Field(default=None, sa_type=NVARCHAR())
    starts_on: date = Field(sa_type=DATE)
    ends_on: date = Field(sa_type=DATE)
    hall_id: int = Field(foreign_key="dbo.locations.location_id")


class ExhibitionObject(SQLModel, table=True):
    __tablename__ = "exhibition_objects"
    __table_args__ = (
        CheckConstraint("display_from <= display_to", name="ck_exhibition_objects_dates"),
        {"schema": "dbo", "implicit_returning": False},
    )

    exhibition_id: int = Field(foreign_key="dbo.exhibitions.exhibition_id", primary_key=True)
    object_id: int = Field(foreign_key="dbo.museum_objects.object_id", primary_key=True)
    display_from: date = Field(sa_type=DATE)
    display_to: date = Field(sa_type=DATE)
