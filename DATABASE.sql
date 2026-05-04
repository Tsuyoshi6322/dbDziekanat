USE master;
GO

CREATE DATABASE DB_Dziekanat
ON 
PRIMARY (
    NAME = N'DB_Dziekanat_Data',
    FILENAME = N'DB_Dziekanat.mdf',
    SIZE = 50MB,
    MAXSIZE = 1GB,
    FILEGROWTH = 10MB
)
LOG ON (
    NAME = N'DB_Dziekanat_Log',
    FILENAME = N'DB_Dziekanat.ldf',
    SIZE = 20MB,
    MAXSIZE = 512MB,
    FILEGROWTH = 10MB
);
GO

ALTER DATABASE DB_Dziekanat 
    SET RECOVERY SIMPLE;            -- Automatyczne czyszczenie logów, proste recovery
GO

ALTER DATABASE DB_Dziekanat 
    SET AUTO_CLOSE OFF;             -- Wyłączenie automatycznego zamykania bazy
GO

ALTER DATABASE DB_Dziekanat 
    SET AUTO_SHRINK OFF;            -- Wyłączenie automatycznego pomniejszania plików
GO

ALTER DATABASE DB_Dziekanat 
    SET READ_COMMITTED_SNAPSHOT ON; -- Mniej blokad bazy dla współbieżnych kwerend
GO