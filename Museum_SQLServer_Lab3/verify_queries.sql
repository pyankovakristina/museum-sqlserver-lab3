-- Пять проверочных выборок для запуска в SQL Server Management Studio.
USE [MuseumLab3];
GO
IF DB_NAME() <> N'MuseumLab3'
BEGIN
    THROW 51000, N'Сначала создайте базу MuseumLab3 из дампа.', 1;
END;
SET NOCOUNT ON;

-- 1. Карточка предмета, коллекция и текущее местонахождение.
SELECT mo.inventory_number, mo.name AS object_name, c.name AS collection, l.name AS location
FROM dbo.museum_objects AS mo
JOIN dbo.collections AS c ON c.collection_id = mo.collection_id
JOIN dbo.locations AS l ON l.location_id = mo.location_id
WHERE mo.inventory_number = N'КП-0042';

-- 2. Предметы коллекции № 1.
SELECT inventory_number, name AS object_name
FROM dbo.museum_objects
WHERE collection_id = 1
ORDER BY inventory_number;

-- 3. Предметы в фондохранилище STOCK-01.
SELECT mo.inventory_number, mo.name AS object_name
FROM dbo.museum_objects AS mo
JOIN dbo.locations AS l ON l.location_id = mo.location_id
WHERE l.code = N'STOCK-01'
ORDER BY mo.inventory_number;

-- 4. Состав выставки № 1 на контрольную дату.
DECLARE @show_date DATE = '20261210';

SELECT mo.inventory_number, mo.name AS object_name, c.name AS collection,
       eo.display_from, eo.display_to
FROM dbo.exhibition_objects AS eo
JOIN dbo.museum_objects AS mo ON mo.object_id = eo.object_id
JOIN dbo.collections AS c ON c.collection_id = mo.collection_id
WHERE eo.exhibition_id = 1
  AND @show_date BETWEEN eo.display_from AND eo.display_to
ORDER BY mo.inventory_number;

-- 5. Выставки с участием музейного предмета № 1.
SELECT e.name AS exhibition, l.name AS hall, eo.display_from, eo.display_to
FROM dbo.exhibition_objects AS eo
JOIN dbo.exhibitions AS e ON e.exhibition_id = eo.exhibition_id
JOIN dbo.locations AS l ON l.location_id = e.hall_id
WHERE eo.object_id = 1
ORDER BY eo.display_from, e.exhibition_id;
GO
