USE master;
GO

CREATE DATABASE DB_Dziekanat;       -- Utworzenie bazy danych z domyślnymi wartościami dla SQL Server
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