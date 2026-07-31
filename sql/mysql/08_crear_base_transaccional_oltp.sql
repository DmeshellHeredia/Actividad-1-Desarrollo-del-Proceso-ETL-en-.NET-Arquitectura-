-- Script 08: base de datos transaccional (OLTP) ventas_oltp.
-- Modelo normalizado en 3FN que actúa como fuente relacional del ETL.
-- Ejecutar como root, después de 01_crear_schema.sql (usa etl_usuario).

CREATE DATABASE IF NOT EXISTS ventas_oltp
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE ventas_oltp;

-- Catálogos (lookup): convierten en entidades el texto repetido de los CSV.

CREATE TABLE IF NOT EXISTS paises (
    pais_id   INT          NOT NULL AUTO_INCREMENT,
    nombre    VARCHAR(100) NOT NULL,
    PRIMARY KEY (pais_id),
    UNIQUE KEY uq_pais_nombre (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS ciudades (
    ciudad_id INT          NOT NULL AUTO_INCREMENT,
    nombre    VARCHAR(100) NOT NULL,
    pais_id   INT          NOT NULL,
    PRIMARY KEY (ciudad_id),
    UNIQUE KEY uq_ciudad_pais (nombre, pais_id),
    INDEX idx_ciudad_pais (pais_id),
    CONSTRAINT fk_ciudad_pais FOREIGN KEY (pais_id)
        REFERENCES paises (pais_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS categorias (
    categoria_id INT          NOT NULL AUTO_INCREMENT,
    nombre       VARCHAR(100) NOT NULL,
    PRIMARY KEY (categoria_id),
    UNIQUE KEY uq_categoria_nombre (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS estados_orden (
    estado_id INT         NOT NULL AUTO_INCREMENT,
    nombre    VARCHAR(50) NOT NULL,
    PRIMARY KEY (estado_id),
    UNIQUE KEY uq_estado_nombre (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Identifica de dónde proviene cada registro (CSV, API REST, BD externa).
CREATE TABLE IF NOT EXISTS fuentes_datos (
    fuente_id   INT          NOT NULL AUTO_INCREMENT,
    nombre      VARCHAR(100) NOT NULL,
    tipo        VARCHAR(50)  NOT NULL,
    descripcion VARCHAR(255),
    PRIMARY KEY (fuente_id),
    UNIQUE KEY uq_fuente_nombre (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Entidades transaccionales

CREATE TABLE IF NOT EXISTS clientes (
    cliente_id   INT          NOT NULL AUTO_INCREMENT,
    nombre       VARCHAR(100) NOT NULL,
    apellido     VARCHAR(100) NOT NULL,
    correo       VARCHAR(200),
    telefono     VARCHAR(50),
    ciudad_id    INT,
    fuente_id    INT,
    fecha_registro DATETIME   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (cliente_id),
    -- correo indexado pero no único: el origen trae algunos repetidos.
    INDEX idx_cliente_correo (correo),
    INDEX idx_cliente_ciudad (ciudad_id),
    INDEX idx_cliente_fuente (fuente_id),
    CONSTRAINT fk_cliente_ciudad FOREIGN KEY (ciudad_id)
        REFERENCES ciudades (ciudad_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_cliente_fuente FOREIGN KEY (fuente_id)
        REFERENCES fuentes_datos (fuente_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS productos (
    producto_id     INT            NOT NULL AUTO_INCREMENT,
    nombre_producto VARCHAR(200)   NOT NULL,
    categoria_id    INT            NOT NULL,
    precio          DECIMAL(12,2)  NOT NULL,
    existencias     INT            NOT NULL DEFAULT 0,
    fuente_id       INT,
    PRIMARY KEY (producto_id),
    INDEX idx_producto_categoria (categoria_id),
    INDEX idx_producto_fuente (fuente_id),
    CONSTRAINT chk_producto_precio CHECK (precio >= 0),
    CONSTRAINT chk_producto_stock  CHECK (existencias >= 0),
    CONSTRAINT fk_producto_categoria FOREIGN KEY (categoria_id)
        REFERENCES categorias (categoria_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_producto_fuente FOREIGN KEY (fuente_id)
        REFERENCES fuentes_datos (fuente_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS ordenes (
    orden_id    INT      NOT NULL AUTO_INCREMENT,
    cliente_id  INT      NOT NULL,
    fecha_orden DATE     NOT NULL,
    estado_id   INT      NOT NULL,
    fuente_id   INT,
    PRIMARY KEY (orden_id),
    INDEX idx_orden_cliente (cliente_id),
    INDEX idx_orden_estado  (estado_id),
    INDEX idx_orden_fecha   (fecha_orden),
    CONSTRAINT fk_orden_cliente FOREIGN KEY (cliente_id)
        REFERENCES clientes (cliente_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_orden_estado FOREIGN KEY (estado_id)
        REFERENCES estados_orden (estado_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_orden_fuente FOREIGN KEY (fuente_id)
        REFERENCES fuentes_datos (fuente_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- total es columna generada: garantiza total = cantidad * precio_unit.
CREATE TABLE IF NOT EXISTS detalle_ordenes (
    detalle_id  INT            NOT NULL AUTO_INCREMENT,
    orden_id    INT            NOT NULL,
    producto_id INT            NOT NULL,
    cantidad    INT            NOT NULL,
    precio_unit DECIMAL(12,2)  NOT NULL,
    total       DECIMAL(14,2)  GENERATED ALWAYS AS (cantidad * precio_unit) STORED,
    PRIMARY KEY (detalle_id),
    INDEX idx_detalle_orden    (orden_id),
    INDEX idx_detalle_producto (producto_id),
    CONSTRAINT chk_detalle_cantidad CHECK (cantidad > 0),
    CONSTRAINT chk_detalle_precio   CHECK (precio_unit >= 0),
    CONSTRAINT fk_detalle_orden FOREIGN KEY (orden_id)
        REFERENCES ordenes (orden_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_detalle_producto FOREIGN KEY (producto_id)
        REFERENCES productos (producto_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- El script crea solo la estructura. Los datos se cargan desde los CSV con el
-- sembrador (appsettings.json → "SembrarOltpDesdeCsv": true).
GRANT SELECT, INSERT, UPDATE, DELETE, DROP ON ventas_oltp.* TO 'etl_usuario'@'localhost';
FLUSH PRIVILEGES;

SELECT 'Base transaccional OLTP (ventas_oltp) creada.' AS Mensaje;
