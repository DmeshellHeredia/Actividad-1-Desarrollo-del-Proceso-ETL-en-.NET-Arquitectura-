-- Script 01: crea las bases de datos y el usuario del ETL.
-- Antes de ejecutar, reemplazar CAMBIAR_PASSWORD_ETL por una contraseña real
-- (la misma que va en src/EtlServicio/appsettings.json).

CREATE DATABASE IF NOT EXISTS ventas_staging
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE DATABASE IF NOT EXISTS ventas_analitico
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- DROP es necesario en MySQL 8 para ejecutar TRUNCATE TABLE.
CREATE USER IF NOT EXISTS 'etl_usuario'@'localhost' IDENTIFIED BY 'CAMBIAR_PASSWORD_ETL';
GRANT SELECT, INSERT, UPDATE, DELETE, DROP ON ventas_staging.*   TO 'etl_usuario'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE, DROP ON ventas_analitico.* TO 'etl_usuario'@'localhost';
GRANT SELECT                               ON ventas_externa.*   TO 'etl_usuario'@'localhost';

FLUSH PRIVILEGES;

SELECT 'Esquemas y usuario ETL creados.' AS Mensaje;
