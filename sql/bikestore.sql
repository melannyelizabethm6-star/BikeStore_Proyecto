-- =====================================================================
-- BIKE STORE - Base de datos BD_bikestore (MySQL 8)
-- Sigue el ER, el MER y el Diccionario de Datos del equipo.
-- 9 tablas, 8 relaciones, SIN ciclos cerrados.
-- Ejecutar completo: mysql -u root -p < sql/bikestore.sql
-- =====================================================================
SET NAMES utf8mb4;
DROP DATABASE IF EXISTS bikestore;
CREATE DATABASE bikestore CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE bikestore;

-- 4.1 PREGUNTA_SEGURIDAD
CREATE TABLE pregunta_seguridad (
  id_pregunta    INT AUTO_INCREMENT PRIMARY KEY,
  texto_pregunta VARCHAR(100) NOT NULL UNIQUE,
  CONSTRAINT ck_pregunta_texto CHECK (CHAR_LENGTH(TRIM(texto_pregunta)) > 0)
) ENGINE=InnoDB;

-- 4.2 USUARIO
CREATE TABLE usuario (
  id_usuario        INT AUTO_INCREMENT PRIMARY KEY,
  id_pregunta       INT NOT NULL,
  nombre_usuario    VARCHAR(100) NOT NULL,
  correo_usuario    VARCHAR(120) NOT NULL UNIQUE,
  password_usuario  VARCHAR(255) NOT NULL,   -- hash bcrypt
  respuesta_usuario VARCHAR(255) NOT NULL,   -- hash bcrypt de la respuesta normalizada
  estado_usuario    VARCHAR(10)  NOT NULL DEFAULT 'Activo',
  intentos_fallidos INT          NOT NULL DEFAULT 0,
  bloqueado_hasta   DATETIME     NULL,
  rol_usuario       VARCHAR(15)  NOT NULL DEFAULT 'Cliente',
  CONSTRAINT fk_usuario_pregunta FOREIGN KEY (id_pregunta)
    REFERENCES pregunta_seguridad (id_pregunta) ON DELETE RESTRICT,
  CONSTRAINT ck_usuario_nombre   CHECK (CHAR_LENGTH(TRIM(nombre_usuario)) > 0),
  CONSTRAINT ck_usuario_estado   CHECK (estado_usuario IN ('Activo','Inactivo')),
  CONSTRAINT ck_usuario_intentos CHECK (intentos_fallidos >= 0 AND intentos_fallidos <= 3),
  CONSTRAINT ck_usuario_rol      CHECK (rol_usuario IN ('Cliente','Administrador'))
) ENGINE=InnoDB;

-- 4.3 CATEGORIA
CREATE TABLE categoria (
  id_categoria     INT AUTO_INCREMENT PRIMARY KEY,
  nombre_categoria VARCHAR(60) NOT NULL UNIQUE,
  estado_categoria VARCHAR(10) NOT NULL DEFAULT 'Activo',
  CONSTRAINT ck_categoria_nombre CHECK (CHAR_LENGTH(TRIM(nombre_categoria)) > 0),
  CONSTRAINT ck_categoria_estado CHECK (estado_categoria IN ('Activo','Inactivo'))
) ENGINE=InnoDB;

-- 4.4 PRODUCTO
CREATE TABLE producto (
  id_producto          INT AUTO_INCREMENT PRIMARY KEY,
  id_categoria         INT NOT NULL,
  nombre_producto      VARCHAR(100)  NOT NULL UNIQUE,
  descripcion_producto VARCHAR(500)  NOT NULL,
  precio_producto      DECIMAL(10,2) NOT NULL,
  cantidad_stock       INT           NOT NULL,
  imagen_producto      VARCHAR(255)  NOT NULL,
  estado_producto      VARCHAR(10)   NOT NULL DEFAULT 'Activo',
  CONSTRAINT fk_producto_categoria FOREIGN KEY (id_categoria)
    REFERENCES categoria (id_categoria) ON DELETE RESTRICT,
  CONSTRAINT ck_producto_nombre  CHECK (CHAR_LENGTH(TRIM(nombre_producto)) > 0),
  CONSTRAINT ck_producto_desc    CHECK (CHAR_LENGTH(TRIM(descripcion_producto)) > 0),
  CONSTRAINT ck_producto_precio  CHECK (precio_producto > 0),
  CONSTRAINT ck_producto_stock   CHECK (cantidad_stock >= 0),
  CONSTRAINT ck_producto_imagen  CHECK (CHAR_LENGTH(TRIM(imagen_producto)) > 0),
  CONSTRAINT ck_producto_estado  CHECK (estado_producto IN ('Activo','Inactivo'))
) ENGINE=InnoDB;

-- 4.5 CARRITO
-- id_usuario lleva INDEX normal (no UNIQUE), como indica el diccionario (RN-05):
-- un usuario puede tener varios carritos en el tiempo (uno por compra), pero solo
-- un carrito ACTIVO (sin pedido), lo controla el servicio. El carrito activo se
-- conserva aunque el cliente cierre sesión.
CREATE TABLE carrito (
  id_carrito    INT AUTO_INCREMENT PRIMARY KEY,
  id_usuario    INT NOT NULL,
  total_carrito DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  INDEX idx_carrito_usuario (id_usuario),
  CONSTRAINT fk_carrito_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario) ON DELETE RESTRICT,
  CONSTRAINT ck_carrito_total CHECK (total_carrito >= 0)
) ENGINE=InnoDB;

-- 4.6 CONTIENE (asociativa carrito-producto)
CREATE TABLE contiene (
  id_carrito      INT NOT NULL,
  id_producto     INT NOT NULL,
  cantidad        INT NOT NULL,
  precio_unitario DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (id_carrito, id_producto),
  CONSTRAINT fk_contiene_carrito  FOREIGN KEY (id_carrito)
    REFERENCES carrito (id_carrito) ON DELETE CASCADE,
  CONSTRAINT fk_contiene_producto FOREIGN KEY (id_producto)
    REFERENCES producto (id_producto) ON DELETE RESTRICT,
  CONSTRAINT ck_contiene_cantidad CHECK (cantidad > 0),
  CONSTRAINT ck_contiene_precio   CHECK (precio_unitario > 0)
) ENGINE=InnoDB;

-- 4.7 PEDIDO
CREATE TABLE pedido (
  numero_pedido   INT AUTO_INCREMENT PRIMARY KEY,
  id_carrito      INT NOT NULL UNIQUE,
  fecha_pedido    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  estado_pedido   VARCHAR(15)  NOT NULL DEFAULT 'Pagado',
  direccion_envio VARCHAR(200) NOT NULL,
  CONSTRAINT fk_pedido_carrito FOREIGN KEY (id_carrito)
    REFERENCES carrito (id_carrito) ON DELETE RESTRICT,
  CONSTRAINT ck_pedido_estado    CHECK (estado_pedido IN ('Pagado')),
  CONSTRAINT ck_pedido_direccion CHECK (CHAR_LENGTH(TRIM(direccion_envio)) > 0)
) ENGINE=InnoDB;

-- 4.8 METODO_PAGO
CREATE TABLE metodo_pago (
  id_metodo_pago INT AUTO_INCREMENT PRIMARY KEY,
  nombre_metodo  VARCHAR(30) NOT NULL UNIQUE,
  estado_metodo  VARCHAR(10) NOT NULL DEFAULT 'Activo',
  CONSTRAINT ck_metodo_nombre CHECK (CHAR_LENGTH(TRIM(nombre_metodo)) > 0),
  CONSTRAINT ck_metodo_estado CHECK (estado_metodo IN ('Activo','Inactivo'))
) ENGINE=InnoDB;

-- 4.9 PAGO_SIMULADO
CREATE TABLE pago_simulado (
  id_pago_simulado INT AUTO_INCREMENT PRIMARY KEY,
  numero_pedido    INT NOT NULL UNIQUE,
  id_metodo_pago   INT NOT NULL,
  fecha_pago       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  estado_pago      VARCHAR(15) NOT NULL DEFAULT 'Aprobado',
  valor_pago       DECIMAL(12,2) NOT NULL,
  CONSTRAINT fk_pago_pedido FOREIGN KEY (numero_pedido)
    REFERENCES pedido (numero_pedido) ON DELETE RESTRICT,
  CONSTRAINT fk_pago_metodo FOREIGN KEY (id_metodo_pago)
    REFERENCES metodo_pago (id_metodo_pago) ON DELETE RESTRICT,
  CONSTRAINT ck_pago_estado CHECK (estado_pago IN ('Aprobado')),
  CONSTRAINT ck_pago_valor  CHECK (valor_pago > 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Datos de dominio (listas cerradas del diccionario)
-- ---------------------------------------------------------------------
INSERT INTO pregunta_seguridad (texto_pregunta) VALUES
 ('¿Cuál es el nombre de tu primera mascota?'),
 ('¿En qué ciudad naciste?'),
 ('¿Cuál es el nombre de tu mejor amigo de la infancia?'),
 ('¿Cuál era el nombre de tu primer colegio?'),
 ('¿Cuál es tu comida favorita?');

INSERT INTO metodo_pago (nombre_metodo) VALUES
 ('Tarjeta de crédito o débito'), ('Nequi');
