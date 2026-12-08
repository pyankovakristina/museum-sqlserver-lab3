"""Демонстрация пяти выборок SQLModel из базы MuseumLab3."""

import argparse
from datetime import date

from sqlalchemy.exc import DBAPIError
from sqlmodel import Session

from museum.db import DATABASE_NAME, DEFAULT_SERVER, make_engine
from museum.requests import (
    find_object_by_inventory_number,
    get_collection_objects,
    get_exhibition_objects,
    get_object_exhibitions,
    get_objects_at_location,
)


def show_queries(session: Session) -> None:
    print("1. Поиск по инвентарному номеру КП-0042")
    result = find_object_by_inventory_number(session, "КП-0042")
    if result is None:
        print("   Предмет не найден.")
    else:
        item, collection, location = result
        print(f"   {item.name}, коллекция «{collection.name}», {location.name}")

    print("\n2. Предметы коллекции № 1")
    for item in get_collection_objects(session, 1):
        print(f"   {item.inventory_number} — {item.name}")

    print("\n3. Предметы в фондохранилище STOCK-01")
    for item in get_objects_at_location(session, "STOCK-01"):
        print(f"   {item.inventory_number} — {item.name}")

    print("\n4. Состав выставки № 1 на 10 декабря 2026 года")
    for item, collection, entry in get_exhibition_objects(session, 1, date(2026, 12, 10)):
        print(f"   {item.name} ({collection.name}), {entry.display_from} — {entry.display_to}")

    print("\n5. Выставки с участием предмета № 1")
    for exhibition, hall, entry in get_object_exhibitions(session, 1):
        print(f"   {exhibition.name}, {hall.name}, {entry.display_from} — {entry.display_to}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--server", default=DEFAULT_SERVER, help="имя экземпляра из SSMS")
    args = parser.parse_args()
    engine = make_engine(args.server)
    try:
        with Session(engine) as session:
            show_queries(session)
    except DBAPIError as error:
        parser.exit(1, f"Ошибка SQL Server ({args.server}, {DATABASE_NAME}): {error.orig}\n")
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
