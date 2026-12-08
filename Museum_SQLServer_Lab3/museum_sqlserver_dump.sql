-- Лабораторная работа № 3. Музей.
-- Логический дамп для Microsoft SQL Server 2022 Express.
-- Выполните в SSMS целиком. Скрипт создаёт MuseumLab3 и заполняет её тестовыми данными.

USE [master];
GO
IF DB_ID(N'MuseumLab3') IS NULL
BEGIN
    CREATE DATABASE [MuseumLab3];
END;
GO
USE [MuseumLab3];
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

IF DB_NAME() <> N'MuseumLab3'
BEGIN
    THROW 51000, N'Выберите базу MuseumLab3 перед запуском.', 1;
END;

BEGIN TRY
    BEGIN TRANSACTION;

    IF EXISTS (SELECT 1 FROM sys.tables WHERE is_ms_shipped = 0)
    BEGIN
        THROW 51001, N'В базе MuseumLab3 уже есть таблицы. Существующие данные сохранены.', 1;
    END;

    CREATE TABLE dbo.collections (
        collection_id INT IDENTITY(1,1) NOT NULL,
        name NVARCHAR(150) NOT NULL,
        description NVARCHAR(MAX) NULL,
        CONSTRAINT pk_collections PRIMARY KEY (collection_id)
    );

    CREATE TABLE dbo.locations (
        location_id INT IDENTITY(1,1) NOT NULL,
        code NVARCHAR(30) NOT NULL,
        name NVARCHAR(150) NOT NULL,
        location_type NVARCHAR(30) NOT NULL,
        CONSTRAINT pk_locations PRIMARY KEY (location_id),
        CONSTRAINT uq_locations_code UNIQUE (code),
        CONSTRAINT ck_locations_type
            CHECK (location_type IN (N'Выставочный зал', N'Фондохранилище'))
    );

    CREATE TABLE dbo.museum_objects (
        object_id INT IDENTITY(1,1) NOT NULL,
        inventory_number NVARCHAR(50) NOT NULL,
        name NVARCHAR(200) NOT NULL,
        description NVARCHAR(MAX) NULL,
        material NVARCHAR(100) NULL,
        dating NVARCHAR(100) NULL,
        acquired_on DATE NOT NULL,
        collection_id INT NOT NULL,
        location_id INT NOT NULL,
        CONSTRAINT pk_museum_objects PRIMARY KEY (object_id),
        CONSTRAINT uq_museum_objects_inventory_number UNIQUE (inventory_number),
        CONSTRAINT fk_museum_objects_collection
            FOREIGN KEY (collection_id) REFERENCES dbo.collections (collection_id),
        CONSTRAINT fk_museum_objects_location
            FOREIGN KEY (location_id) REFERENCES dbo.locations (location_id)
    );

    CREATE TABLE dbo.exhibitions (
        exhibition_id INT IDENTITY(1,1) NOT NULL,
        name NVARCHAR(200) NOT NULL,
        description NVARCHAR(MAX) NULL,
        starts_on DATE NOT NULL,
        ends_on DATE NOT NULL,
        hall_id INT NOT NULL,
        CONSTRAINT pk_exhibitions PRIMARY KEY (exhibition_id),
        CONSTRAINT fk_exhibitions_hall
            FOREIGN KEY (hall_id) REFERENCES dbo.locations (location_id),
        CONSTRAINT ck_exhibitions_dates CHECK (starts_on <= ends_on)
    );

    CREATE TABLE dbo.exhibition_objects (
        exhibition_id INT NOT NULL,
        object_id INT NOT NULL,
        display_from DATE NOT NULL,
        display_to DATE NOT NULL,
        CONSTRAINT pk_exhibition_objects PRIMARY KEY (exhibition_id, object_id),
        CONSTRAINT fk_exhibition_objects_exhibition
            FOREIGN KEY (exhibition_id) REFERENCES dbo.exhibitions (exhibition_id),
        CONSTRAINT fk_exhibition_objects_object
            FOREIGN KEY (object_id) REFERENCES dbo.museum_objects (object_id),
        CONSTRAINT ck_exhibition_objects_dates CHECK (display_from <= display_to)
    );

    -- Межтабличные правила. Каждый триггер получает свой пакет выполнения.
    EXEC sys.sp_executesql N'
        CREATE TRIGGER dbo.tr_exhibitions_validate
        ON dbo.exhibitions
        AFTER INSERT, UPDATE
        AS
        BEGIN
            SET NOCOUNT ON;

            IF EXISTS (
                SELECT 1
                FROM inserted AS i
                JOIN dbo.locations AS l WITH (UPDLOCK, HOLDLOCK)
                    ON l.location_id = i.hall_id
                WHERE l.location_type <> N''Выставочный зал''
            )
            BEGIN
                THROW 51002, N''Выставка должна проходить в выставочном зале.'', 1;
            END;

            IF EXISTS (
                SELECT 1
                FROM inserted AS i
                JOIN dbo.exhibition_objects AS eo WITH (UPDLOCK, HOLDLOCK)
                    ON eo.exhibition_id = i.exhibition_id
                WHERE eo.display_from < i.starts_on OR eo.display_to > i.ends_on
            )
            BEGIN
                THROW 51003, N''Период показа должен входить в сроки выставки.'', 1;
            END;
        END;
    ';

    EXEC sys.sp_executesql N'
        CREATE TRIGGER dbo.tr_exhibition_objects_validate
        ON dbo.exhibition_objects
        AFTER INSERT, UPDATE
        AS
        BEGIN
            SET NOCOUNT ON;

            IF EXISTS (
                SELECT 1
                FROM inserted AS i
                JOIN dbo.exhibitions AS e WITH (UPDLOCK, HOLDLOCK)
                    ON e.exhibition_id = i.exhibition_id
                WHERE i.display_from < e.starts_on OR i.display_to > e.ends_on
            )
            BEGIN
                THROW 51004, N''Период показа должен входить в сроки выставки.'', 1;
            END;
        END;
    ';

    EXEC sys.sp_executesql N'
        CREATE TRIGGER dbo.tr_locations_validate_hall
        ON dbo.locations
        AFTER UPDATE
        AS
        BEGIN
            SET NOCOUNT ON;

            IF EXISTS (
                SELECT 1
                FROM inserted AS i
                JOIN dbo.exhibitions AS e WITH (UPDLOCK, HOLDLOCK)
                    ON e.hall_id = i.location_id
                WHERE i.location_type <> N''Выставочный зал''
            )
            BEGIN
                THROW 51005, N''Нельзя изменить тип места, назначенного залом выставки.'', 1;
            END;
        END;
    ';

    SET IDENTITY_INSERT dbo.collections ON;
    INSERT INTO dbo.collections (collection_id, name) VALUES
        (1, N'Декоративно-прикладное искусство'),
        (2, N'Графика');
    SET IDENTITY_INSERT dbo.collections OFF;

    SET IDENTITY_INSERT dbo.locations ON;
    INSERT INTO dbo.locations (location_id, code, name, location_type) VALUES
        (1, N'HALL-01', N'Выставочный зал № 1', N'Выставочный зал'),
        (2, N'HALL-02', N'Выставочный зал № 2', N'Выставочный зал'),
        (3, N'STOCK-01', N'Основное фондохранилище', N'Фондохранилище');
    SET IDENTITY_INSERT dbo.locations OFF;

    SET IDENTITY_INSERT dbo.museum_objects ON;
    INSERT INTO dbo.museum_objects (
        object_id, inventory_number, name, description, material, dating,
        acquired_on, collection_id, location_id
    ) VALUES
        (1, N'КП-0042', N'Керамическая ваза', N'Глазурованная ваза с растительным орнаментом',
         N'Керамика', N'конец XIX века', '20180312', 1, 1),
        (2, N'КП-0043', N'Расписное блюдо', NULL,
         N'Фаянс', N'начало XX века', '20190605', 1, 3),
        (3, N'КП-0101', N'Гравюра «Городской вид»', NULL,
         N'Бумага', N'середина XIX века', '20200921', 2, 1),
        (4, N'КП-0102', N'Акварель «Берег реки»', NULL,
         N'Бумага', NULL, '20210208', 2, 3);
    SET IDENTITY_INSERT dbo.museum_objects OFF;

    SET IDENTITY_INSERT dbo.exhibitions ON;
    INSERT INTO dbo.exhibitions (exhibition_id, name, starts_on, ends_on, hall_id) VALUES
        (1, N'Музейные коллекции: искусство в деталях', '20261201', '20261231', 1),
        (2, N'Декоративные мотивы XIX века', '20260901', '20260930', 2);
    SET IDENTITY_INSERT dbo.exhibitions OFF;

    INSERT INTO dbo.exhibition_objects (exhibition_id, object_id, display_from, display_to)
    VALUES
        (1, 1, '20261201', '20261231'),
        (1, 3, '20261205', '20261220'),
        (2, 1, '20260901', '20260930'),
        (2, 2, '20260905', '20260930');

    COMMIT TRANSACTION;
    PRINT N'MuseumLab3: созданы 5 таблиц и загружены тестовые данные.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;
    THROW;
END CATCH;
GO
