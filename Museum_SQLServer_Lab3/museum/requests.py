"""Выборки по музейному каталогу, местам размещения и выставкам."""

from datetime import date

from sqlmodel import Session, col, select

from .models import Collection, Exhibition, ExhibitionObject, Location, MuseumObject


def find_object_by_inventory_number(session: Session, inventory_number: str):
    """Карточка предмета, коллекция и текущее место или None."""
    statement = (
        select(MuseumObject, Collection, Location)
        .join(Collection, MuseumObject.collection_id == Collection.collection_id)
        .join(Location, MuseumObject.location_id == Location.location_id)
        .where(MuseumObject.inventory_number == inventory_number.strip())
    )
    return session.exec(statement).one_or_none()


def get_collection_objects(session: Session, collection_id: int):
    """Предметы выбранной коллекции."""
    statement = (
        select(MuseumObject)
        .where(MuseumObject.collection_id == collection_id)
        .order_by(MuseumObject.inventory_number)
    )
    return session.exec(statement).all()


def get_objects_at_location(session: Session, location_code: str):
    """Предметы, которые сейчас числятся в указанном месте."""
    statement = (
        select(MuseumObject)
        .join(Location, MuseumObject.location_id == Location.location_id)
        .where(Location.code == location_code.strip())
        .order_by(MuseumObject.inventory_number)
    )
    return session.exec(statement).all()


def get_exhibition_objects(
    session: Session, exhibition_id: int, on_date: date | None = None
):
    """Состав выставки с коллекциями и сроками показа, при необходимости на дату."""
    statement = (
        select(MuseumObject, Collection, ExhibitionObject)
        .join(ExhibitionObject, MuseumObject.object_id == ExhibitionObject.object_id)
        .join(Collection, MuseumObject.collection_id == Collection.collection_id)
        .where(ExhibitionObject.exhibition_id == exhibition_id)
        .order_by(MuseumObject.inventory_number)
    )
    if on_date is not None:
        statement = statement.where(
            ExhibitionObject.display_from <= on_date,
            ExhibitionObject.display_to >= on_date,
        )
    return session.exec(statement).all()


def get_object_exhibitions(session: Session, object_id: int):
    """Сведения о выставках, в состав которых включён предмет."""
    statement = (
        select(Exhibition, Location, ExhibitionObject)
        .join(ExhibitionObject, Exhibition.exhibition_id == ExhibitionObject.exhibition_id)
        .join(Location, Exhibition.hall_id == Location.location_id)
        .where(ExhibitionObject.object_id == object_id)
        .order_by(ExhibitionObject.display_from, col(Exhibition.exhibition_id))
    )
    return session.exec(statement).all()
