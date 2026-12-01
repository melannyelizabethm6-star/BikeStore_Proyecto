-- =====================================================================
-- BIKE STORE - Base de datos COMPLETA y poblada (un solo archivo)
-- = bikestore.sql + datos_prueba.sql + datos_masivos.sql (lo genera scripts/generar-datos-masivos.js; no editar a mano)
-- ATENCIÓN: borra y vuelve a crear la base de datos bikestore.
-- Workbench: abrir y ejecutar todo con el rayo. Consola: mysql -u root -p --default-character-set=utf8mb4 < sql/bikestore_completo.sql
-- =====================================================================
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


-- Datos de prueba con INSERT INTO (ejecutar DESPUÉS de bikestore.sql)
SET NAMES utf8mb4;
USE bikestore;

INSERT INTO categoria (nombre_categoria) VALUES ('Bicicletas'), ('Cascos'), ('Accesorios'), ('Repuestos');

INSERT INTO producto (id_categoria, nombre_producto, descripcion_producto, precio_producto, cantidad_stock, imagen_producto) VALUES
 (1, 'Bicicleta MTB Rodada 29',   'Bicicleta de montaña con cuadro de aluminio y 21 velocidades', 1850000.00, 8,  'uploads/productos/ejemplo-bicicleta.png'),
 (1, 'Bicicleta Urbana Clásica',  'Bicicleta urbana cómoda para ciudad',                            1250000.00, 3,  'uploads/productos/ejemplo-bicicleta.png'),
 (2, 'Casco Ciclista Pro',        'Casco ligero con ventilación y ajuste ergonómico',                 185000.00, 25, 'uploads/productos/ejemplo-casco.png'),
 (3, 'Luces LED Delantera',       'Luz LED recargable USB para bicicleta',                             45000.00, 4,  'uploads/productos/ejemplo-accesorio.png'),
 (3, 'Candado de Seguridad',      'Candado en U de acero reforzado',                                   65000.00, 0,  'uploads/productos/ejemplo-accesorio.png'),
 (4, 'Llanta Rodada 29',          'Llanta para bicicleta de montaña rodada 29',                       120000.00, 12, 'uploads/productos/ejemplo-accesorio.png');


-- Bike Store: datos masivos de prueba (generado por backend/scripts/generar-datos-masivos.js)
-- 900 productos, 100 clientes, 100 carritos activos.
-- Clientes: cliente001@bikestore.test … cliente100@bikestore.test / contraseña Cliente123* / respuesta bikestore
-- Requiere: sql/bikestore.sql (y las imágenes uploads/productos/seed-*.jpg).
SET NAMES utf8mb4;
USE bikestore;
SET @bs_safe_updates := @@SQL_SAFE_UPDATES;
SET SQL_SAFE_UPDATES = 0;
START TRANSACTION;

-- 1) Limpia lo sembrado antes (no toca pedidos, administrador ni productos creados a mano)
DELETE ct FROM contiene ct JOIN carrito c ON c.id_carrito = ct.id_carrito JOIN usuario u ON u.id_usuario = c.id_usuario
  WHERE u.correo_usuario LIKE '%@bikestore.test' AND NOT EXISTS (SELECT 1 FROM pedido pe WHERE pe.id_carrito = c.id_carrito);
DELETE c FROM carrito c JOIN usuario u ON u.id_usuario = c.id_usuario
  WHERE u.correo_usuario LIKE '%@bikestore.test' AND NOT EXISTS (SELECT 1 FROM pedido pe WHERE pe.id_carrito = c.id_carrito);
DELETE u FROM usuario u WHERE u.correo_usuario LIKE '%@bikestore.test' AND u.rol_usuario = 'Cliente'
  AND NOT EXISTS (SELECT 1 FROM carrito c WHERE c.id_usuario = u.id_usuario);
DELETE p FROM producto p WHERE p.imagen_producto LIKE 'uploads/productos/seed-%'
  AND NOT EXISTS (SELECT 1 FROM contiene ct WHERE ct.id_producto = p.id_producto);

-- 2) Categorías (si no existen)
INSERT IGNORE INTO categoria (nombre_categoria) VALUES ('Bicicletas'), ('Cascos'), ('Accesorios'), ('Repuestos');
SET @cat_Bicicletas := (SELECT id_categoria FROM categoria WHERE nombre_categoria = 'Bicicletas');
SET @cat_Cascos := (SELECT id_categoria FROM categoria WHERE nombre_categoria = 'Cascos');
SET @cat_Accesorios := (SELECT id_categoria FROM categoria WHERE nombre_categoria = 'Accesorios');
SET @cat_Repuestos := (SELECT id_categoria FROM categoria WHERE nombre_categoria = 'Repuestos');

-- 3) Productos
INSERT INTO producto (id_categoria, nombre_producto, descripcion_producto, precio_producto, cantidad_stock, imagen_producto, estado_producto) VALUES
 (@cat_Bicicletas, 'MTB Orinoco Max O286 R29', 'Bicicleta de montaña Orinoco línea Max, rodada 29, color amarillo, con transmisión 1x12 y suspensión delantera.', 9014000.00, 18, 'uploads/productos/seed-bicicletas-001.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Volcán Race U792 R700c', 'Bicicleta de ruta Volcán línea Race, rodada 700c, color blanco, con grupo de 22 velocidades y grupo de 22 velocidades.', 7205000.00, 47, 'uploads/productos/seed-bicicletas-002.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Sierra Nevada Pro K647 R700c', 'Bicicleta urbana Sierra Nevada línea Pro, rodada 700c, color amarillo, con guardabarros y parrilla trasera.', 1820000.00, 8, 'uploads/productos/seed-bicicletas-003.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Puma Lite V197 R20', 'Bicicleta BMX Puma línea Lite, rodada 20, color blanco, con freno U-brake y pegs incluidos.', 1711000.00, 42, 'uploads/productos/seed-bicicletas-004.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Cóndor Lite T477 R26', 'Bicicleta eléctrica Cóndor línea Lite, rodada 26, color amarillo, con autonomía de 80 km y batería de 500 Wh.', 6791000.00, 43, 'uploads/productos/seed-bicicletas-005.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Puma Max K131 R700c', 'Bicicleta gravel Puma línea Max, rodada 700c, color blanco, con llantas tubeless y manubrio drop.', 3716000.00, 43, 'uploads/productos/seed-bicicletas-006.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Cumbre Trail I849 R20', 'Bicicleta plegable Cumbre línea Trail, rodada 20, color gris, con bolsa de transporte y bolsa de transporte.', 2689000.00, 37, 'uploads/productos/seed-bicicletas-007.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Halcón Race N493 R20', 'Bicicleta infantil Halcón línea Race, rodada 20, color azul, con cuadro liviano y cuadro liviano.', 1020000.00, 41, 'uploads/productos/seed-bicicletas-008.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Magdalena Race U102 R700c', 'Bicicleta de piñón fijo Magdalena línea Race, rodada 700c, color negro, con rines de perfil alto y cuadro de acero.', 1235000.00, 35, 'uploads/productos/seed-bicicletas-009.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Quimbaya Max W803 R700c', 'Bicicleta de cicloturismo Quimbaya línea Max, rodada 700c, color azul, con dínamo en buje y dínamo en buje.', 3647000.00, 19, 'uploads/productos/seed-bicicletas-010.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Andina Max N185 R29', 'Bicicleta de montaña Andina línea Max, rodada 29, color gris, con suspensión delantera y frenos de disco hidráulicos.', 1982000.00, 54, 'uploads/productos/seed-bicicletas-011.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Puma Elite U598 R700c', 'Bicicleta de ruta Puma línea Elite, rodada 700c, color blanco, con grupo de 22 velocidades y cuadro de carbono.', 13360000.00, 12, 'uploads/productos/seed-bicicletas-012.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Orinoco Max C677 R28', 'Bicicleta urbana Orinoco línea Max, rodada 28, color amarillo, con parrilla trasera y cambios internos.', 948000.00, 42, 'uploads/productos/seed-bicicletas-013.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Tayrona Pro U126 R20', 'Bicicleta BMX Tayrona línea Pro, rodada 20, color naranja, con cuadro de cromoly y rotor 360°.', 820000.00, 48, 'uploads/productos/seed-bicicletas-014.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Volcán Expert H291 R28', 'Bicicleta eléctrica Volcán línea Expert, rodada 28, color rojo, con batería de 500 Wh y batería de 500 Wh.', 7775000.00, 1, 'uploads/productos/seed-bicicletas-015.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Pacífico Elite J415 R650b', 'Bicicleta gravel Pacífico línea Elite, rodada 650b, color rojo, con manubrio drop y anclajes para bikepacking.', 7169000.00, 43, 'uploads/productos/seed-bicicletas-016.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Nevado Elite M457 R16', 'Bicicleta plegable Nevado línea Elite, rodada 16, color rojo, con 7 velocidades y cuadro de aluminio.', 1993000.00, 31, 'uploads/productos/seed-bicicletas-017.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Magdalena Neo T916 R20', 'Bicicleta infantil Magdalena línea Neo, rodada 20, color amarillo, con cuadro liviano y cuadro liviano.', 495000.00, 32, 'uploads/productos/seed-bicicletas-018.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Sierra Nevada Trail W186 R700c', 'Bicicleta de piñón fijo Sierra Nevada línea Trail, rodada 700c, color negro, con piñón fijo/libre y rines de perfil alto.', 2205000.00, 3, 'uploads/productos/seed-bicicletas-019.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Tayrona Expert Y141 R26', 'Bicicleta de cicloturismo Tayrona línea Expert, rodada 26, color naranja, con 27 velocidades y dínamo en buje.', 3800000.00, 12, 'uploads/productos/seed-bicicletas-020.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Colibrí Sport D222 R29', 'Bicicleta de montaña Colibrí línea Sport, rodada 29, color gris, con suspensión delantera y doble suspensión.', 4209000.00, 45, 'uploads/productos/seed-bicicletas-021.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Volcán Elite L173 R700c', 'Bicicleta de ruta Volcán línea Elite, rodada 700c, color blanco, con grupo de 22 velocidades y cuadro de carbono.', 8783000.00, 1, 'uploads/productos/seed-bicicletas-022.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Ráfaga Classic O263 R26', 'Bicicleta urbana Ráfaga línea Classic, rodada 26, color gris, con parrilla trasera y sillín confort.', 1960000.00, 53, 'uploads/productos/seed-bicicletas-023.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'BMX Halcón Pro N660 R20', 'Bicicleta BMX Halcón línea Pro, rodada 20, color azul, con cuadro de cromoly y cuadro de cromoly.', 2143000.00, 16, 'uploads/productos/seed-bicicletas-024.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Pacífico Classic Y976 R28', 'Bicicleta eléctrica Pacífico línea Classic, rodada 28, color amarillo, con autonomía de 80 km y motor central de 250 W.', 13555000.00, 10, 'uploads/productos/seed-bicicletas-025.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Sierra Nevada Race Z287 R700c', 'Bicicleta gravel Sierra Nevada línea Race, rodada 700c, color blanco, con manubrio drop y frenos de disco.', 10729000.00, 6, 'uploads/productos/seed-bicicletas-026.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Halcón Max W884 R20', 'Bicicleta plegable Halcón línea Max, rodada 20, color negro, con plegado en 10 segundos y bolsa de transporte.', 1075000.00, 43, 'uploads/productos/seed-bicicletas-027.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Colibrí Lite P335 R24', 'Bicicleta infantil Colibrí línea Lite, rodada 24, color naranja, con cadena protegida y ruedas de entrenamiento.', 731000.00, 20, 'uploads/productos/seed-bicicletas-028.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Cóndor Trail R740 R700c', 'Bicicleta de piñón fijo Cóndor línea Trail, rodada 700c, color rojo, con piñón fijo/libre y manubrio bullhorn.', 1572000.00, 58, 'uploads/productos/seed-bicicletas-029.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Ráfaga Max Y419 R26', 'Bicicleta de cicloturismo Ráfaga línea Max, rodada 26, color gris, con cuadro de acero y cuadro de acero.', 3746000.00, 58, 'uploads/productos/seed-bicicletas-030.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Cóndor Lite V976 R29', 'Bicicleta de montaña Cóndor línea Lite, rodada 29, color blanco, con suspensión delantera y suspensión delantera.', 3999000.00, 5, 'uploads/productos/seed-bicicletas-031.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Puma Pro D804 R700c', 'Bicicleta de ruta Puma línea Pro, rodada 700c, color amarillo, con ruedas aerodinámicas y ruedas aerodinámicas.', 6576000.00, 59, 'uploads/productos/seed-bicicletas-032.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Sierra Nevada Pro D343 R26', 'Bicicleta urbana Sierra Nevada línea Pro, rodada 26, color naranja, con cambios internos y parrilla trasera.', 2060000.00, 9, 'uploads/productos/seed-bicicletas-033.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Cumbre Neo R506 R20', 'Bicicleta BMX Cumbre línea Neo, rodada 20, color rojo, con cuadro de cromoly y freno U-brake.', 1298000.00, 47, 'uploads/productos/seed-bicicletas-034.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Colibrí Race D221 R26', 'Bicicleta eléctrica Colibrí línea Race, rodada 26, color negro, con pantalla LCD y batería de 500 Wh.', 12017000.00, 39, 'uploads/productos/seed-bicicletas-035.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Andina Elite C172 R700c', 'Bicicleta gravel Andina línea Elite, rodada 700c, color gris, con manubrio drop y anclajes para bikepacking.', 9694000.00, 6, 'uploads/productos/seed-bicicletas-036.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Cóndor Explorer K219 R16', 'Bicicleta plegable Cóndor línea Explorer, rodada 16, color naranja, con bolsa de transporte y plegado en 10 segundos.', 3358000.00, 14, 'uploads/productos/seed-bicicletas-037.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Orinoco Pro I745 R24', 'Bicicleta infantil Orinoco línea Pro, rodada 24, color verde, con cuadro liviano y cuadro liviano.', 755000.00, 30, 'uploads/productos/seed-bicicletas-038.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Cóndor Lite G352 R700c', 'Bicicleta de piñón fijo Cóndor línea Lite, rodada 700c, color gris, con cuadro de acero y piñón fijo/libre.', 2091000.00, 56, 'uploads/productos/seed-bicicletas-039.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Tayrona Max I604 R26', 'Bicicleta de cicloturismo Tayrona línea Max, rodada 26, color naranja, con dínamo en buje y 27 velocidades.', 2814000.00, 44, 'uploads/productos/seed-bicicletas-040.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Andina Max Y799 R29', 'Bicicleta de montaña Andina línea Max, rodada 29, color negro, con suspensión delantera y suspensión delantera.', 5018000.00, 47, 'uploads/productos/seed-bicicletas-041.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Ráfaga Max I194 R700c', 'Bicicleta de ruta Ráfaga línea Max, rodada 700c, color azul, con grupo de 22 velocidades y cuadro de carbono.', 3657000.00, 11, 'uploads/productos/seed-bicicletas-042.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Colibrí Explorer Q146 R700c', 'Bicicleta urbana Colibrí línea Explorer, rodada 700c, color gris, con cambios internos y cambios internos.', 1511000.00, 28, 'uploads/productos/seed-bicicletas-043.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Halcón Trail W624 R20', 'Bicicleta BMX Halcón línea Trail, rodada 20, color blanco, con cuadro de cromoly y rotor 360°.', 1243000.00, 0, 'uploads/productos/seed-bicicletas-044.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Orinoco Explorer H811 R28', 'Bicicleta eléctrica Orinoco línea Explorer, rodada 28, color blanco, con batería de 500 Wh y autonomía de 80 km.', 10165000.00, 48, 'uploads/productos/seed-bicicletas-045.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Tayrona Classic B271 R650b', 'Bicicleta gravel Tayrona línea Classic, rodada 650b, color verde, con anclajes para bikepacking y llantas tubeless.', 5389000.00, 55, 'uploads/productos/seed-bicicletas-046.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Nevado Explorer Y144 R16', 'Bicicleta plegable Nevado línea Explorer, rodada 16, color naranja, con plegado en 10 segundos y 7 velocidades.', 2262000.00, 51, 'uploads/productos/seed-bicicletas-047.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Nevado Max I274 R12', 'Bicicleta infantil Nevado línea Max, rodada 12, color azul, con cadena protegida y cadena protegida.', 968000.00, 4, 'uploads/productos/seed-bicicletas-048.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Puma Elite W877 R700c', 'Bicicleta de piñón fijo Puma línea Elite, rodada 700c, color negro, con manubrio bullhorn y cuadro de acero.', 2490000.00, 51, 'uploads/productos/seed-bicicletas-049.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Magdalena Comp U139 R26', 'Bicicleta de cicloturismo Magdalena línea Comp, rodada 26, color negro, con cuadro de acero y cuadro de acero.', 4245000.00, 14, 'uploads/productos/seed-bicicletas-050.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Orinoco Expert A606 R29', 'Bicicleta de montaña Orinoco línea Expert, rodada 29, color verde, con suspensión delantera y transmisión 1x12.', 8544000.00, 43, 'uploads/productos/seed-bicicletas-051.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Colibrí Elite D370 R700c', 'Bicicleta de ruta Colibrí línea Elite, rodada 700c, color naranja, con cuadro de carbono y grupo de 22 velocidades.', 9654000.00, 58, 'uploads/productos/seed-bicicletas-052.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Quimbaya Sport N112 R28', 'Bicicleta urbana Quimbaya línea Sport, rodada 28, color verde, con guardabarros y cambios internos.', 1512000.00, 49, 'uploads/productos/seed-bicicletas-053.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Pacífico Classic Z644 R20', 'Bicicleta BMX Pacífico línea Classic, rodada 20, color blanco, con pegs incluidos y cuadro de cromoly.', 605000.00, 1, 'uploads/productos/seed-bicicletas-054.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Halcón Classic W869 R27.5', 'Bicicleta eléctrica Halcón línea Classic, rodada 27.5, color blanco, con motor central de 250 W y motor central de 250 W.', 10851000.00, 6, 'uploads/productos/seed-bicicletas-055.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Cumbre Sport G947 R700c', 'Bicicleta gravel Cumbre línea Sport, rodada 700c, color negro, con frenos de disco y manubrio drop.', 5732000.00, 15, 'uploads/productos/seed-bicicletas-056.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Nevado Sport A348 R20', 'Bicicleta plegable Nevado línea Sport, rodada 20, color verde, con plegado en 10 segundos y bolsa de transporte.', 3577000.00, 49, 'uploads/productos/seed-bicicletas-057.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Cumbre Trail M506 R12', 'Bicicleta infantil Cumbre línea Trail, rodada 12, color azul, con ruedas de entrenamiento y ruedas de entrenamiento.', 361000.00, 43, 'uploads/productos/seed-bicicletas-058.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Puma Comp H432 R700c', 'Bicicleta de piñón fijo Puma línea Comp, rodada 700c, color amarillo, con manubrio bullhorn y manubrio bullhorn.', 1578000.00, 47, 'uploads/productos/seed-bicicletas-059.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Orinoco Trail S832 R26', 'Bicicleta de cicloturismo Orinoco línea Trail, rodada 26, color verde, con dínamo en buje y 27 velocidades.', 6191000.00, 24, 'uploads/productos/seed-bicicletas-060.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Pacífico Elite B139 R27.5', 'Bicicleta de montaña Pacífico línea Elite, rodada 27.5, color naranja, con doble suspensión y suspensión delantera.', 1716000.00, 31, 'uploads/productos/seed-bicicletas-061.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Andina Comp M271 R700c', 'Bicicleta de ruta Andina línea Comp, rodada 700c, color verde, con ruedas aerodinámicas y ruedas aerodinámicas.', 11531000.00, 55, 'uploads/productos/seed-bicicletas-062.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Pacífico Race E550 R28', 'Bicicleta urbana Pacífico línea Race, rodada 28, color rojo, con sillín confort y guardabarros.', 1221000.00, 0, 'uploads/productos/seed-bicicletas-063.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Quimbaya Classic F444 R20', 'Bicicleta BMX Quimbaya línea Classic, rodada 20, color azul, con pegs incluidos y freno U-brake.', 1721000.00, 0, 'uploads/productos/seed-bicicletas-064.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Andina Race U664 R26', 'Bicicleta eléctrica Andina línea Race, rodada 26, color blanco, con motor central de 250 W y motor central de 250 W.', 11400000.00, 9, 'uploads/productos/seed-bicicletas-065.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Ráfaga Max W572 R700c', 'Bicicleta gravel Ráfaga línea Max, rodada 700c, color naranja, con anclajes para bikepacking y anclajes para bikepacking.', 9028000.00, 4, 'uploads/productos/seed-bicicletas-066.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Andina Classic N339 R16', 'Bicicleta plegable Andina línea Classic, rodada 16, color blanco, con plegado en 10 segundos y bolsa de transporte.', 1437000.00, 10, 'uploads/productos/seed-bicicletas-067.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Ráfaga Max O642 R20', 'Bicicleta infantil Ráfaga línea Max, rodada 20, color amarillo, con cadena protegida y cadena protegida.', 402000.00, 13, 'uploads/productos/seed-bicicletas-068.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'Fixie Pacífico Max Q356 R700c', 'Bicicleta de piñón fijo Pacífico línea Max, rodada 700c, color azul, con rines de perfil alto y cuadro de acero.', 2426000.00, 0, 'uploads/productos/seed-bicicletas-069.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Puma Explorer V487 R26', 'Bicicleta de cicloturismo Puma línea Explorer, rodada 26, color amarillo, con portaequipajes delantero y trasero y cuadro de acero.', 2537000.00, 39, 'uploads/productos/seed-bicicletas-070.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Magdalena Explorer C567 R27.5', 'Bicicleta de montaña Magdalena línea Explorer, rodada 27.5, color negro, con suspensión delantera y transmisión 1x12.', 1983000.00, 59, 'uploads/productos/seed-bicicletas-071.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Nevado Classic K688 R700c', 'Bicicleta de ruta Nevado línea Classic, rodada 700c, color blanco, con cuadro de carbono y ruedas aerodinámicas.', 12003000.00, 32, 'uploads/productos/seed-bicicletas-072.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Pacífico Trail S420 R28', 'Bicicleta urbana Pacífico línea Trail, rodada 28, color rojo, con parrilla trasera y guardabarros.', 1944000.00, 2, 'uploads/productos/seed-bicicletas-073.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Volcán Max F678 R20', 'Bicicleta BMX Volcán línea Max, rodada 20, color gris, con rotor 360° y pegs incluidos.', 1043000.00, 56, 'uploads/productos/seed-bicicletas-074.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Nevado Trail S723 R27.5', 'Bicicleta eléctrica Nevado línea Trail, rodada 27.5, color naranja, con pantalla LCD y autonomía de 80 km.', 11983000.00, 34, 'uploads/productos/seed-bicicletas-075.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Cóndor Max Z606 R650b', 'Bicicleta gravel Cóndor línea Max, rodada 650b, color azul, con frenos de disco y llantas tubeless.', 9551000.00, 3, 'uploads/productos/seed-bicicletas-076.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Orinoco Trail F377 R20', 'Bicicleta plegable Orinoco línea Trail, rodada 20, color naranja, con cuadro de aluminio y 7 velocidades.', 1563000.00, 24, 'uploads/productos/seed-bicicletas-077.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Volcán Elite M221 R24', 'Bicicleta infantil Volcán línea Elite, rodada 24, color gris, con ruedas de entrenamiento y cuadro liviano.', 1101000.00, 23, 'uploads/productos/seed-bicicletas-078.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Nevado Explorer O477 R700c', 'Bicicleta de piñón fijo Nevado línea Explorer, rodada 700c, color rojo, con rines de perfil alto y rines de perfil alto.', 826000.00, 34, 'uploads/productos/seed-bicicletas-079.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Quimbaya Trail P757 R26', 'Bicicleta de cicloturismo Quimbaya línea Trail, rodada 26, color amarillo, con dínamo en buje y 27 velocidades.', 3288000.00, 22, 'uploads/productos/seed-bicicletas-080.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Volcán Lite M272 R27.5', 'Bicicleta de montaña Volcán línea Lite, rodada 27.5, color naranja, con transmisión 1x12 y frenos de disco hidráulicos.', 2775000.00, 8, 'uploads/productos/seed-bicicletas-081.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Halcón Race Z820 R700c', 'Bicicleta de ruta Halcón línea Race, rodada 700c, color rojo, con grupo de 22 velocidades y grupo de 22 velocidades.', 8427000.00, 5, 'uploads/productos/seed-bicicletas-082.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Halcón Max W615 R26', 'Bicicleta urbana Halcón línea Max, rodada 26, color naranja, con cambios internos y sillín confort.', 1948000.00, 56, 'uploads/productos/seed-bicicletas-083.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Pacífico Lite N643 R20', 'Bicicleta BMX Pacífico línea Lite, rodada 20, color gris, con rotor 360° y rotor 360°.', 973000.00, 38, 'uploads/productos/seed-bicicletas-084.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Tayrona Classic D483 R26', 'Bicicleta eléctrica Tayrona línea Classic, rodada 26, color naranja, con motor central de 250 W y autonomía de 80 km.', 4699000.00, 6, 'uploads/productos/seed-bicicletas-085.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Quimbaya Explorer B326 R650b', 'Bicicleta gravel Quimbaya línea Explorer, rodada 650b, color naranja, con manubrio drop y anclajes para bikepacking.', 9256000.00, 35, 'uploads/productos/seed-bicicletas-086.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Volcán Lite B983 R20', 'Bicicleta plegable Volcán línea Lite, rodada 20, color gris, con 7 velocidades y 7 velocidades.', 3697000.00, 7, 'uploads/productos/seed-bicicletas-087.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Magdalena Trail T159 R12', 'Bicicleta infantil Magdalena línea Trail, rodada 12, color azul, con cuadro liviano y frenos V-brake.', 652000.00, 24, 'uploads/productos/seed-bicicletas-001.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Volcán Elite E641 R700c', 'Bicicleta de piñón fijo Volcán línea Elite, rodada 700c, color amarillo, con manubrio bullhorn y piñón fijo/libre.', 1079000.00, 38, 'uploads/productos/seed-bicicletas-002.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Halcón Lite F325 R700c', 'Bicicleta de cicloturismo Halcón línea Lite, rodada 700c, color verde, con dínamo en buje y 27 velocidades.', 6557000.00, 8, 'uploads/productos/seed-bicicletas-003.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Volcán Sport W871 R29', 'Bicicleta de montaña Volcán línea Sport, rodada 29, color gris, con suspensión delantera y transmisión 1x12.', 9225000.00, 17, 'uploads/productos/seed-bicicletas-004.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Tayrona Pro Y883 R700c', 'Bicicleta de ruta Tayrona línea Pro, rodada 700c, color gris, con grupo de 22 velocidades y grupo de 22 velocidades.', 9334000.00, 4, 'uploads/productos/seed-bicicletas-005.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Quimbaya Explorer Y924 R28', 'Bicicleta urbana Quimbaya línea Explorer, rodada 28, color naranja, con cambios internos y sillín confort.', 1314000.00, 0, 'uploads/productos/seed-bicicletas-006.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Volcán Elite B509 R20', 'Bicicleta BMX Volcán línea Elite, rodada 20, color gris, con cuadro de cromoly y pegs incluidos.', 1811000.00, 17, 'uploads/productos/seed-bicicletas-007.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Quimbaya Explorer U736 R28', 'Bicicleta eléctrica Quimbaya línea Explorer, rodada 28, color amarillo, con batería de 500 Wh y pantalla LCD.', 5768000.00, 53, 'uploads/productos/seed-bicicletas-008.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Sierra Nevada Max M881 R650b', 'Bicicleta gravel Sierra Nevada línea Max, rodada 650b, color amarillo, con llantas tubeless y anclajes para bikepacking.', 6284000.00, 23, 'uploads/productos/seed-bicicletas-009.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Volcán Explorer T651 R20', 'Bicicleta plegable Volcán línea Explorer, rodada 20, color azul, con 7 velocidades y plegado en 10 segundos.', 1137000.00, 34, 'uploads/productos/seed-bicicletas-010.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Andina Trail T330 R24', 'Bicicleta infantil Andina línea Trail, rodada 24, color verde, con frenos V-brake y ruedas de entrenamiento.', 1001000.00, 16, 'uploads/productos/seed-bicicletas-011.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Halcón Neo U677 R700c', 'Bicicleta de piñón fijo Halcón línea Neo, rodada 700c, color azul, con rines de perfil alto y piñón fijo/libre.', 1202000.00, 52, 'uploads/productos/seed-bicicletas-012.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Quimbaya Trail V416 R700c', 'Bicicleta de cicloturismo Quimbaya línea Trail, rodada 700c, color gris, con 27 velocidades y cuadro de acero.', 6587000.00, 49, 'uploads/productos/seed-bicicletas-013.jpg', 'Activo')
ON DUPLICATE KEY UPDATE nombre_producto = nombre_producto;
INSERT INTO producto (id_categoria, nombre_producto, descripcion_producto, precio_producto, cantidad_stock, imagen_producto, estado_producto) VALUES
 (@cat_Bicicletas, 'MTB Sierra Nevada Neo G135 R29', 'Bicicleta de montaña Sierra Nevada línea Neo, rodada 29, color rojo, con doble suspensión y transmisión 1x12.', 7417000.00, 11, 'uploads/productos/seed-bicicletas-014.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Orinoco Comp O924 R700c', 'Bicicleta de ruta Orinoco línea Comp, rodada 700c, color naranja, con ruedas aerodinámicas y cuadro de carbono.', 13582000.00, 5, 'uploads/productos/seed-bicicletas-015.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Quimbaya Trail O744 R700c', 'Bicicleta urbana Quimbaya línea Trail, rodada 700c, color negro, con guardabarros y parrilla trasera.', 2240000.00, 31, 'uploads/productos/seed-bicicletas-016.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Andina Comp O686 R20', 'Bicicleta BMX Andina línea Comp, rodada 20, color naranja, con cuadro de cromoly y pegs incluidos.', 1387000.00, 44, 'uploads/productos/seed-bicicletas-017.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Orinoco Sport H271 R28', 'Bicicleta eléctrica Orinoco línea Sport, rodada 28, color blanco, con pantalla LCD y batería de 500 Wh.', 7880000.00, 45, 'uploads/productos/seed-bicicletas-018.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Pacífico Explorer O707 R700c', 'Bicicleta gravel Pacífico línea Explorer, rodada 700c, color verde, con frenos de disco y anclajes para bikepacking.', 3166000.00, 26, 'uploads/productos/seed-bicicletas-019.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Tayrona Elite Q185 R16', 'Bicicleta plegable Tayrona línea Elite, rodada 16, color negro, con cuadro de aluminio y 7 velocidades.', 1989000.00, 2, 'uploads/productos/seed-bicicletas-020.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Nevado Elite R599 R24', 'Bicicleta infantil Nevado línea Elite, rodada 24, color gris, con cuadro liviano y frenos V-brake.', 1110000.00, 11, 'uploads/productos/seed-bicicletas-021.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Tayrona Classic B316 R700c', 'Bicicleta de piñón fijo Tayrona línea Classic, rodada 700c, color naranja, con piñón fijo/libre y manubrio bullhorn.', 2251000.00, 47, 'uploads/productos/seed-bicicletas-022.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'Touring Nevado Race R922 R26', 'Bicicleta de cicloturismo Nevado línea Race, rodada 26, color verde, con portaequipajes delantero y trasero y cuadro de acero.', 5876000.00, 8, 'uploads/productos/seed-bicicletas-023.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Andina Sport K328 R27.5', 'Bicicleta de montaña Andina línea Sport, rodada 27.5, color amarillo, con suspensión delantera y suspensión delantera.', 2504000.00, 15, 'uploads/productos/seed-bicicletas-024.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'Ruta Orinoco Expert V626 R700c', 'Bicicleta de ruta Orinoco línea Expert, rodada 700c, color naranja, con ruedas aerodinámicas y grupo de 22 velocidades.', 13997000.00, 3, 'uploads/productos/seed-bicicletas-025.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Colibrí Explorer B790 R26', 'Bicicleta urbana Colibrí línea Explorer, rodada 26, color amarillo, con parrilla trasera y sillín confort.', 2173000.00, 30, 'uploads/productos/seed-bicicletas-026.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Cumbre Pro R407 R20', 'Bicicleta BMX Cumbre línea Pro, rodada 20, color negro, con cuadro de cromoly y cuadro de cromoly.', 779000.00, 50, 'uploads/productos/seed-bicicletas-027.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Quimbaya Trail V256 R26', 'Bicicleta eléctrica Quimbaya línea Trail, rodada 26, color amarillo, con batería de 500 Wh y autonomía de 80 km.', 12582000.00, 25, 'uploads/productos/seed-bicicletas-028.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Cóndor Pro O266 R700c', 'Bicicleta gravel Cóndor línea Pro, rodada 700c, color blanco, con manubrio drop y manubrio drop.', 5889000.00, 58, 'uploads/productos/seed-bicicletas-029.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Orinoco Classic V952 R16', 'Bicicleta plegable Orinoco línea Classic, rodada 16, color naranja, con cuadro de aluminio y plegado en 10 segundos.', 2356000.00, 23, 'uploads/productos/seed-bicicletas-030.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Tayrona Comp C269 R16', 'Bicicleta infantil Tayrona línea Comp, rodada 16, color amarillo, con ruedas de entrenamiento y cuadro liviano.', 875000.00, 42, 'uploads/productos/seed-bicicletas-031.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Nevado Expert Q568 R700c', 'Bicicleta de piñón fijo Nevado línea Expert, rodada 700c, color amarillo, con cuadro de acero y manubrio bullhorn.', 1070000.00, 17, 'uploads/productos/seed-bicicletas-032.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Colibrí Race F922 R26', 'Bicicleta de cicloturismo Colibrí línea Race, rodada 26, color negro, con 27 velocidades y cuadro de acero.', 2264000.00, 18, 'uploads/productos/seed-bicicletas-033.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Ráfaga Elite C760 R27.5', 'Bicicleta de montaña Ráfaga línea Elite, rodada 27.5, color amarillo, con transmisión 1x12 y suspensión delantera.', 8082000.00, 43, 'uploads/productos/seed-bicicletas-034.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Cumbre Classic F445 R700c', 'Bicicleta de ruta Cumbre línea Classic, rodada 700c, color naranja, con ruedas aerodinámicas y frenos de disco.', 5382000.00, 7, 'uploads/productos/seed-bicicletas-035.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Magdalena Pro B852 R28', 'Bicicleta urbana Magdalena línea Pro, rodada 28, color rojo, con sillín confort y sillín confort.', 1975000.00, 39, 'uploads/productos/seed-bicicletas-036.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Colibrí Expert R660 R20', 'Bicicleta BMX Colibrí línea Expert, rodada 20, color gris, con rotor 360° y freno U-brake.', 1333000.00, 32, 'uploads/productos/seed-bicicletas-037.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Sierra Nevada Expert P150 R26', 'Bicicleta eléctrica Sierra Nevada línea Expert, rodada 26, color blanco, con autonomía de 80 km y batería de 500 Wh.', 13515000.00, 7, 'uploads/productos/seed-bicicletas-038.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Sierra Nevada Explorer X775 R650b', 'Bicicleta gravel Sierra Nevada línea Explorer, rodada 650b, color negro, con frenos de disco y llantas tubeless.', 4806000.00, 2, 'uploads/productos/seed-bicicletas-039.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Andina Comp T755 R16', 'Bicicleta plegable Andina línea Comp, rodada 16, color naranja, con plegado en 10 segundos y cuadro de aluminio.', 1500000.00, 20, 'uploads/productos/seed-bicicletas-040.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Cumbre Neo N686 R12', 'Bicicleta infantil Cumbre línea Neo, rodada 12, color amarillo, con cuadro liviano y cadena protegida.', 483000.00, 11, 'uploads/productos/seed-bicicletas-041.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Cóndor Expert B995 R700c', 'Bicicleta de piñón fijo Cóndor línea Expert, rodada 700c, color amarillo, con cuadro de acero y cuadro de acero.', 2290000.00, 30, 'uploads/productos/seed-bicicletas-042.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Puma Lite R272 R700c', 'Bicicleta de cicloturismo Puma línea Lite, rodada 700c, color rojo, con dínamo en buje y cuadro de acero.', 3358000.00, 18, 'uploads/productos/seed-bicicletas-043.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Pacífico Neo Z148 R27.5', 'Bicicleta de montaña Pacífico línea Neo, rodada 27.5, color verde, con doble suspensión y doble suspensión.', 2480000.00, 2, 'uploads/productos/seed-bicicletas-044.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Cóndor Trail Y111 R700c', 'Bicicleta de ruta Cóndor línea Trail, rodada 700c, color negro, con cuadro de carbono y grupo de 22 velocidades.', 6370000.00, 6, 'uploads/productos/seed-bicicletas-045.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Nevado Classic D982 R700c', 'Bicicleta urbana Nevado línea Classic, rodada 700c, color negro, con guardabarros y parrilla trasera.', 1240000.00, 10, 'uploads/productos/seed-bicicletas-046.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Puma Max M888 R20', 'Bicicleta BMX Puma línea Max, rodada 20, color rojo, con cuadro de cromoly y freno U-brake.', 641000.00, 22, 'uploads/productos/seed-bicicletas-047.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Pacífico Max H197 R26', 'Bicicleta eléctrica Pacífico línea Max, rodada 26, color verde, con motor central de 250 W y pantalla LCD.', 13717000.00, 29, 'uploads/productos/seed-bicicletas-048.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Cumbre Neo M620 R700c', 'Bicicleta gravel Cumbre línea Neo, rodada 700c, color rojo, con frenos de disco y anclajes para bikepacking.', 9448000.00, 16, 'uploads/productos/seed-bicicletas-049.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Pacífico Lite G975 R16', 'Bicicleta plegable Pacífico línea Lite, rodada 16, color blanco, con 7 velocidades y plegado en 10 segundos.', 963000.00, 40, 'uploads/productos/seed-bicicletas-050.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Puma Lite V482 R24', 'Bicicleta infantil Puma línea Lite, rodada 24, color azul, con ruedas de entrenamiento y cadena protegida.', 828000.00, 22, 'uploads/productos/seed-bicicletas-051.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Pacífico Comp N832 R700c', 'Bicicleta de piñón fijo Pacífico línea Comp, rodada 700c, color gris, con manubrio bullhorn y piñón fijo/libre.', 2245000.00, 54, 'uploads/productos/seed-bicicletas-052.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'Touring Pacífico Explorer F340 R700c', 'Bicicleta de cicloturismo Pacífico línea Explorer, rodada 700c, color azul, con portaequipajes delantero y trasero y cuadro de acero.', 3078000.00, 9, 'uploads/productos/seed-bicicletas-053.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Pacífico Race R685 R27.5', 'Bicicleta de montaña Pacífico línea Race, rodada 27.5, color azul, con transmisión 1x12 y frenos de disco hidráulicos.', 4342000.00, 41, 'uploads/productos/seed-bicicletas-054.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Nevado Classic N192 R700c', 'Bicicleta de ruta Nevado línea Classic, rodada 700c, color verde, con ruedas aerodinámicas y ruedas aerodinámicas.', 13977000.00, 40, 'uploads/productos/seed-bicicletas-055.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Cumbre Max V915 R700c', 'Bicicleta urbana Cumbre línea Max, rodada 700c, color azul, con parrilla trasera y cambios internos.', 1607000.00, 23, 'uploads/productos/seed-bicicletas-056.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Cóndor Classic O313 R20', 'Bicicleta BMX Cóndor línea Classic, rodada 20, color verde, con cuadro de cromoly y rotor 360°.', 1426000.00, 54, 'uploads/productos/seed-bicicletas-057.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Colibrí Classic L642 R27.5', 'Bicicleta eléctrica Colibrí línea Classic, rodada 27.5, color naranja, con batería de 500 Wh y autonomía de 80 km.', 8128000.00, 0, 'uploads/productos/seed-bicicletas-058.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Pacífico Comp P829 R650b', 'Bicicleta gravel Pacífico línea Comp, rodada 650b, color blanco, con llantas tubeless y anclajes para bikepacking.', 8189000.00, 3, 'uploads/productos/seed-bicicletas-059.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Pacífico Neo K554 R16', 'Bicicleta plegable Pacífico línea Neo, rodada 16, color azul, con plegado en 10 segundos y cuadro de aluminio.', 3743000.00, 40, 'uploads/productos/seed-bicicletas-060.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Colibrí Elite N243 R16', 'Bicicleta infantil Colibrí línea Elite, rodada 16, color amarillo, con ruedas de entrenamiento y frenos V-brake.', 1091000.00, 41, 'uploads/productos/seed-bicicletas-061.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Puma Race M212 R700c', 'Bicicleta de piñón fijo Puma línea Race, rodada 700c, color gris, con cuadro de acero y manubrio bullhorn.', 2479000.00, 20, 'uploads/productos/seed-bicicletas-062.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Cóndor Explorer P193 R700c', 'Bicicleta de cicloturismo Cóndor línea Explorer, rodada 700c, color blanco, con portaequipajes delantero y trasero y cuadro de acero.', 5511000.00, 10, 'uploads/productos/seed-bicicletas-063.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'MTB Cóndor Classic L138 R29', 'Bicicleta de montaña Cóndor línea Classic, rodada 29, color azul, con doble suspensión y suspensión delantera.', 4693000.00, 3, 'uploads/productos/seed-bicicletas-064.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Orinoco Sport L105 R700c', 'Bicicleta de ruta Orinoco línea Sport, rodada 700c, color naranja, con frenos de disco y ruedas aerodinámicas.', 6642000.00, 7, 'uploads/productos/seed-bicicletas-065.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Sierra Nevada Pro Y111 R700c', 'Bicicleta urbana Sierra Nevada línea Pro, rodada 700c, color gris, con guardabarros y parrilla trasera.', 1066000.00, 52, 'uploads/productos/seed-bicicletas-066.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Volcán Comp N172 R20', 'Bicicleta BMX Volcán línea Comp, rodada 20, color naranja, con cuadro de cromoly y freno U-brake.', 1197000.00, 41, 'uploads/productos/seed-bicicletas-067.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Ráfaga Trail J951 R27.5', 'Bicicleta eléctrica Ráfaga línea Trail, rodada 27.5, color verde, con pantalla LCD y pantalla LCD.', 5705000.00, 48, 'uploads/productos/seed-bicicletas-068.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Ráfaga Race X286 R650b', 'Bicicleta gravel Ráfaga línea Race, rodada 650b, color naranja, con frenos de disco y frenos de disco.', 7047000.00, 25, 'uploads/productos/seed-bicicletas-069.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Puma Lite H887 R20', 'Bicicleta plegable Puma línea Lite, rodada 20, color blanco, con 7 velocidades y bolsa de transporte.', 2548000.00, 7, 'uploads/productos/seed-bicicletas-070.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Sierra Nevada Comp Z596 R12', 'Bicicleta infantil Sierra Nevada línea Comp, rodada 12, color verde, con frenos V-brake y frenos V-brake.', 715000.00, 54, 'uploads/productos/seed-bicicletas-071.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Colibrí Expert Y765 R700c', 'Bicicleta de piñón fijo Colibrí línea Expert, rodada 700c, color amarillo, con manubrio bullhorn y cuadro de acero.', 1762000.00, 52, 'uploads/productos/seed-bicicletas-072.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Andina Max E100 R700c', 'Bicicleta de cicloturismo Andina línea Max, rodada 700c, color azul, con dínamo en buje y 27 velocidades.', 5211000.00, 44, 'uploads/productos/seed-bicicletas-073.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Nevado Explorer Y970 R29', 'Bicicleta de montaña Nevado línea Explorer, rodada 29, color rojo, con suspensión delantera y suspensión delantera.', 1523000.00, 14, 'uploads/productos/seed-bicicletas-074.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Pacífico Trail Z470 R700c', 'Bicicleta de ruta Pacífico línea Trail, rodada 700c, color negro, con cuadro de carbono y frenos de disco.', 8108000.00, 13, 'uploads/productos/seed-bicicletas-075.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Quimbaya Race T900 R26', 'Bicicleta urbana Quimbaya línea Race, rodada 26, color amarillo, con guardabarros y sillín confort.', 1706000.00, 59, 'uploads/productos/seed-bicicletas-076.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Tayrona Explorer S704 R20', 'Bicicleta BMX Tayrona línea Explorer, rodada 20, color blanco, con freno U-brake y cuadro de cromoly.', 707000.00, 59, 'uploads/productos/seed-bicicletas-077.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Andina Expert K957 R27.5', 'Bicicleta eléctrica Andina línea Expert, rodada 27.5, color verde, con batería de 500 Wh y batería de 500 Wh.', 9858000.00, 5, 'uploads/productos/seed-bicicletas-078.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Sierra Nevada Pro P616 R700c', 'Bicicleta gravel Sierra Nevada línea Pro, rodada 700c, color azul, con frenos de disco y anclajes para bikepacking.', 7534000.00, 43, 'uploads/productos/seed-bicicletas-079.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Ráfaga Expert N771 R16', 'Bicicleta plegable Ráfaga línea Expert, rodada 16, color gris, con cuadro de aluminio y cuadro de aluminio.', 1058000.00, 15, 'uploads/productos/seed-bicicletas-080.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Magdalena Pro U547 R24', 'Bicicleta infantil Magdalena línea Pro, rodada 24, color gris, con cuadro liviano y cadena protegida.', 472000.00, 11, 'uploads/productos/seed-bicicletas-081.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Puma Neo U861 R700c', 'Bicicleta de piñón fijo Puma línea Neo, rodada 700c, color amarillo, con cuadro de acero y rines de perfil alto.', 1804000.00, 60, 'uploads/productos/seed-bicicletas-082.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Nevado Expert O920 R26', 'Bicicleta de cicloturismo Nevado línea Expert, rodada 26, color amarillo, con portaequipajes delantero y trasero y portaequipajes delantero y trasero.', 3182000.00, 53, 'uploads/productos/seed-bicicletas-083.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Cumbre Lite D524 R27.5', 'Bicicleta de montaña Cumbre línea Lite, rodada 27.5, color gris, con frenos de disco hidráulicos y frenos de disco hidráulicos.', 1764000.00, 30, 'uploads/productos/seed-bicicletas-084.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Quimbaya Trail I712 R700c', 'Bicicleta de ruta Quimbaya línea Trail, rodada 700c, color gris, con frenos de disco y frenos de disco.', 11874000.00, 14, 'uploads/productos/seed-bicicletas-085.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Nevado Elite O952 R700c', 'Bicicleta urbana Nevado línea Elite, rodada 700c, color rojo, con guardabarros y sillín confort.', 1341000.00, 23, 'uploads/productos/seed-bicicletas-086.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Cumbre Explorer C272 R20', 'Bicicleta BMX Cumbre línea Explorer, rodada 20, color gris, con cuadro de cromoly y rotor 360°.', 1640000.00, 0, 'uploads/productos/seed-bicicletas-087.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Volcán Max H241 R27.5', 'Bicicleta eléctrica Volcán línea Max, rodada 27.5, color gris, con pantalla LCD y autonomía de 80 km.', 5144000.00, 56, 'uploads/productos/seed-bicicletas-001.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Cumbre Explorer F552 R650b', 'Bicicleta gravel Cumbre línea Explorer, rodada 650b, color verde, con manubrio drop y frenos de disco.', 6318000.00, 0, 'uploads/productos/seed-bicicletas-002.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Nevado Sport J430 R16', 'Bicicleta plegable Nevado línea Sport, rodada 16, color negro, con cuadro de aluminio y bolsa de transporte.', 2264000.00, 21, 'uploads/productos/seed-bicicletas-003.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Volcán Elite Z325 R16', 'Bicicleta infantil Volcán línea Elite, rodada 16, color negro, con frenos V-brake y ruedas de entrenamiento.', 827000.00, 5, 'uploads/productos/seed-bicicletas-004.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Volcán Classic L785 R700c', 'Bicicleta de piñón fijo Volcán línea Classic, rodada 700c, color gris, con cuadro de acero y manubrio bullhorn.', 1552000.00, 32, 'uploads/productos/seed-bicicletas-005.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Tayrona Classic Y560 R26', 'Bicicleta de cicloturismo Tayrona línea Classic, rodada 26, color naranja, con cuadro de acero y portaequipajes delantero y trasero.', 2225000.00, 0, 'uploads/productos/seed-bicicletas-006.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Andina Race X160 R27.5', 'Bicicleta de montaña Andina línea Race, rodada 27.5, color azul, con suspensión delantera y suspensión delantera.', 1432000.00, 26, 'uploads/productos/seed-bicicletas-007.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Volcán Lite F196 R700c', 'Bicicleta de ruta Volcán línea Lite, rodada 700c, color azul, con cuadro de carbono y frenos de disco.', 11967000.00, 47, 'uploads/productos/seed-bicicletas-008.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Cóndor Sport Y273 R700c', 'Bicicleta urbana Cóndor línea Sport, rodada 700c, color negro, con guardabarros y guardabarros.', 1530000.00, 33, 'uploads/productos/seed-bicicletas-009.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Puma Elite Z151 R20', 'Bicicleta BMX Puma línea Elite, rodada 20, color azul, con pegs incluidos y pegs incluidos.', 2189000.00, 2, 'uploads/productos/seed-bicicletas-010.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Volcán Classic U970 R27.5', 'Bicicleta eléctrica Volcán línea Classic, rodada 27.5, color gris, con motor central de 250 W y batería de 500 Wh.', 8495000.00, 40, 'uploads/productos/seed-bicicletas-011.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Andina Elite B966 R650b', 'Bicicleta gravel Andina línea Elite, rodada 650b, color gris, con frenos de disco y anclajes para bikepacking.', 6840000.00, 0, 'uploads/productos/seed-bicicletas-012.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Orinoco Elite S921 R20', 'Bicicleta plegable Orinoco línea Elite, rodada 20, color verde, con bolsa de transporte y bolsa de transporte.', 1706000.00, 8, 'uploads/productos/seed-bicicletas-013.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Volcán Lite K611 R12', 'Bicicleta infantil Volcán línea Lite, rodada 12, color azul, con cuadro liviano y cadena protegida.', 815000.00, 31, 'uploads/productos/seed-bicicletas-014.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Cumbre Neo K277 R700c', 'Bicicleta de piñón fijo Cumbre línea Neo, rodada 700c, color gris, con piñón fijo/libre y rines de perfil alto.', 2066000.00, 23, 'uploads/productos/seed-bicicletas-015.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Cumbre Elite E641 R26', 'Bicicleta de cicloturismo Cumbre línea Elite, rodada 26, color verde, con 27 velocidades y 27 velocidades.', 4907000.00, 25, 'uploads/productos/seed-bicicletas-016.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Andina Sport N505 R29', 'Bicicleta de montaña Andina línea Sport, rodada 29, color naranja, con suspensión delantera y frenos de disco hidráulicos.', 7183000.00, 15, 'uploads/productos/seed-bicicletas-017.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Colibrí Explorer N127 R700c', 'Bicicleta de ruta Colibrí línea Explorer, rodada 700c, color negro, con frenos de disco y ruedas aerodinámicas.', 14364000.00, 0, 'uploads/productos/seed-bicicletas-018.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Cóndor Classic Y583 R700c', 'Bicicleta urbana Cóndor línea Classic, rodada 700c, color naranja, con sillín confort y parrilla trasera.', 852000.00, 18, 'uploads/productos/seed-bicicletas-019.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Tayrona Sport F108 R20', 'Bicicleta BMX Tayrona línea Sport, rodada 20, color gris, con cuadro de cromoly y rotor 360°.', 967000.00, 29, 'uploads/productos/seed-bicicletas-020.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Sierra Nevada Sport C486 R26', 'Bicicleta eléctrica Sierra Nevada línea Sport, rodada 26, color azul, con autonomía de 80 km y pantalla LCD.', 5913000.00, 3, 'uploads/productos/seed-bicicletas-021.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Cóndor Pro U773 R700c', 'Bicicleta gravel Cóndor línea Pro, rodada 700c, color negro, con manubrio drop y llantas tubeless.', 9640000.00, 43, 'uploads/productos/seed-bicicletas-022.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Ráfaga Neo X222 R16', 'Bicicleta plegable Ráfaga línea Neo, rodada 16, color gris, con cuadro de aluminio y 7 velocidades.', 3958000.00, 6, 'uploads/productos/seed-bicicletas-023.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Sierra Nevada Neo X665 R16', 'Bicicleta infantil Sierra Nevada línea Neo, rodada 16, color blanco, con cuadro liviano y cadena protegida.', 462000.00, 0, 'uploads/productos/seed-bicicletas-024.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Quimbaya Race F898 R700c', 'Bicicleta de piñón fijo Quimbaya línea Race, rodada 700c, color rojo, con rines de perfil alto y piñón fijo/libre.', 2580000.00, 42, 'uploads/productos/seed-bicicletas-025.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Andina Classic Q295 R26', 'Bicicleta de cicloturismo Andina línea Classic, rodada 26, color azul, con dínamo en buje y dínamo en buje.', 5794000.00, 54, 'uploads/productos/seed-bicicletas-026.jpg', 'Activo')
ON DUPLICATE KEY UPDATE nombre_producto = nombre_producto;
INSERT INTO producto (id_categoria, nombre_producto, descripcion_producto, precio_producto, cantidad_stock, imagen_producto, estado_producto) VALUES
 (@cat_Bicicletas, 'MTB Magdalena Neo G338 R29', 'Bicicleta de montaña Magdalena línea Neo, rodada 29, color gris, con transmisión 1x12 y suspensión delantera.', 7247000.00, 55, 'uploads/productos/seed-bicicletas-027.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Sierra Nevada Comp O673 R700c', 'Bicicleta de ruta Sierra Nevada línea Comp, rodada 700c, color blanco, con grupo de 22 velocidades y grupo de 22 velocidades.', 5964000.00, 60, 'uploads/productos/seed-bicicletas-028.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Andina Elite M265 R28', 'Bicicleta urbana Andina línea Elite, rodada 28, color azul, con guardabarros y parrilla trasera.', 970000.00, 16, 'uploads/productos/seed-bicicletas-029.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Andina Race Q465 R20', 'Bicicleta BMX Andina línea Race, rodada 20, color blanco, con freno U-brake y freno U-brake.', 1536000.00, 48, 'uploads/productos/seed-bicicletas-030.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Ráfaga Max U202 R26', 'Bicicleta eléctrica Ráfaga línea Max, rodada 26, color naranja, con batería de 500 Wh y batería de 500 Wh.', 12451000.00, 31, 'uploads/productos/seed-bicicletas-031.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Orinoco Race C501 R700c', 'Bicicleta gravel Orinoco línea Race, rodada 700c, color negro, con anclajes para bikepacking y frenos de disco.', 7604000.00, 30, 'uploads/productos/seed-bicicletas-032.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Andina Lite T661 R20', 'Bicicleta plegable Andina línea Lite, rodada 20, color naranja, con cuadro de aluminio y plegado en 10 segundos.', 2222000.00, 43, 'uploads/productos/seed-bicicletas-033.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Puma Pro S122 R20', 'Bicicleta infantil Puma línea Pro, rodada 20, color naranja, con cadena protegida y frenos V-brake.', 1022000.00, 2, 'uploads/productos/seed-bicicletas-034.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Magdalena Sport P515 R700c', 'Bicicleta de piñón fijo Magdalena línea Sport, rodada 700c, color blanco, con cuadro de acero y rines de perfil alto.', 2245000.00, 51, 'uploads/productos/seed-bicicletas-035.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Quimbaya Lite Q773 R700c', 'Bicicleta de cicloturismo Quimbaya línea Lite, rodada 700c, color azul, con cuadro de acero y dínamo en buje.', 5493000.00, 19, 'uploads/productos/seed-bicicletas-036.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Tayrona Elite R946 R29', 'Bicicleta de montaña Tayrona línea Elite, rodada 29, color gris, con frenos de disco hidráulicos y frenos de disco hidráulicos.', 2581000.00, 9, 'uploads/productos/seed-bicicletas-037.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Quimbaya Trail I857 R700c', 'Bicicleta de ruta Quimbaya línea Trail, rodada 700c, color azul, con grupo de 22 velocidades y grupo de 22 velocidades.', 10985000.00, 58, 'uploads/productos/seed-bicicletas-038.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Magdalena Max X674 R28', 'Bicicleta urbana Magdalena línea Max, rodada 28, color negro, con cambios internos y sillín confort.', 1472000.00, 58, 'uploads/productos/seed-bicicletas-039.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Quimbaya Comp H794 R20', 'Bicicleta BMX Quimbaya línea Comp, rodada 20, color blanco, con rotor 360° y rotor 360°.', 1562000.00, 38, 'uploads/productos/seed-bicicletas-040.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Ráfaga Lite A473 R26', 'Bicicleta eléctrica Ráfaga línea Lite, rodada 26, color rojo, con pantalla LCD y pantalla LCD.', 6302000.00, 49, 'uploads/productos/seed-bicicletas-041.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Andina Elite D237 R700c', 'Bicicleta gravel Andina línea Elite, rodada 700c, color amarillo, con frenos de disco y frenos de disco.', 9200000.00, 18, 'uploads/productos/seed-bicicletas-042.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Puma Max G760 R16', 'Bicicleta plegable Puma línea Max, rodada 16, color amarillo, con plegado en 10 segundos y plegado en 10 segundos.', 3136000.00, 49, 'uploads/productos/seed-bicicletas-043.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Orinoco Max R992 R12', 'Bicicleta infantil Orinoco línea Max, rodada 12, color negro, con cuadro liviano y cadena protegida.', 918000.00, 36, 'uploads/productos/seed-bicicletas-044.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Halcón Race W376 R700c', 'Bicicleta de piñón fijo Halcón línea Race, rodada 700c, color verde, con manubrio bullhorn y cuadro de acero.', 1448000.00, 41, 'uploads/productos/seed-bicicletas-045.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Halcón Expert Y298 R26', 'Bicicleta de cicloturismo Halcón línea Expert, rodada 26, color rojo, con portaequipajes delantero y trasero y dínamo en buje.', 2367000.00, 0, 'uploads/productos/seed-bicicletas-046.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Halcón Elite D714 R29', 'Bicicleta de montaña Halcón línea Elite, rodada 29, color naranja, con suspensión delantera y transmisión 1x12.', 4245000.00, 0, 'uploads/productos/seed-bicicletas-047.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Magdalena Sport B949 R700c', 'Bicicleta de ruta Magdalena línea Sport, rodada 700c, color amarillo, con grupo de 22 velocidades y ruedas aerodinámicas.', 10991000.00, 45, 'uploads/productos/seed-bicicletas-048.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Colibrí Trail Q195 R700c', 'Bicicleta urbana Colibrí línea Trail, rodada 700c, color azul, con sillín confort y guardabarros.', 1453000.00, 6, 'uploads/productos/seed-bicicletas-049.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Cumbre Max H927 R20', 'Bicicleta BMX Cumbre línea Max, rodada 20, color rojo, con cuadro de cromoly y pegs incluidos.', 2174000.00, 5, 'uploads/productos/seed-bicicletas-050.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Halcón Max X130 R26', 'Bicicleta eléctrica Halcón línea Max, rodada 26, color blanco, con pantalla LCD y motor central de 250 W.', 8747000.00, 11, 'uploads/productos/seed-bicicletas-051.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Colibrí Explorer W795 R650b', 'Bicicleta gravel Colibrí línea Explorer, rodada 650b, color azul, con llantas tubeless y frenos de disco.', 4712000.00, 22, 'uploads/productos/seed-bicicletas-052.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Colibrí Sport N194 R20', 'Bicicleta plegable Colibrí línea Sport, rodada 20, color blanco, con cuadro de aluminio y bolsa de transporte.', 2291000.00, 0, 'uploads/productos/seed-bicicletas-053.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Cumbre Pro B430 R12', 'Bicicleta infantil Cumbre línea Pro, rodada 12, color negro, con cuadro liviano y cuadro liviano.', 461000.00, 0, 'uploads/productos/seed-bicicletas-054.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Puma Comp F993 R700c', 'Bicicleta de piñón fijo Puma línea Comp, rodada 700c, color gris, con cuadro de acero y piñón fijo/libre.', 2472000.00, 1, 'uploads/productos/seed-bicicletas-055.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Tayrona Pro B225 R700c', 'Bicicleta de cicloturismo Tayrona línea Pro, rodada 700c, color blanco, con portaequipajes delantero y trasero y cuadro de acero.', 4320000.00, 42, 'uploads/productos/seed-bicicletas-056.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Quimbaya Neo V121 R29', 'Bicicleta de montaña Quimbaya línea Neo, rodada 29, color negro, con doble suspensión y transmisión 1x12.', 8311000.00, 0, 'uploads/productos/seed-bicicletas-057.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Puma Max D166 R700c', 'Bicicleta de ruta Puma línea Max, rodada 700c, color negro, con grupo de 22 velocidades y cuadro de carbono.', 8923000.00, 20, 'uploads/productos/seed-bicicletas-058.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Magdalena Sport M894 R700c', 'Bicicleta urbana Magdalena línea Sport, rodada 700c, color amarillo, con sillín confort y guardabarros.', 1207000.00, 23, 'uploads/productos/seed-bicicletas-059.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Andina Neo D758 R20', 'Bicicleta BMX Andina línea Neo, rodada 20, color verde, con rotor 360° y rotor 360°.', 1863000.00, 32, 'uploads/productos/seed-bicicletas-060.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Pacífico Explorer H323 R26', 'Bicicleta eléctrica Pacífico línea Explorer, rodada 26, color rojo, con motor central de 250 W y batería de 500 Wh.', 6256000.00, 13, 'uploads/productos/seed-bicicletas-061.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Nevado Race X195 R650b', 'Bicicleta gravel Nevado línea Race, rodada 650b, color blanco, con llantas tubeless y frenos de disco.', 9812000.00, 39, 'uploads/productos/seed-bicicletas-062.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Cumbre Sport Z658 R16', 'Bicicleta plegable Cumbre línea Sport, rodada 16, color verde, con bolsa de transporte y 7 velocidades.', 1813000.00, 44, 'uploads/productos/seed-bicicletas-063.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Colibrí Comp P845 R20', 'Bicicleta infantil Colibrí línea Comp, rodada 20, color negro, con cuadro liviano y frenos V-brake.', 777000.00, 10, 'uploads/productos/seed-bicicletas-064.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Andina Explorer O211 R700c', 'Bicicleta de piñón fijo Andina línea Explorer, rodada 700c, color gris, con cuadro de acero y rines de perfil alto.', 1135000.00, 6, 'uploads/productos/seed-bicicletas-065.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Quimbaya Lite V743 R700c', 'Bicicleta de cicloturismo Quimbaya línea Lite, rodada 700c, color rojo, con dínamo en buje y cuadro de acero.', 5209000.00, 51, 'uploads/productos/seed-bicicletas-066.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Colibrí Explorer N526 R29', 'Bicicleta de montaña Colibrí línea Explorer, rodada 29, color azul, con frenos de disco hidráulicos y frenos de disco hidráulicos.', 2476000.00, 8, 'uploads/productos/seed-bicicletas-067.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Orinoco Trail O967 R700c', 'Bicicleta de ruta Orinoco línea Trail, rodada 700c, color negro, con ruedas aerodinámicas y grupo de 22 velocidades.', 2964000.00, 28, 'uploads/productos/seed-bicicletas-068.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Pacífico Max I726 R700c', 'Bicicleta urbana Pacífico línea Max, rodada 700c, color blanco, con cambios internos y guardabarros.', 2113000.00, 5, 'uploads/productos/seed-bicicletas-069.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Orinoco Trail D918 R20', 'Bicicleta BMX Orinoco línea Trail, rodada 20, color naranja, con cuadro de cromoly y cuadro de cromoly.', 725000.00, 14, 'uploads/productos/seed-bicicletas-070.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Magdalena Max G477 R26', 'Bicicleta eléctrica Magdalena línea Max, rodada 26, color rojo, con pantalla LCD y motor central de 250 W.', 12135000.00, 9, 'uploads/productos/seed-bicicletas-071.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Pacífico Trail V407 R700c', 'Bicicleta gravel Pacífico línea Trail, rodada 700c, color naranja, con manubrio drop y manubrio drop.', 3343000.00, 56, 'uploads/productos/seed-bicicletas-072.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Puma Sport S749 R20', 'Bicicleta plegable Puma línea Sport, rodada 20, color rojo, con plegado en 10 segundos y bolsa de transporte.', 3227000.00, 30, 'uploads/productos/seed-bicicletas-073.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Orinoco Lite P448 R24', 'Bicicleta infantil Orinoco línea Lite, rodada 24, color rojo, con ruedas de entrenamiento y cadena protegida.', 808000.00, 54, 'uploads/productos/seed-bicicletas-074.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'Fixie Volcán Sport F590 R700c', 'Bicicleta de piñón fijo Volcán línea Sport, rodada 700c, color verde, con manubrio bullhorn y cuadro de acero.', 1169000.00, 43, 'uploads/productos/seed-bicicletas-075.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Puma Pro F955 R700c', 'Bicicleta de cicloturismo Puma línea Pro, rodada 700c, color gris, con 27 velocidades y 27 velocidades.', 3709000.00, 51, 'uploads/productos/seed-bicicletas-076.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Ráfaga Trail Q698 R27.5', 'Bicicleta de montaña Ráfaga línea Trail, rodada 27.5, color rojo, con suspensión delantera y frenos de disco hidráulicos.', 2740000.00, 19, 'uploads/productos/seed-bicicletas-077.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Nevado Max P750 R700c', 'Bicicleta de ruta Nevado línea Max, rodada 700c, color azul, con frenos de disco y frenos de disco.', 7037000.00, 45, 'uploads/productos/seed-bicicletas-078.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Tayrona Sport Y311 R700c', 'Bicicleta urbana Tayrona línea Sport, rodada 700c, color gris, con sillín confort y parrilla trasera.', 857000.00, 3, 'uploads/productos/seed-bicicletas-079.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Puma Elite R772 R20', 'Bicicleta BMX Puma línea Elite, rodada 20, color gris, con pegs incluidos y freno U-brake.', 1392000.00, 34, 'uploads/productos/seed-bicicletas-080.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Orinoco Sport S891 R26', 'Bicicleta eléctrica Orinoco línea Sport, rodada 26, color azul, con batería de 500 Wh y autonomía de 80 km.', 9179000.00, 1, 'uploads/productos/seed-bicicletas-081.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Volcán Expert C598 R700c', 'Bicicleta gravel Volcán línea Expert, rodada 700c, color negro, con anclajes para bikepacking y llantas tubeless.', 9844000.00, 24, 'uploads/productos/seed-bicicletas-082.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Nevado Lite R423 R20', 'Bicicleta plegable Nevado línea Lite, rodada 20, color naranja, con cuadro de aluminio y bolsa de transporte.', 1117000.00, 29, 'uploads/productos/seed-bicicletas-083.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Halcón Lite A862 R24', 'Bicicleta infantil Halcón línea Lite, rodada 24, color negro, con frenos V-brake y ruedas de entrenamiento.', 562000.00, 59, 'uploads/productos/seed-bicicletas-084.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Magdalena Elite Z817 R700c', 'Bicicleta de piñón fijo Magdalena línea Elite, rodada 700c, color blanco, con rines de perfil alto y cuadro de acero.', 1797000.00, 24, 'uploads/productos/seed-bicicletas-085.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Tayrona Trail J791 R700c', 'Bicicleta de cicloturismo Tayrona línea Trail, rodada 700c, color amarillo, con portaequipajes delantero y trasero y portaequipajes delantero y trasero.', 3317000.00, 44, 'uploads/productos/seed-bicicletas-086.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Cumbre Trail F515 R27.5', 'Bicicleta de montaña Cumbre línea Trail, rodada 27.5, color negro, con frenos de disco hidráulicos y suspensión delantera.', 5441000.00, 44, 'uploads/productos/seed-bicicletas-087.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Colibrí Sport C738 R700c', 'Bicicleta de ruta Colibrí línea Sport, rodada 700c, color rojo, con cuadro de carbono y ruedas aerodinámicas.', 3519000.00, 22, 'uploads/productos/seed-bicicletas-001.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Sierra Nevada Explorer F207 R28', 'Bicicleta urbana Sierra Nevada línea Explorer, rodada 28, color naranja, con parrilla trasera y cambios internos.', 1035000.00, 4, 'uploads/productos/seed-bicicletas-002.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Tayrona Neo D725 R20', 'Bicicleta BMX Tayrona línea Neo, rodada 20, color negro, con rotor 360° y rotor 360°.', 1436000.00, 37, 'uploads/productos/seed-bicicletas-003.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Sierra Nevada Sport V951 R27.5', 'Bicicleta eléctrica Sierra Nevada línea Sport, rodada 27.5, color azul, con autonomía de 80 km y autonomía de 80 km.', 8325000.00, 44, 'uploads/productos/seed-bicicletas-004.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Nevado Pro M392 R650b', 'Bicicleta gravel Nevado línea Pro, rodada 650b, color naranja, con anclajes para bikepacking y frenos de disco.', 5244000.00, 7, 'uploads/productos/seed-bicicletas-005.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Nevado Neo K100 R20', 'Bicicleta plegable Nevado línea Neo, rodada 20, color amarillo, con plegado en 10 segundos y bolsa de transporte.', 2635000.00, 29, 'uploads/productos/seed-bicicletas-006.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Magdalena Classic M356 R12', 'Bicicleta infantil Magdalena línea Classic, rodada 12, color rojo, con frenos V-brake y cadena protegida.', 807000.00, 57, 'uploads/productos/seed-bicicletas-007.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Orinoco Explorer E336 R700c', 'Bicicleta de piñón fijo Orinoco línea Explorer, rodada 700c, color azul, con manubrio bullhorn y cuadro de acero.', 1871000.00, 2, 'uploads/productos/seed-bicicletas-008.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Orinoco Trail P466 R26', 'Bicicleta de cicloturismo Orinoco línea Trail, rodada 26, color verde, con portaequipajes delantero y trasero y cuadro de acero.', 6735000.00, 43, 'uploads/productos/seed-bicicletas-009.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Nevado Comp D311 R29', 'Bicicleta de montaña Nevado línea Comp, rodada 29, color negro, con frenos de disco hidráulicos y suspensión delantera.', 8629000.00, 24, 'uploads/productos/seed-bicicletas-010.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Cumbre Trail P375 R700c', 'Bicicleta de ruta Cumbre línea Trail, rodada 700c, color amarillo, con frenos de disco y ruedas aerodinámicas.', 12434000.00, 3, 'uploads/productos/seed-bicicletas-011.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'Urbana Ráfaga Neo I189 R26', 'Bicicleta urbana Ráfaga línea Neo, rodada 26, color amarillo, con sillín confort y parrilla trasera.', 996000.00, 14, 'uploads/productos/seed-bicicletas-012.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Halcón Pro P614 R20', 'Bicicleta BMX Halcón línea Pro, rodada 20, color verde, con pegs incluidos y freno U-brake.', 1791000.00, 12, 'uploads/productos/seed-bicicletas-013.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Colibrí Classic G502 R27.5', 'Bicicleta eléctrica Colibrí línea Classic, rodada 27.5, color rojo, con autonomía de 80 km y pantalla LCD.', 8218000.00, 26, 'uploads/productos/seed-bicicletas-014.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Puma Expert B572 R700c', 'Bicicleta gravel Puma línea Expert, rodada 700c, color verde, con frenos de disco y manubrio drop.', 6542000.00, 47, 'uploads/productos/seed-bicicletas-015.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Puma Sport R607 R20', 'Bicicleta plegable Puma línea Sport, rodada 20, color amarillo, con bolsa de transporte y bolsa de transporte.', 3747000.00, 23, 'uploads/productos/seed-bicicletas-016.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Cóndor Expert I580 R12', 'Bicicleta infantil Cóndor línea Expert, rodada 12, color naranja, con cadena protegida y frenos V-brake.', 378000.00, 6, 'uploads/productos/seed-bicicletas-017.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Andina Expert W351 R700c', 'Bicicleta de piñón fijo Andina línea Expert, rodada 700c, color naranja, con cuadro de acero y rines de perfil alto.', 1615000.00, 7, 'uploads/productos/seed-bicicletas-018.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Volcán Trail K908 R700c', 'Bicicleta de cicloturismo Volcán línea Trail, rodada 700c, color naranja, con portaequipajes delantero y trasero y portaequipajes delantero y trasero.', 3486000.00, 15, 'uploads/productos/seed-bicicletas-019.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Andina Lite U440 R29', 'Bicicleta de montaña Andina línea Lite, rodada 29, color blanco, con frenos de disco hidráulicos y suspensión delantera.', 1630000.00, 37, 'uploads/productos/seed-bicicletas-020.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Cumbre Expert C360 R700c', 'Bicicleta de ruta Cumbre línea Expert, rodada 700c, color rojo, con cuadro de carbono y ruedas aerodinámicas.', 11258000.00, 23, 'uploads/productos/seed-bicicletas-021.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Pacífico Elite G619 R26', 'Bicicleta urbana Pacífico línea Elite, rodada 26, color negro, con sillín confort y guardabarros.', 786000.00, 46, 'uploads/productos/seed-bicicletas-022.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Quimbaya Neo I781 R20', 'Bicicleta BMX Quimbaya línea Neo, rodada 20, color amarillo, con freno U-brake y freno U-brake.', 1393000.00, 55, 'uploads/productos/seed-bicicletas-023.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Volcán Comp M153 R28', 'Bicicleta eléctrica Volcán línea Comp, rodada 28, color negro, con autonomía de 80 km y motor central de 250 W.', 4951000.00, 57, 'uploads/productos/seed-bicicletas-024.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Sierra Nevada Comp Y371 R700c', 'Bicicleta gravel Sierra Nevada línea Comp, rodada 700c, color verde, con frenos de disco y manubrio drop.', 3814000.00, 4, 'uploads/productos/seed-bicicletas-025.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Sierra Nevada Explorer X618 R16', 'Bicicleta plegable Sierra Nevada línea Explorer, rodada 16, color amarillo, con plegado en 10 segundos y cuadro de aluminio.', 1596000.00, 29, 'uploads/productos/seed-bicicletas-026.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Volcán Comp O998 R12', 'Bicicleta infantil Volcán línea Comp, rodada 12, color rojo, con cuadro liviano y frenos V-brake.', 1083000.00, 3, 'uploads/productos/seed-bicicletas-027.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Halcón Lite P198 R700c', 'Bicicleta de piñón fijo Halcón línea Lite, rodada 700c, color gris, con piñón fijo/libre y cuadro de acero.', 924000.00, 6, 'uploads/productos/seed-bicicletas-028.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Sierra Nevada Classic E725 R26', 'Bicicleta de cicloturismo Sierra Nevada línea Classic, rodada 26, color blanco, con 27 velocidades y dínamo en buje.', 2714000.00, 4, 'uploads/productos/seed-bicicletas-029.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'MTB Quimbaya Explorer K184 R29', 'Bicicleta de montaña Quimbaya línea Explorer, rodada 29, color blanco, con suspensión delantera y frenos de disco hidráulicos.', 7499000.00, 50, 'uploads/productos/seed-bicicletas-030.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Orinoco Lite Q340 R700c', 'Bicicleta de ruta Orinoco línea Lite, rodada 700c, color negro, con ruedas aerodinámicas y frenos de disco.', 8621000.00, 38, 'uploads/productos/seed-bicicletas-031.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Sierra Nevada Max C285 R26', 'Bicicleta urbana Sierra Nevada línea Max, rodada 26, color azul, con parrilla trasera y guardabarros.', 2481000.00, 34, 'uploads/productos/seed-bicicletas-032.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'BMX Orinoco Neo S492 R20', 'Bicicleta BMX Orinoco línea Neo, rodada 20, color negro, con cuadro de cromoly y cuadro de cromoly.', 1911000.00, 47, 'uploads/productos/seed-bicicletas-033.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Magdalena Trail H740 R28', 'Bicicleta eléctrica Magdalena línea Trail, rodada 28, color verde, con pantalla LCD y pantalla LCD.', 5091000.00, 56, 'uploads/productos/seed-bicicletas-034.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Nevado Race D234 R650b', 'Bicicleta gravel Nevado línea Race, rodada 650b, color amarillo, con frenos de disco y anclajes para bikepacking.', 9594000.00, 47, 'uploads/productos/seed-bicicletas-035.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Orinoco Explorer Y445 R20', 'Bicicleta plegable Orinoco línea Explorer, rodada 20, color verde, con cuadro de aluminio y cuadro de aluminio.', 1640000.00, 43, 'uploads/productos/seed-bicicletas-036.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'Infantil Nevado Max Q572 R24', 'Bicicleta infantil Nevado línea Max, rodada 24, color gris, con cuadro liviano y cadena protegida.', 972000.00, 14, 'uploads/productos/seed-bicicletas-037.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Cóndor Lite C971 R700c', 'Bicicleta de piñón fijo Cóndor línea Lite, rodada 700c, color gris, con manubrio bullhorn y cuadro de acero.', 1814000.00, 3, 'uploads/productos/seed-bicicletas-038.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Colibrí Lite J419 R26', 'Bicicleta de cicloturismo Colibrí línea Lite, rodada 26, color blanco, con dínamo en buje y dínamo en buje.', 5091000.00, 33, 'uploads/productos/seed-bicicletas-039.jpg', 'Activo')
ON DUPLICATE KEY UPDATE nombre_producto = nombre_producto;
INSERT INTO producto (id_categoria, nombre_producto, descripcion_producto, precio_producto, cantidad_stock, imagen_producto, estado_producto) VALUES
 (@cat_Bicicletas, 'MTB Colibrí Race Z305 R29', 'Bicicleta de montaña Colibrí línea Race, rodada 29, color azul, con frenos de disco hidráulicos y doble suspensión.', 3569000.00, 42, 'uploads/productos/seed-bicicletas-040.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'Ruta Andina Pro L260 R700c', 'Bicicleta de ruta Andina línea Pro, rodada 700c, color gris, con cuadro de carbono y frenos de disco.', 9425000.00, 40, 'uploads/productos/seed-bicicletas-041.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Ráfaga Race G585 R28', 'Bicicleta urbana Ráfaga línea Race, rodada 28, color blanco, con parrilla trasera y cambios internos.', 2058000.00, 36, 'uploads/productos/seed-bicicletas-042.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Orinoco Race J917 R20', 'Bicicleta BMX Orinoco línea Race, rodada 20, color azul, con cuadro de cromoly y freno U-brake.', 1787000.00, 29, 'uploads/productos/seed-bicicletas-043.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Volcán Expert X151 R27.5', 'Bicicleta eléctrica Volcán línea Expert, rodada 27.5, color verde, con pantalla LCD y motor central de 250 W.', 10482000.00, 7, 'uploads/productos/seed-bicicletas-044.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Halcón Comp V123 R700c', 'Bicicleta gravel Halcón línea Comp, rodada 700c, color verde, con frenos de disco y anclajes para bikepacking.', 4212000.00, 4, 'uploads/productos/seed-bicicletas-045.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Orinoco Race Z491 R20', 'Bicicleta plegable Orinoco línea Race, rodada 20, color gris, con plegado en 10 segundos y bolsa de transporte.', 965000.00, 37, 'uploads/productos/seed-bicicletas-046.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Quimbaya Explorer Y402 R20', 'Bicicleta infantil Quimbaya línea Explorer, rodada 20, color naranja, con cuadro liviano y cuadro liviano.', 626000.00, 4, 'uploads/productos/seed-bicicletas-047.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Ráfaga Classic G203 R700c', 'Bicicleta de piñón fijo Ráfaga línea Classic, rodada 700c, color negro, con cuadro de acero y piñón fijo/libre.', 2452000.00, 13, 'uploads/productos/seed-bicicletas-048.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Magdalena Elite Q357 R700c', 'Bicicleta de cicloturismo Magdalena línea Elite, rodada 700c, color negro, con cuadro de acero y cuadro de acero.', 5019000.00, 29, 'uploads/productos/seed-bicicletas-049.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Cóndor Pro J260 R27.5', 'Bicicleta de montaña Cóndor línea Pro, rodada 27.5, color blanco, con suspensión delantera y doble suspensión.', 2298000.00, 13, 'uploads/productos/seed-bicicletas-050.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Nevado Comp L864 R700c', 'Bicicleta de ruta Nevado línea Comp, rodada 700c, color amarillo, con ruedas aerodinámicas y ruedas aerodinámicas.', 8855000.00, 41, 'uploads/productos/seed-bicicletas-051.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Colibrí Comp H778 R26', 'Bicicleta urbana Colibrí línea Comp, rodada 26, color rojo, con cambios internos y guardabarros.', 1649000.00, 0, 'uploads/productos/seed-bicicletas-052.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Andina Elite Z781 R20', 'Bicicleta BMX Andina línea Elite, rodada 20, color verde, con freno U-brake y cuadro de cromoly.', 2175000.00, 22, 'uploads/productos/seed-bicicletas-053.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Colibrí Max W196 R27.5', 'Bicicleta eléctrica Colibrí línea Max, rodada 27.5, color amarillo, con pantalla LCD y pantalla LCD.', 4641000.00, 40, 'uploads/productos/seed-bicicletas-054.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Quimbaya Comp J910 R700c', 'Bicicleta gravel Quimbaya línea Comp, rodada 700c, color amarillo, con anclajes para bikepacking y manubrio drop.', 4038000.00, 51, 'uploads/productos/seed-bicicletas-055.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Quimbaya Race I966 R16', 'Bicicleta plegable Quimbaya línea Race, rodada 16, color verde, con 7 velocidades y cuadro de aluminio.', 910000.00, 25, 'uploads/productos/seed-bicicletas-056.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Pacífico Lite V286 R24', 'Bicicleta infantil Pacífico línea Lite, rodada 24, color rojo, con ruedas de entrenamiento y ruedas de entrenamiento.', 1176000.00, 0, 'uploads/productos/seed-bicicletas-057.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Pacífico Max R713 R700c', 'Bicicleta de piñón fijo Pacífico línea Max, rodada 700c, color amarillo, con cuadro de acero y piñón fijo/libre.', 1768000.00, 58, 'uploads/productos/seed-bicicletas-058.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Andina Elite A112 R700c', 'Bicicleta de cicloturismo Andina línea Elite, rodada 700c, color gris, con 27 velocidades y 27 velocidades.', 3897000.00, 25, 'uploads/productos/seed-bicicletas-059.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Colibrí Pro K721 R29', 'Bicicleta de montaña Colibrí línea Pro, rodada 29, color naranja, con transmisión 1x12 y transmisión 1x12.', 7331000.00, 10, 'uploads/productos/seed-bicicletas-060.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Orinoco Pro M138 R700c', 'Bicicleta de ruta Orinoco línea Pro, rodada 700c, color blanco, con frenos de disco y ruedas aerodinámicas.', 14071000.00, 7, 'uploads/productos/seed-bicicletas-061.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Halcón Sport X882 R700c', 'Bicicleta urbana Halcón línea Sport, rodada 700c, color verde, con sillín confort y guardabarros.', 1939000.00, 7, 'uploads/productos/seed-bicicletas-062.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Magdalena Neo M259 R20', 'Bicicleta BMX Magdalena línea Neo, rodada 20, color naranja, con freno U-brake y rotor 360°.', 1845000.00, 17, 'uploads/productos/seed-bicicletas-063.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Colibrí Max L400 R27.5', 'Bicicleta eléctrica Colibrí línea Max, rodada 27.5, color amarillo, con batería de 500 Wh y motor central de 250 W.', 9141000.00, 14, 'uploads/productos/seed-bicicletas-064.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Sierra Nevada Comp X586 R650b', 'Bicicleta gravel Sierra Nevada línea Comp, rodada 650b, color rojo, con frenos de disco y llantas tubeless.', 3198000.00, 46, 'uploads/productos/seed-bicicletas-065.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Volcán Max M831 R20', 'Bicicleta plegable Volcán línea Max, rodada 20, color naranja, con plegado en 10 segundos y 7 velocidades.', 2232000.00, 33, 'uploads/productos/seed-bicicletas-066.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'Infantil Nevado Comp J894 R24', 'Bicicleta infantil Nevado línea Comp, rodada 24, color amarillo, con cuadro liviano y cuadro liviano.', 464000.00, 53, 'uploads/productos/seed-bicicletas-067.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Ráfaga Elite Y723 R700c', 'Bicicleta de piñón fijo Ráfaga línea Elite, rodada 700c, color gris, con piñón fijo/libre y cuadro de acero.', 1451000.00, 43, 'uploads/productos/seed-bicicletas-068.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Ráfaga Max Q471 R26', 'Bicicleta de cicloturismo Ráfaga línea Max, rodada 26, color negro, con cuadro de acero y dínamo en buje.', 6769000.00, 48, 'uploads/productos/seed-bicicletas-069.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Quimbaya Expert A223 R27.5', 'Bicicleta de montaña Quimbaya línea Expert, rodada 27.5, color azul, con frenos de disco hidráulicos y frenos de disco hidráulicos.', 4104000.00, 37, 'uploads/productos/seed-bicicletas-070.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Colibrí Explorer C729 R700c', 'Bicicleta de ruta Colibrí línea Explorer, rodada 700c, color gris, con ruedas aerodinámicas y cuadro de carbono.', 9010000.00, 59, 'uploads/productos/seed-bicicletas-071.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Ráfaga Comp E337 R28', 'Bicicleta urbana Ráfaga línea Comp, rodada 28, color azul, con parrilla trasera y guardabarros.', 2347000.00, 0, 'uploads/productos/seed-bicicletas-072.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Colibrí Race S886 R20', 'Bicicleta BMX Colibrí línea Race, rodada 20, color rojo, con pegs incluidos y rotor 360°.', 770000.00, 9, 'uploads/productos/seed-bicicletas-073.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Quimbaya Elite V481 R27.5', 'Bicicleta eléctrica Quimbaya línea Elite, rodada 27.5, color blanco, con motor central de 250 W y autonomía de 80 km.', 4826000.00, 27, 'uploads/productos/seed-bicicletas-074.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Volcán Classic J854 R700c', 'Bicicleta gravel Volcán línea Classic, rodada 700c, color amarillo, con manubrio drop y anclajes para bikepacking.', 8823000.00, 4, 'uploads/productos/seed-bicicletas-075.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Nevado Expert L976 R20', 'Bicicleta plegable Nevado línea Expert, rodada 20, color verde, con cuadro de aluminio y cuadro de aluminio.', 3025000.00, 43, 'uploads/productos/seed-bicicletas-076.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Cóndor Max P383 R12', 'Bicicleta infantil Cóndor línea Max, rodada 12, color blanco, con cuadro liviano y ruedas de entrenamiento.', 1018000.00, 46, 'uploads/productos/seed-bicicletas-077.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Andina Sport K311 R700c', 'Bicicleta de piñón fijo Andina línea Sport, rodada 700c, color verde, con cuadro de acero y manubrio bullhorn.', 1243000.00, 57, 'uploads/productos/seed-bicicletas-078.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Magdalena Trail Z891 R26', 'Bicicleta de cicloturismo Magdalena línea Trail, rodada 26, color azul, con 27 velocidades y dínamo en buje.', 2449000.00, 59, 'uploads/productos/seed-bicicletas-079.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Puma Pro F125 R27.5', 'Bicicleta de montaña Puma línea Pro, rodada 27.5, color rojo, con frenos de disco hidráulicos y frenos de disco hidráulicos.', 8745000.00, 41, 'uploads/productos/seed-bicicletas-080.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Tayrona Elite D577 R700c', 'Bicicleta de ruta Tayrona línea Elite, rodada 700c, color rojo, con grupo de 22 velocidades y cuadro de carbono.', 9486000.00, 40, 'uploads/productos/seed-bicicletas-081.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Tayrona Race C266 R28', 'Bicicleta urbana Tayrona línea Race, rodada 28, color gris, con guardabarros y parrilla trasera.', 1608000.00, 26, 'uploads/productos/seed-bicicletas-082.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Nevado Neo W260 R20', 'Bicicleta BMX Nevado línea Neo, rodada 20, color gris, con freno U-brake y rotor 360°.', 1323000.00, 17, 'uploads/productos/seed-bicicletas-083.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Colibrí Lite F483 R26', 'Bicicleta eléctrica Colibrí línea Lite, rodada 26, color negro, con autonomía de 80 km y pantalla LCD.', 3581000.00, 0, 'uploads/productos/seed-bicicletas-084.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Halcón Sport O803 R700c', 'Bicicleta gravel Halcón línea Sport, rodada 700c, color gris, con manubrio drop y manubrio drop.', 10658000.00, 37, 'uploads/productos/seed-bicicletas-085.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Ráfaga Expert Y286 R20', 'Bicicleta plegable Ráfaga línea Expert, rodada 20, color blanco, con 7 velocidades y plegado en 10 segundos.', 2920000.00, 16, 'uploads/productos/seed-bicicletas-086.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Volcán Explorer Q346 R16', 'Bicicleta infantil Volcán línea Explorer, rodada 16, color blanco, con cuadro liviano y frenos V-brake.', 658000.00, 17, 'uploads/productos/seed-bicicletas-087.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Pacífico Pro L479 R700c', 'Bicicleta de piñón fijo Pacífico línea Pro, rodada 700c, color rojo, con piñón fijo/libre y cuadro de acero.', 935000.00, 20, 'uploads/productos/seed-bicicletas-001.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Quimbaya Classic G487 R26', 'Bicicleta de cicloturismo Quimbaya línea Classic, rodada 26, color azul, con 27 velocidades y portaequipajes delantero y trasero.', 6021000.00, 58, 'uploads/productos/seed-bicicletas-002.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Sierra Nevada Max W675 R29', 'Bicicleta de montaña Sierra Nevada línea Max, rodada 29, color naranja, con frenos de disco hidráulicos y transmisión 1x12.', 6817000.00, 36, 'uploads/productos/seed-bicicletas-003.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Tayrona Race C312 R700c', 'Bicicleta de ruta Tayrona línea Race, rodada 700c, color blanco, con cuadro de carbono y frenos de disco.', 5703000.00, 17, 'uploads/productos/seed-bicicletas-004.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Quimbaya Expert X471 R26', 'Bicicleta urbana Quimbaya línea Expert, rodada 26, color azul, con sillín confort y guardabarros.', 1710000.00, 55, 'uploads/productos/seed-bicicletas-005.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Volcán Max M495 R20', 'Bicicleta BMX Volcán línea Max, rodada 20, color naranja, con rotor 360° y freno U-brake.', 676000.00, 3, 'uploads/productos/seed-bicicletas-006.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Halcón Lite M950 R28', 'Bicicleta eléctrica Halcón línea Lite, rodada 28, color naranja, con motor central de 250 W y pantalla LCD.', 9957000.00, 38, 'uploads/productos/seed-bicicletas-007.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Nevado Neo N966 R650b', 'Bicicleta gravel Nevado línea Neo, rodada 650b, color azul, con anclajes para bikepacking y llantas tubeless.', 4316000.00, 46, 'uploads/productos/seed-bicicletas-008.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Sierra Nevada Pro B575 R20', 'Bicicleta plegable Sierra Nevada línea Pro, rodada 20, color amarillo, con bolsa de transporte y plegado en 10 segundos.', 2660000.00, 37, 'uploads/productos/seed-bicicletas-009.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Tayrona Elite F891 R20', 'Bicicleta infantil Tayrona línea Elite, rodada 20, color rojo, con cadena protegida y cuadro liviano.', 870000.00, 50, 'uploads/productos/seed-bicicletas-010.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Cóndor Trail O600 R700c', 'Bicicleta de piñón fijo Cóndor línea Trail, rodada 700c, color blanco, con piñón fijo/libre y manubrio bullhorn.', 2357000.00, 5, 'uploads/productos/seed-bicicletas-011.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Cóndor Classic B953 R700c', 'Bicicleta de cicloturismo Cóndor línea Classic, rodada 700c, color amarillo, con portaequipajes delantero y trasero y portaequipajes delantero y trasero.', 3303000.00, 39, 'uploads/productos/seed-bicicletas-012.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Cóndor Neo Q176 R27.5', 'Bicicleta de montaña Cóndor línea Neo, rodada 27.5, color rojo, con transmisión 1x12 y doble suspensión.', 4144000.00, 8, 'uploads/productos/seed-bicicletas-013.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Magdalena Pro A743 R700c', 'Bicicleta de ruta Magdalena línea Pro, rodada 700c, color verde, con frenos de disco y ruedas aerodinámicas.', 11726000.00, 21, 'uploads/productos/seed-bicicletas-014.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Andina Max G973 R28', 'Bicicleta urbana Andina línea Max, rodada 28, color negro, con sillín confort y parrilla trasera.', 2111000.00, 19, 'uploads/productos/seed-bicicletas-015.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Puma Race N255 R20', 'Bicicleta BMX Puma línea Race, rodada 20, color rojo, con rotor 360° y rotor 360°.', 1064000.00, 0, 'uploads/productos/seed-bicicletas-016.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Cumbre Explorer D370 R27.5', 'Bicicleta eléctrica Cumbre línea Explorer, rodada 27.5, color naranja, con autonomía de 80 km y motor central de 250 W.', 4205000.00, 3, 'uploads/productos/seed-bicicletas-017.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Colibrí Trail P170 R700c', 'Bicicleta gravel Colibrí línea Trail, rodada 700c, color gris, con frenos de disco y anclajes para bikepacking.', 6189000.00, 14, 'uploads/productos/seed-bicicletas-018.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Cumbre Lite U223 R20', 'Bicicleta plegable Cumbre línea Lite, rodada 20, color negro, con bolsa de transporte y 7 velocidades.', 3196000.00, 10, 'uploads/productos/seed-bicicletas-019.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Magdalena Sport Y253 R12', 'Bicicleta infantil Magdalena línea Sport, rodada 12, color gris, con frenos V-brake y cadena protegida.', 872000.00, 0, 'uploads/productos/seed-bicicletas-020.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Quimbaya Max C340 R700c', 'Bicicleta de piñón fijo Quimbaya línea Max, rodada 700c, color amarillo, con cuadro de acero y manubrio bullhorn.', 1548000.00, 54, 'uploads/productos/seed-bicicletas-021.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Pacífico Sport A232 R26', 'Bicicleta de cicloturismo Pacífico línea Sport, rodada 26, color naranja, con portaequipajes delantero y trasero y portaequipajes delantero y trasero.', 3185000.00, 7, 'uploads/productos/seed-bicicletas-022.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Quimbaya Lite G604 R29', 'Bicicleta de montaña Quimbaya línea Lite, rodada 29, color blanco, con doble suspensión y frenos de disco hidráulicos.', 1873000.00, 31, 'uploads/productos/seed-bicicletas-023.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Puma Classic J893 R700c', 'Bicicleta de ruta Puma línea Classic, rodada 700c, color gris, con frenos de disco y frenos de disco.', 10683000.00, 48, 'uploads/productos/seed-bicicletas-024.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Andina Expert I346 R26', 'Bicicleta urbana Andina línea Expert, rodada 26, color amarillo, con parrilla trasera y parrilla trasera.', 971000.00, 35, 'uploads/productos/seed-bicicletas-025.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Ráfaga Explorer M798 R20', 'Bicicleta BMX Ráfaga línea Explorer, rodada 20, color negro, con rotor 360° y pegs incluidos.', 1002000.00, 54, 'uploads/productos/seed-bicicletas-026.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Pacífico Max Q536 R26', 'Bicicleta eléctrica Pacífico línea Max, rodada 26, color gris, con batería de 500 Wh y pantalla LCD.', 12810000.00, 15, 'uploads/productos/seed-bicicletas-027.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Magdalena Neo Y570 R650b', 'Bicicleta gravel Magdalena línea Neo, rodada 650b, color naranja, con frenos de disco y manubrio drop.', 3403000.00, 33, 'uploads/productos/seed-bicicletas-028.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Quimbaya Comp Q743 R16', 'Bicicleta plegable Quimbaya línea Comp, rodada 16, color amarillo, con bolsa de transporte y 7 velocidades.', 1413000.00, 41, 'uploads/productos/seed-bicicletas-029.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Sierra Nevada Neo L218 R20', 'Bicicleta infantil Sierra Nevada línea Neo, rodada 20, color blanco, con ruedas de entrenamiento y cadena protegida.', 456000.00, 3, 'uploads/productos/seed-bicicletas-030.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Halcón Neo I950 R700c', 'Bicicleta de piñón fijo Halcón línea Neo, rodada 700c, color gris, con manubrio bullhorn y rines de perfil alto.', 2016000.00, 23, 'uploads/productos/seed-bicicletas-031.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Quimbaya Expert Q311 R26', 'Bicicleta de cicloturismo Quimbaya línea Expert, rodada 26, color azul, con 27 velocidades y 27 velocidades.', 4312000.00, 48, 'uploads/productos/seed-bicicletas-032.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Halcón Elite R733 R29', 'Bicicleta de montaña Halcón línea Elite, rodada 29, color verde, con transmisión 1x12 y suspensión delantera.', 4789000.00, 33, 'uploads/productos/seed-bicicletas-033.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Andina Expert W504 R700c', 'Bicicleta de ruta Andina línea Expert, rodada 700c, color verde, con ruedas aerodinámicas y ruedas aerodinámicas.', 8790000.00, 1, 'uploads/productos/seed-bicicletas-034.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Nevado Explorer O293 R26', 'Bicicleta urbana Nevado línea Explorer, rodada 26, color blanco, con cambios internos y cambios internos.', 1789000.00, 10, 'uploads/productos/seed-bicicletas-035.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Pacífico Classic R829 R20', 'Bicicleta BMX Pacífico línea Classic, rodada 20, color gris, con rotor 360° y freno U-brake.', 2173000.00, 40, 'uploads/productos/seed-bicicletas-036.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Cóndor Elite Z641 R27.5', 'Bicicleta eléctrica Cóndor línea Elite, rodada 27.5, color blanco, con autonomía de 80 km y pantalla LCD.', 10364000.00, 58, 'uploads/productos/seed-bicicletas-037.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Puma Race A329 R700c', 'Bicicleta gravel Puma línea Race, rodada 700c, color negro, con frenos de disco y anclajes para bikepacking.', 9167000.00, 25, 'uploads/productos/seed-bicicletas-038.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Sierra Nevada Classic I243 R20', 'Bicicleta plegable Sierra Nevada línea Classic, rodada 20, color azul, con cuadro de aluminio y cuadro de aluminio.', 3325000.00, 21, 'uploads/productos/seed-bicicletas-039.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Orinoco Sport P262 R24', 'Bicicleta infantil Orinoco línea Sport, rodada 24, color rojo, con cadena protegida y cadena protegida.', 661000.00, 36, 'uploads/productos/seed-bicicletas-040.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Magdalena Pro L724 R700c', 'Bicicleta de piñón fijo Magdalena línea Pro, rodada 700c, color blanco, con rines de perfil alto y piñón fijo/libre.', 2062000.00, 32, 'uploads/productos/seed-bicicletas-041.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Volcán Comp Q148 R700c', 'Bicicleta de cicloturismo Volcán línea Comp, rodada 700c, color azul, con portaequipajes delantero y trasero y cuadro de acero.', 4550000.00, 34, 'uploads/productos/seed-bicicletas-042.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Quimbaya Explorer O922 R29', 'Bicicleta de montaña Quimbaya línea Explorer, rodada 29, color negro, con transmisión 1x12 y suspensión delantera.', 7032000.00, 2, 'uploads/productos/seed-bicicletas-043.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Tayrona Sport S184 R700c', 'Bicicleta de ruta Tayrona línea Sport, rodada 700c, color naranja, con ruedas aerodinámicas y grupo de 22 velocidades.', 4046000.00, 30, 'uploads/productos/seed-bicicletas-044.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Andina Classic T900 R700c', 'Bicicleta urbana Andina línea Classic, rodada 700c, color azul, con parrilla trasera y sillín confort.', 794000.00, 59, 'uploads/productos/seed-bicicletas-045.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Quimbaya Trail M110 R20', 'Bicicleta BMX Quimbaya línea Trail, rodada 20, color azul, con cuadro de cromoly y freno U-brake.', 1845000.00, 21, 'uploads/productos/seed-bicicletas-046.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Nevado Trail S619 R27.5', 'Bicicleta eléctrica Nevado línea Trail, rodada 27.5, color gris, con batería de 500 Wh y motor central de 250 W.', 10707000.00, 42, 'uploads/productos/seed-bicicletas-047.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'Gravel Volcán Trail R829 R650b', 'Bicicleta gravel Volcán línea Trail, rodada 650b, color blanco, con manubrio drop y frenos de disco.', 3634000.00, 3, 'uploads/productos/seed-bicicletas-048.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'Plegable Quimbaya Elite T460 R16', 'Bicicleta plegable Quimbaya línea Elite, rodada 16, color naranja, con 7 velocidades y 7 velocidades.', 1610000.00, 50, 'uploads/productos/seed-bicicletas-049.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Cóndor Expert T687 R12', 'Bicicleta infantil Cóndor línea Expert, rodada 12, color amarillo, con frenos V-brake y cuadro liviano.', 1035000.00, 0, 'uploads/productos/seed-bicicletas-050.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Sierra Nevada Comp I294 R700c', 'Bicicleta de piñón fijo Sierra Nevada línea Comp, rodada 700c, color rojo, con manubrio bullhorn y piñón fijo/libre.', 1863000.00, 46, 'uploads/productos/seed-bicicletas-051.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Orinoco Race D672 R700c', 'Bicicleta de cicloturismo Orinoco línea Race, rodada 700c, color azul, con dínamo en buje y portaequipajes delantero y trasero.', 2882000.00, 15, 'uploads/productos/seed-bicicletas-052.jpg', 'Activo')
ON DUPLICATE KEY UPDATE nombre_producto = nombre_producto;
INSERT INTO producto (id_categoria, nombre_producto, descripcion_producto, precio_producto, cantidad_stock, imagen_producto, estado_producto) VALUES
 (@cat_Bicicletas, 'MTB Puma Classic F133 R27.5', 'Bicicleta de montaña Puma línea Classic, rodada 27.5, color blanco, con doble suspensión y transmisión 1x12.', 4203000.00, 49, 'uploads/productos/seed-bicicletas-053.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Sierra Nevada Race Z667 R700c', 'Bicicleta de ruta Sierra Nevada línea Race, rodada 700c, color gris, con ruedas aerodinámicas y grupo de 22 velocidades.', 10771000.00, 57, 'uploads/productos/seed-bicicletas-054.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Andina Race G858 R28', 'Bicicleta urbana Andina línea Race, rodada 28, color blanco, con sillín confort y cambios internos.', 1421000.00, 52, 'uploads/productos/seed-bicicletas-055.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Halcón Comp F984 R20', 'Bicicleta BMX Halcón línea Comp, rodada 20, color rojo, con rotor 360° y rotor 360°.', 1360000.00, 9, 'uploads/productos/seed-bicicletas-056.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Cóndor Elite E270 R26', 'Bicicleta eléctrica Cóndor línea Elite, rodada 26, color rojo, con pantalla LCD y pantalla LCD.', 10992000.00, 6, 'uploads/productos/seed-bicicletas-057.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Tayrona Sport J552 R700c', 'Bicicleta gravel Tayrona línea Sport, rodada 700c, color amarillo, con frenos de disco y frenos de disco.', 3825000.00, 46, 'uploads/productos/seed-bicicletas-058.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Orinoco Explorer G260 R16', 'Bicicleta plegable Orinoco línea Explorer, rodada 16, color blanco, con bolsa de transporte y plegado en 10 segundos.', 1815000.00, 50, 'uploads/productos/seed-bicicletas-059.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Quimbaya Trail Q635 R12', 'Bicicleta infantil Quimbaya línea Trail, rodada 12, color negro, con frenos V-brake y cadena protegida.', 759000.00, 56, 'uploads/productos/seed-bicicletas-060.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Ráfaga Neo P440 R700c', 'Bicicleta de piñón fijo Ráfaga línea Neo, rodada 700c, color blanco, con manubrio bullhorn y rines de perfil alto.', 1155000.00, 50, 'uploads/productos/seed-bicicletas-061.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Orinoco Neo B624 R26', 'Bicicleta de cicloturismo Orinoco línea Neo, rodada 26, color azul, con 27 velocidades y portaequipajes delantero y trasero.', 3837000.00, 36, 'uploads/productos/seed-bicicletas-062.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Nevado Comp W151 R27.5', 'Bicicleta de montaña Nevado línea Comp, rodada 27.5, color gris, con doble suspensión y doble suspensión.', 2514000.00, 0, 'uploads/productos/seed-bicicletas-063.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Orinoco Pro D544 R700c', 'Bicicleta de ruta Orinoco línea Pro, rodada 700c, color rojo, con grupo de 22 velocidades y cuadro de carbono.', 11540000.00, 30, 'uploads/productos/seed-bicicletas-064.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Volcán Expert U699 R26', 'Bicicleta urbana Volcán línea Expert, rodada 26, color azul, con cambios internos y parrilla trasera.', 1222000.00, 43, 'uploads/productos/seed-bicicletas-065.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Puma Sport O728 R20', 'Bicicleta BMX Puma línea Sport, rodada 20, color naranja, con rotor 360° y rotor 360°.', 1613000.00, 10, 'uploads/productos/seed-bicicletas-066.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Volcán Max Z500 R28', 'Bicicleta eléctrica Volcán línea Max, rodada 28, color blanco, con pantalla LCD y pantalla LCD.', 4178000.00, 41, 'uploads/productos/seed-bicicletas-067.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Quimbaya Explorer N583 R650b', 'Bicicleta gravel Quimbaya línea Explorer, rodada 650b, color verde, con anclajes para bikepacking y anclajes para bikepacking.', 10720000.00, 4, 'uploads/productos/seed-bicicletas-068.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Ráfaga Trail D979 R20', 'Bicicleta plegable Ráfaga línea Trail, rodada 20, color gris, con bolsa de transporte y plegado en 10 segundos.', 1328000.00, 5, 'uploads/productos/seed-bicicletas-069.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Pacífico Expert U437 R12', 'Bicicleta infantil Pacífico línea Expert, rodada 12, color blanco, con cuadro liviano y cuadro liviano.', 703000.00, 0, 'uploads/productos/seed-bicicletas-070.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Cumbre Explorer E943 R700c', 'Bicicleta de piñón fijo Cumbre línea Explorer, rodada 700c, color rojo, con rines de perfil alto y cuadro de acero.', 1916000.00, 0, 'uploads/productos/seed-bicicletas-071.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'Touring Andina Comp X388 R26', 'Bicicleta de cicloturismo Andina línea Comp, rodada 26, color verde, con portaequipajes delantero y trasero y portaequipajes delantero y trasero.', 3482000.00, 30, 'uploads/productos/seed-bicicletas-072.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Volcán Trail F637 R27.5', 'Bicicleta de montaña Volcán línea Trail, rodada 27.5, color amarillo, con doble suspensión y transmisión 1x12.', 8151000.00, 42, 'uploads/productos/seed-bicicletas-073.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Nevado Neo C510 R700c', 'Bicicleta de ruta Nevado línea Neo, rodada 700c, color naranja, con grupo de 22 velocidades y cuadro de carbono.', 11198000.00, 19, 'uploads/productos/seed-bicicletas-074.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Orinoco Elite L522 R700c', 'Bicicleta urbana Orinoco línea Elite, rodada 700c, color azul, con guardabarros y guardabarros.', 1039000.00, 34, 'uploads/productos/seed-bicicletas-075.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Nevado Comp K458 R20', 'Bicicleta BMX Nevado línea Comp, rodada 20, color naranja, con freno U-brake y pegs incluidos.', 642000.00, 40, 'uploads/productos/seed-bicicletas-076.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Pacífico Pro K411 R28', 'Bicicleta eléctrica Pacífico línea Pro, rodada 28, color blanco, con autonomía de 80 km y batería de 500 Wh.', 9924000.00, 40, 'uploads/productos/seed-bicicletas-077.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Quimbaya Elite Y443 R700c', 'Bicicleta gravel Quimbaya línea Elite, rodada 700c, color blanco, con manubrio drop y frenos de disco.', 4223000.00, 36, 'uploads/productos/seed-bicicletas-078.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Orinoco Classic C402 R20', 'Bicicleta plegable Orinoco línea Classic, rodada 20, color blanco, con cuadro de aluminio y cuadro de aluminio.', 3490000.00, 22, 'uploads/productos/seed-bicicletas-079.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Andina Race Q698 R24', 'Bicicleta infantil Andina línea Race, rodada 24, color gris, con cuadro liviano y cuadro liviano.', 1174000.00, 41, 'uploads/productos/seed-bicicletas-080.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Puma Max W617 R700c', 'Bicicleta de piñón fijo Puma línea Max, rodada 700c, color naranja, con rines de perfil alto y piñón fijo/libre.', 1592000.00, 48, 'uploads/productos/seed-bicicletas-081.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Cóndor Max N827 R700c', 'Bicicleta de cicloturismo Cóndor línea Max, rodada 700c, color negro, con portaequipajes delantero y trasero y 27 velocidades.', 5140000.00, 25, 'uploads/productos/seed-bicicletas-082.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Volcán Race D806 R29', 'Bicicleta de montaña Volcán línea Race, rodada 29, color verde, con doble suspensión y suspensión delantera.', 2993000.00, 38, 'uploads/productos/seed-bicicletas-083.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Quimbaya Race N102 R700c', 'Bicicleta de ruta Quimbaya línea Race, rodada 700c, color verde, con frenos de disco y grupo de 22 velocidades.', 7942000.00, 12, 'uploads/productos/seed-bicicletas-084.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Orinoco Comp U894 R26', 'Bicicleta urbana Orinoco línea Comp, rodada 26, color gris, con sillín confort y parrilla trasera.', 2204000.00, 48, 'uploads/productos/seed-bicicletas-085.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Puma Sport T521 R20', 'Bicicleta BMX Puma línea Sport, rodada 20, color amarillo, con pegs incluidos y cuadro de cromoly.', 2163000.00, 15, 'uploads/productos/seed-bicicletas-086.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Ráfaga Lite L696 R27.5', 'Bicicleta eléctrica Ráfaga línea Lite, rodada 27.5, color blanco, con autonomía de 80 km y batería de 500 Wh.', 12250000.00, 0, 'uploads/productos/seed-bicicletas-087.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Puma Comp M731 R700c', 'Bicicleta gravel Puma línea Comp, rodada 700c, color rojo, con frenos de disco y manubrio drop.', 6668000.00, 22, 'uploads/productos/seed-bicicletas-001.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Sierra Nevada Sport T502 R16', 'Bicicleta plegable Sierra Nevada línea Sport, rodada 16, color negro, con 7 velocidades y cuadro de aluminio.', 3427000.00, 33, 'uploads/productos/seed-bicicletas-002.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Nevado Race C200 R24', 'Bicicleta infantil Nevado línea Race, rodada 24, color blanco, con ruedas de entrenamiento y ruedas de entrenamiento.', 762000.00, 0, 'uploads/productos/seed-bicicletas-003.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Cóndor Expert A197 R700c', 'Bicicleta de piñón fijo Cóndor línea Expert, rodada 700c, color naranja, con manubrio bullhorn y rines de perfil alto.', 1273000.00, 33, 'uploads/productos/seed-bicicletas-004.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Cumbre Trail P916 R26', 'Bicicleta de cicloturismo Cumbre línea Trail, rodada 26, color verde, con dínamo en buje y portaequipajes delantero y trasero.', 5623000.00, 48, 'uploads/productos/seed-bicicletas-005.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Orinoco Elite E344 R29', 'Bicicleta de montaña Orinoco línea Elite, rodada 29, color gris, con frenos de disco hidráulicos y suspensión delantera.', 2722000.00, 48, 'uploads/productos/seed-bicicletas-006.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Volcán Pro T456 R700c', 'Bicicleta de ruta Volcán línea Pro, rodada 700c, color rojo, con frenos de disco y frenos de disco.', 12649000.00, 55, 'uploads/productos/seed-bicicletas-007.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Pacífico Lite Y316 R700c', 'Bicicleta urbana Pacífico línea Lite, rodada 700c, color azul, con cambios internos y guardabarros.', 1970000.00, 48, 'uploads/productos/seed-bicicletas-008.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Puma Lite S532 R20', 'Bicicleta BMX Puma línea Lite, rodada 20, color negro, con freno U-brake y pegs incluidos.', 1938000.00, 11, 'uploads/productos/seed-bicicletas-009.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Puma Neo R428 R26', 'Bicicleta eléctrica Puma línea Neo, rodada 26, color blanco, con autonomía de 80 km y motor central de 250 W.', 8269000.00, 8, 'uploads/productos/seed-bicicletas-010.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Quimbaya Trail Z104 R650b', 'Bicicleta gravel Quimbaya línea Trail, rodada 650b, color naranja, con llantas tubeless y anclajes para bikepacking.', 6836000.00, 20, 'uploads/productos/seed-bicicletas-011.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Tayrona Trail M924 R16', 'Bicicleta plegable Tayrona línea Trail, rodada 16, color amarillo, con bolsa de transporte y plegado en 10 segundos.', 3092000.00, 28, 'uploads/productos/seed-bicicletas-012.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Puma Neo P864 R12', 'Bicicleta infantil Puma línea Neo, rodada 12, color blanco, con ruedas de entrenamiento y cadena protegida.', 804000.00, 47, 'uploads/productos/seed-bicicletas-013.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Halcón Pro F287 R700c', 'Bicicleta de piñón fijo Halcón línea Pro, rodada 700c, color verde, con cuadro de acero y cuadro de acero.', 2403000.00, 18, 'uploads/productos/seed-bicicletas-014.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Magdalena Trail M635 R26', 'Bicicleta de cicloturismo Magdalena línea Trail, rodada 26, color verde, con dínamo en buje y portaequipajes delantero y trasero.', 4212000.00, 7, 'uploads/productos/seed-bicicletas-015.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Cóndor Neo T367 R29', 'Bicicleta de montaña Cóndor línea Neo, rodada 29, color naranja, con doble suspensión y frenos de disco hidráulicos.', 8607000.00, 0, 'uploads/productos/seed-bicicletas-016.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Ráfaga Lite Y875 R700c', 'Bicicleta de ruta Ráfaga línea Lite, rodada 700c, color amarillo, con ruedas aerodinámicas y ruedas aerodinámicas.', 7708000.00, 54, 'uploads/productos/seed-bicicletas-017.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Halcón Elite L825 R700c', 'Bicicleta urbana Halcón línea Elite, rodada 700c, color azul, con parrilla trasera y parrilla trasera.', 1712000.00, 5, 'uploads/productos/seed-bicicletas-018.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Tayrona Comp I173 R20', 'Bicicleta BMX Tayrona línea Comp, rodada 20, color naranja, con pegs incluidos y rotor 360°.', 1653000.00, 53, 'uploads/productos/seed-bicicletas-019.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Halcón Classic T793 R27.5', 'Bicicleta eléctrica Halcón línea Classic, rodada 27.5, color verde, con pantalla LCD y motor central de 250 W.', 4693000.00, 16, 'uploads/productos/seed-bicicletas-020.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Ráfaga Explorer Y710 R700c', 'Bicicleta gravel Ráfaga línea Explorer, rodada 700c, color rojo, con llantas tubeless y manubrio drop.', 6525000.00, 59, 'uploads/productos/seed-bicicletas-021.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Pacífico Comp I963 R16', 'Bicicleta plegable Pacífico línea Comp, rodada 16, color azul, con cuadro de aluminio y plegado en 10 segundos.', 1687000.00, 60, 'uploads/productos/seed-bicicletas-022.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Puma Expert D982 R24', 'Bicicleta infantil Puma línea Expert, rodada 24, color gris, con cadena protegida y cadena protegida.', 390000.00, 3, 'uploads/productos/seed-bicicletas-023.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Tayrona Sport N447 R700c', 'Bicicleta de piñón fijo Tayrona línea Sport, rodada 700c, color rojo, con cuadro de acero y cuadro de acero.', 2414000.00, 41, 'uploads/productos/seed-bicicletas-024.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Halcón Elite L665 R700c', 'Bicicleta de cicloturismo Halcón línea Elite, rodada 700c, color naranja, con 27 velocidades y cuadro de acero.', 4832000.00, 39, 'uploads/productos/seed-bicicletas-025.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Colibrí Neo M478 R29', 'Bicicleta de montaña Colibrí línea Neo, rodada 29, color negro, con transmisión 1x12 y suspensión delantera.', 3921000.00, 3, 'uploads/productos/seed-bicicletas-026.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Orinoco Pro R884 R700c', 'Bicicleta de ruta Orinoco línea Pro, rodada 700c, color gris, con cuadro de carbono y cuadro de carbono.', 5183000.00, 47, 'uploads/productos/seed-bicicletas-027.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Orinoco Race Y334 R28', 'Bicicleta urbana Orinoco línea Race, rodada 28, color rojo, con cambios internos y cambios internos.', 2070000.00, 44, 'uploads/productos/seed-bicicletas-028.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Colibrí Explorer H735 R20', 'Bicicleta BMX Colibrí línea Explorer, rodada 20, color rojo, con freno U-brake y pegs incluidos.', 1843000.00, 35, 'uploads/productos/seed-bicicletas-029.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Colibrí Pro L288 R26', 'Bicicleta eléctrica Colibrí línea Pro, rodada 26, color gris, con motor central de 250 W y autonomía de 80 km.', 13486000.00, 26, 'uploads/productos/seed-bicicletas-030.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Cóndor Comp N819 R700c', 'Bicicleta gravel Cóndor línea Comp, rodada 700c, color amarillo, con anclajes para bikepacking y llantas tubeless.', 9674000.00, 8, 'uploads/productos/seed-bicicletas-031.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Cóndor Race H791 R16', 'Bicicleta plegable Cóndor línea Race, rodada 16, color amarillo, con plegado en 10 segundos y 7 velocidades.', 3602000.00, 59, 'uploads/productos/seed-bicicletas-032.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Andina Max W316 R16', 'Bicicleta infantil Andina línea Max, rodada 16, color azul, con frenos V-brake y cuadro liviano.', 635000.00, 2, 'uploads/productos/seed-bicicletas-033.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Andina Expert S586 R700c', 'Bicicleta de piñón fijo Andina línea Expert, rodada 700c, color verde, con piñón fijo/libre y manubrio bullhorn.', 1622000.00, 57, 'uploads/productos/seed-bicicletas-034.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Halcón Lite P196 R26', 'Bicicleta de cicloturismo Halcón línea Lite, rodada 26, color naranja, con portaequipajes delantero y trasero y cuadro de acero.', 2465000.00, 45, 'uploads/productos/seed-bicicletas-035.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Nevado Comp C951 R27.5', 'Bicicleta de montaña Nevado línea Comp, rodada 27.5, color negro, con suspensión delantera y transmisión 1x12.', 4533000.00, 34, 'uploads/productos/seed-bicicletas-036.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Volcán Comp Y846 R700c', 'Bicicleta de ruta Volcán línea Comp, rodada 700c, color rojo, con frenos de disco y frenos de disco.', 5308000.00, 7, 'uploads/productos/seed-bicicletas-037.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Andina Comp H780 R28', 'Bicicleta urbana Andina línea Comp, rodada 28, color rojo, con cambios internos y cambios internos.', 754000.00, 56, 'uploads/productos/seed-bicicletas-038.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Andina Comp A443 R20', 'Bicicleta BMX Andina línea Comp, rodada 20, color blanco, con pegs incluidos y cuadro de cromoly.', 844000.00, 25, 'uploads/productos/seed-bicicletas-039.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Pacífico Expert V485 R28', 'Bicicleta eléctrica Pacífico línea Expert, rodada 28, color rojo, con autonomía de 80 km y motor central de 250 W.', 5810000.00, 13, 'uploads/productos/seed-bicicletas-040.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Puma Lite F350 R650b', 'Bicicleta gravel Puma línea Lite, rodada 650b, color blanco, con llantas tubeless y anclajes para bikepacking.', 10513000.00, 40, 'uploads/productos/seed-bicicletas-041.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Nevado Expert N340 R16', 'Bicicleta plegable Nevado línea Expert, rodada 16, color naranja, con 7 velocidades y 7 velocidades.', 2128000.00, 19, 'uploads/productos/seed-bicicletas-042.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Andina Sport U445 R12', 'Bicicleta infantil Andina línea Sport, rodada 12, color gris, con cadena protegida y cadena protegida.', 566000.00, 6, 'uploads/productos/seed-bicicletas-043.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Halcón Max Q447 R700c', 'Bicicleta de piñón fijo Halcón línea Max, rodada 700c, color negro, con manubrio bullhorn y rines de perfil alto.', 1844000.00, 29, 'uploads/productos/seed-bicicletas-044.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Cumbre Comp Y584 R700c', 'Bicicleta de cicloturismo Cumbre línea Comp, rodada 700c, color negro, con cuadro de acero y cuadro de acero.', 2959000.00, 54, 'uploads/productos/seed-bicicletas-045.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Orinoco Pro S540 R29', 'Bicicleta de montaña Orinoco línea Pro, rodada 29, color naranja, con frenos de disco hidráulicos y transmisión 1x12.', 5418000.00, 21, 'uploads/productos/seed-bicicletas-046.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Cóndor Max I991 R700c', 'Bicicleta de ruta Cóndor línea Max, rodada 700c, color verde, con grupo de 22 velocidades y ruedas aerodinámicas.', 2620000.00, 24, 'uploads/productos/seed-bicicletas-047.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Magdalena Race W517 R26', 'Bicicleta urbana Magdalena línea Race, rodada 26, color blanco, con cambios internos y cambios internos.', 2152000.00, 8, 'uploads/productos/seed-bicicletas-048.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Magdalena Neo Y680 R20', 'Bicicleta BMX Magdalena línea Neo, rodada 20, color negro, con cuadro de cromoly y cuadro de cromoly.', 1273000.00, 19, 'uploads/productos/seed-bicicletas-049.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Andina Classic T803 R27.5', 'Bicicleta eléctrica Andina línea Classic, rodada 27.5, color azul, con autonomía de 80 km y pantalla LCD.', 5961000.00, 1, 'uploads/productos/seed-bicicletas-050.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Halcón Race G214 R700c', 'Bicicleta gravel Halcón línea Race, rodada 700c, color rojo, con anclajes para bikepacking y anclajes para bikepacking.', 5080000.00, 52, 'uploads/productos/seed-bicicletas-051.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Quimbaya Sport Y746 R16', 'Bicicleta plegable Quimbaya línea Sport, rodada 16, color amarillo, con cuadro de aluminio y bolsa de transporte.', 3948000.00, 57, 'uploads/productos/seed-bicicletas-052.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Volcán Sport X687 R12', 'Bicicleta infantil Volcán línea Sport, rodada 12, color blanco, con frenos V-brake y ruedas de entrenamiento.', 1053000.00, 1, 'uploads/productos/seed-bicicletas-053.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Andina Neo Y442 R700c', 'Bicicleta de piñón fijo Andina línea Neo, rodada 700c, color rojo, con piñón fijo/libre y rines de perfil alto.', 881000.00, 27, 'uploads/productos/seed-bicicletas-054.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Sierra Nevada Lite C741 R700c', 'Bicicleta de cicloturismo Sierra Nevada línea Lite, rodada 700c, color negro, con 27 velocidades y dínamo en buje.', 6135000.00, 6, 'uploads/productos/seed-bicicletas-055.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Puma Neo Y597 R27.5', 'Bicicleta de montaña Puma línea Neo, rodada 27.5, color amarillo, con suspensión delantera y suspensión delantera.', 6500000.00, 28, 'uploads/productos/seed-bicicletas-056.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Magdalena Explorer I617 R700c', 'Bicicleta de ruta Magdalena línea Explorer, rodada 700c, color gris, con cuadro de carbono y frenos de disco.', 11509000.00, 43, 'uploads/productos/seed-bicicletas-057.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Sierra Nevada Neo P408 R700c', 'Bicicleta urbana Sierra Nevada línea Neo, rodada 700c, color amarillo, con guardabarros y parrilla trasera.', 1961000.00, 1, 'uploads/productos/seed-bicicletas-058.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Ráfaga Max Y631 R20', 'Bicicleta BMX Ráfaga línea Max, rodada 20, color negro, con pegs incluidos y pegs incluidos.', 2170000.00, 33, 'uploads/productos/seed-bicicletas-059.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Tayrona Comp G692 R28', 'Bicicleta eléctrica Tayrona línea Comp, rodada 28, color blanco, con autonomía de 80 km y motor central de 250 W.', 8085000.00, 27, 'uploads/productos/seed-bicicletas-060.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Ráfaga Pro C387 R650b', 'Bicicleta gravel Ráfaga línea Pro, rodada 650b, color amarillo, con manubrio drop y anclajes para bikepacking.', 5863000.00, 5, 'uploads/productos/seed-bicicletas-061.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Cóndor Neo S529 R20', 'Bicicleta plegable Cóndor línea Neo, rodada 20, color azul, con 7 velocidades y plegado en 10 segundos.', 3811000.00, 28, 'uploads/productos/seed-bicicletas-062.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Orinoco Trail F520 R16', 'Bicicleta infantil Orinoco línea Trail, rodada 16, color amarillo, con cuadro liviano y frenos V-brake.', 677000.00, 0, 'uploads/productos/seed-bicicletas-063.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Magdalena Comp A490 R700c', 'Bicicleta de piñón fijo Magdalena línea Comp, rodada 700c, color amarillo, con manubrio bullhorn y rines de perfil alto.', 2136000.00, 57, 'uploads/productos/seed-bicicletas-064.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Ráfaga Comp J299 R700c', 'Bicicleta de cicloturismo Ráfaga línea Comp, rodada 700c, color negro, con 27 velocidades y portaequipajes delantero y trasero.', 4628000.00, 37, 'uploads/productos/seed-bicicletas-065.jpg', 'Activo')
ON DUPLICATE KEY UPDATE nombre_producto = nombre_producto;
INSERT INTO producto (id_categoria, nombre_producto, descripcion_producto, precio_producto, cantidad_stock, imagen_producto, estado_producto) VALUES
 (@cat_Bicicletas, 'MTB Orinoco Pro V711 R27.5', 'Bicicleta de montaña Orinoco línea Pro, rodada 27.5, color naranja, con doble suspensión y suspensión delantera.', 6356000.00, 5, 'uploads/productos/seed-bicicletas-066.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Cumbre Lite U228 R700c', 'Bicicleta de ruta Cumbre línea Lite, rodada 700c, color rojo, con frenos de disco y frenos de disco.', 9913000.00, 58, 'uploads/productos/seed-bicicletas-067.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Quimbaya Expert P728 R28', 'Bicicleta urbana Quimbaya línea Expert, rodada 28, color gris, con guardabarros y guardabarros.', 1613000.00, 22, 'uploads/productos/seed-bicicletas-068.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Colibrí Classic C511 R20', 'Bicicleta BMX Colibrí línea Classic, rodada 20, color rojo, con cuadro de cromoly y pegs incluidos.', 1497000.00, 49, 'uploads/productos/seed-bicicletas-069.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Nevado Explorer A105 R26', 'Bicicleta eléctrica Nevado línea Explorer, rodada 26, color negro, con pantalla LCD y autonomía de 80 km.', 12359000.00, 4, 'uploads/productos/seed-bicicletas-070.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Colibrí Sport V730 R700c', 'Bicicleta gravel Colibrí línea Sport, rodada 700c, color azul, con frenos de disco y llantas tubeless.', 6820000.00, 41, 'uploads/productos/seed-bicicletas-071.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Cóndor Classic R750 R20', 'Bicicleta plegable Cóndor línea Classic, rodada 20, color rojo, con cuadro de aluminio y bolsa de transporte.', 2600000.00, 55, 'uploads/productos/seed-bicicletas-072.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Nevado Comp D170 R16', 'Bicicleta infantil Nevado línea Comp, rodada 16, color negro, con cuadro liviano y ruedas de entrenamiento.', 509000.00, 0, 'uploads/productos/seed-bicicletas-073.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Ráfaga Classic V991 R700c', 'Bicicleta de piñón fijo Ráfaga línea Classic, rodada 700c, color blanco, con manubrio bullhorn y piñón fijo/libre.', 2144000.00, 4, 'uploads/productos/seed-bicicletas-074.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Magdalena Lite V445 R700c', 'Bicicleta de cicloturismo Magdalena línea Lite, rodada 700c, color negro, con portaequipajes delantero y trasero y dínamo en buje.', 3986000.00, 5, 'uploads/productos/seed-bicicletas-075.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Ráfaga Trail Y819 R29', 'Bicicleta de montaña Ráfaga línea Trail, rodada 29, color negro, con doble suspensión y suspensión delantera.', 8593000.00, 33, 'uploads/productos/seed-bicicletas-076.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Volcán Classic I117 R700c', 'Bicicleta de ruta Volcán línea Classic, rodada 700c, color verde, con ruedas aerodinámicas y ruedas aerodinámicas.', 14137000.00, 12, 'uploads/productos/seed-bicicletas-077.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Cumbre Elite V932 R26', 'Bicicleta urbana Cumbre línea Elite, rodada 26, color rojo, con guardabarros y sillín confort.', 1098000.00, 16, 'uploads/productos/seed-bicicletas-078.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Sierra Nevada Classic Y637 R20', 'Bicicleta BMX Sierra Nevada línea Classic, rodada 20, color gris, con pegs incluidos y freno U-brake.', 926000.00, 57, 'uploads/productos/seed-bicicletas-079.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Ráfaga Comp Y384 R28', 'Bicicleta eléctrica Ráfaga línea Comp, rodada 28, color negro, con batería de 500 Wh y autonomía de 80 km.', 9558000.00, 4, 'uploads/productos/seed-bicicletas-080.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Sierra Nevada Lite U378 R700c', 'Bicicleta gravel Sierra Nevada línea Lite, rodada 700c, color negro, con llantas tubeless y frenos de disco.', 9516000.00, 25, 'uploads/productos/seed-bicicletas-081.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Volcán Expert L441 R16', 'Bicicleta plegable Volcán línea Expert, rodada 16, color naranja, con bolsa de transporte y plegado en 10 segundos.', 3941000.00, 47, 'uploads/productos/seed-bicicletas-082.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Sierra Nevada Lite A757 R20', 'Bicicleta infantil Sierra Nevada línea Lite, rodada 20, color naranja, con frenos V-brake y ruedas de entrenamiento.', 609000.00, 3, 'uploads/productos/seed-bicicletas-083.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Pacífico Comp C688 R700c', 'Bicicleta de piñón fijo Pacífico línea Comp, rodada 700c, color naranja, con manubrio bullhorn y manubrio bullhorn.', 1624000.00, 32, 'uploads/productos/seed-bicicletas-084.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Puma Comp T900 R700c', 'Bicicleta de cicloturismo Puma línea Comp, rodada 700c, color rojo, con cuadro de acero y portaequipajes delantero y trasero.', 4286000.00, 1, 'uploads/productos/seed-bicicletas-085.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Cumbre Max W813 R27.5', 'Bicicleta de montaña Cumbre línea Max, rodada 27.5, color azul, con doble suspensión y frenos de disco hidráulicos.', 4651000.00, 26, 'uploads/productos/seed-bicicletas-086.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Puma Expert V699 R700c', 'Bicicleta de ruta Puma línea Expert, rodada 700c, color azul, con ruedas aerodinámicas y ruedas aerodinámicas.', 4274000.00, 32, 'uploads/productos/seed-bicicletas-087.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Volcán Lite V870 R700c', 'Bicicleta urbana Volcán línea Lite, rodada 700c, color verde, con guardabarros y parrilla trasera.', 1759000.00, 31, 'uploads/productos/seed-bicicletas-001.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Orinoco Pro X536 R20', 'Bicicleta BMX Orinoco línea Pro, rodada 20, color amarillo, con freno U-brake y cuadro de cromoly.', 2190000.00, 17, 'uploads/productos/seed-bicicletas-002.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Halcón Race D927 R26', 'Bicicleta eléctrica Halcón línea Race, rodada 26, color amarillo, con batería de 500 Wh y pantalla LCD.', 9182000.00, 52, 'uploads/productos/seed-bicicletas-003.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Colibrí Max Z400 R650b', 'Bicicleta gravel Colibrí línea Max, rodada 650b, color verde, con anclajes para bikepacking y anclajes para bikepacking.', 4677000.00, 2, 'uploads/productos/seed-bicicletas-004.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Andina Lite B993 R20', 'Bicicleta plegable Andina línea Lite, rodada 20, color rojo, con 7 velocidades y plegado en 10 segundos.', 3198000.00, 17, 'uploads/productos/seed-bicicletas-005.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Orinoco Neo W177 R24', 'Bicicleta infantil Orinoco línea Neo, rodada 24, color blanco, con ruedas de entrenamiento y cadena protegida.', 652000.00, 23, 'uploads/productos/seed-bicicletas-006.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Cóndor Trail R329 R700c', 'Bicicleta de piñón fijo Cóndor línea Trail, rodada 700c, color naranja, con rines de perfil alto y cuadro de acero.', 1135000.00, 33, 'uploads/productos/seed-bicicletas-007.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Magdalena Explorer U228 R700c', 'Bicicleta de cicloturismo Magdalena línea Explorer, rodada 700c, color negro, con 27 velocidades y portaequipajes delantero y trasero.', 3711000.00, 54, 'uploads/productos/seed-bicicletas-008.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Puma Neo N638 R29', 'Bicicleta de montaña Puma línea Neo, rodada 29, color verde, con transmisión 1x12 y transmisión 1x12.', 6165000.00, 3, 'uploads/productos/seed-bicicletas-009.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Colibrí Neo A443 R700c', 'Bicicleta de ruta Colibrí línea Neo, rodada 700c, color naranja, con frenos de disco y frenos de disco.', 5072000.00, 58, 'uploads/productos/seed-bicicletas-010.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Cóndor Pro D536 R700c', 'Bicicleta urbana Cóndor línea Pro, rodada 700c, color amarillo, con sillín confort y guardabarros.', 1025000.00, 5, 'uploads/productos/seed-bicicletas-011.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Colibrí Comp Q480 R20', 'Bicicleta BMX Colibrí línea Comp, rodada 20, color azul, con rotor 360° y pegs incluidos.', 1514000.00, 60, 'uploads/productos/seed-bicicletas-012.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Cumbre Comp W202 R28', 'Bicicleta eléctrica Cumbre línea Comp, rodada 28, color azul, con autonomía de 80 km y pantalla LCD.', 13317000.00, 19, 'uploads/productos/seed-bicicletas-013.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Andina Neo B279 R650b', 'Bicicleta gravel Andina línea Neo, rodada 650b, color blanco, con llantas tubeless y llantas tubeless.', 4843000.00, 35, 'uploads/productos/seed-bicicletas-014.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Orinoco Pro S920 R16', 'Bicicleta plegable Orinoco línea Pro, rodada 16, color verde, con plegado en 10 segundos y plegado en 10 segundos.', 2583000.00, 10, 'uploads/productos/seed-bicicletas-015.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Nevado Trail E870 R24', 'Bicicleta infantil Nevado línea Trail, rodada 24, color blanco, con cuadro liviano y cadena protegida.', 1015000.00, 55, 'uploads/productos/seed-bicicletas-016.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Nevado Elite Y386 R700c', 'Bicicleta de piñón fijo Nevado línea Elite, rodada 700c, color negro, con rines de perfil alto y manubrio bullhorn.', 2257000.00, 52, 'uploads/productos/seed-bicicletas-017.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Colibrí Race W947 R26', 'Bicicleta de cicloturismo Colibrí línea Race, rodada 26, color rojo, con cuadro de acero y cuadro de acero.', 4088000.00, 56, 'uploads/productos/seed-bicicletas-018.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Halcón Race J910 R29', 'Bicicleta de montaña Halcón línea Race, rodada 29, color azul, con frenos de disco hidráulicos y suspensión delantera.', 6744000.00, 17, 'uploads/productos/seed-bicicletas-019.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Nevado Neo J931 R700c', 'Bicicleta de ruta Nevado línea Neo, rodada 700c, color azul, con frenos de disco y frenos de disco.', 9070000.00, 40, 'uploads/productos/seed-bicicletas-020.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Sierra Nevada Elite X792 R700c', 'Bicicleta urbana Sierra Nevada línea Elite, rodada 700c, color verde, con sillín confort y sillín confort.', 2049000.00, 18, 'uploads/productos/seed-bicicletas-021.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Orinoco Elite V119 R20', 'Bicicleta BMX Orinoco línea Elite, rodada 20, color rojo, con rotor 360° y pegs incluidos.', 2100000.00, 15, 'uploads/productos/seed-bicicletas-022.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Sierra Nevada Explorer A382 R28', 'Bicicleta eléctrica Sierra Nevada línea Explorer, rodada 28, color azul, con motor central de 250 W y pantalla LCD.', 8890000.00, 21, 'uploads/productos/seed-bicicletas-023.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Andina Max V402 R700c', 'Bicicleta gravel Andina línea Max, rodada 700c, color blanco, con llantas tubeless y manubrio drop.', 5823000.00, 44, 'uploads/productos/seed-bicicletas-024.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Orinoco Max K318 R20', 'Bicicleta plegable Orinoco línea Max, rodada 20, color azul, con bolsa de transporte y bolsa de transporte.', 3815000.00, 26, 'uploads/productos/seed-bicicletas-025.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Nevado Neo C376 R16', 'Bicicleta infantil Nevado línea Neo, rodada 16, color azul, con cadena protegida y frenos V-brake.', 997000.00, 19, 'uploads/productos/seed-bicicletas-026.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Halcón Elite Q952 R700c', 'Bicicleta de piñón fijo Halcón línea Elite, rodada 700c, color naranja, con rines de perfil alto y cuadro de acero.', 2219000.00, 0, 'uploads/productos/seed-bicicletas-027.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Colibrí Classic E103 R700c', 'Bicicleta de cicloturismo Colibrí línea Classic, rodada 700c, color negro, con cuadro de acero y dínamo en buje.', 2724000.00, 0, 'uploads/productos/seed-bicicletas-028.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Magdalena Max O286 R27.5', 'Bicicleta de montaña Magdalena línea Max, rodada 27.5, color blanco, con transmisión 1x12 y suspensión delantera.', 7935000.00, 28, 'uploads/productos/seed-bicicletas-029.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Colibrí Pro L823 R700c', 'Bicicleta de ruta Colibrí línea Pro, rodada 700c, color negro, con ruedas aerodinámicas y ruedas aerodinámicas.', 11974000.00, 33, 'uploads/productos/seed-bicicletas-030.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Nevado Sport W897 R28', 'Bicicleta urbana Nevado línea Sport, rodada 28, color rojo, con guardabarros y sillín confort.', 2068000.00, 13, 'uploads/productos/seed-bicicletas-031.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Puma Race V991 R20', 'Bicicleta BMX Puma línea Race, rodada 20, color amarillo, con cuadro de cromoly y freno U-brake.', 2157000.00, 42, 'uploads/productos/seed-bicicletas-032.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Quimbaya Classic J140 R27.5', 'Bicicleta eléctrica Quimbaya línea Classic, rodada 27.5, color azul, con motor central de 250 W y batería de 500 Wh.', 8984000.00, 2, 'uploads/productos/seed-bicicletas-033.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Pacífico Sport N793 R650b', 'Bicicleta gravel Pacífico línea Sport, rodada 650b, color rojo, con manubrio drop y frenos de disco.', 8299000.00, 48, 'uploads/productos/seed-bicicletas-034.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Cóndor Explorer K491 R20', 'Bicicleta plegable Cóndor línea Explorer, rodada 20, color amarillo, con cuadro de aluminio y cuadro de aluminio.', 2765000.00, 24, 'uploads/productos/seed-bicicletas-035.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Puma Expert O956 R12', 'Bicicleta infantil Puma línea Expert, rodada 12, color blanco, con cadena protegida y frenos V-brake.', 759000.00, 53, 'uploads/productos/seed-bicicletas-036.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Halcón Comp G599 R700c', 'Bicicleta de piñón fijo Halcón línea Comp, rodada 700c, color rojo, con cuadro de acero y manubrio bullhorn.', 2104000.00, 42, 'uploads/productos/seed-bicicletas-037.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Orinoco Lite F572 R26', 'Bicicleta de cicloturismo Orinoco línea Lite, rodada 26, color gris, con dínamo en buje y dínamo en buje.', 5260000.00, 23, 'uploads/productos/seed-bicicletas-038.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Andina Explorer X746 R27.5', 'Bicicleta de montaña Andina línea Explorer, rodada 27.5, color azul, con transmisión 1x12 y doble suspensión.', 8337000.00, 3, 'uploads/productos/seed-bicicletas-039.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Sierra Nevada Lite X886 R700c', 'Bicicleta de ruta Sierra Nevada línea Lite, rodada 700c, color rojo, con cuadro de carbono y cuadro de carbono.', 5921000.00, 7, 'uploads/productos/seed-bicicletas-040.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Andina Max E931 R26', 'Bicicleta urbana Andina línea Max, rodada 26, color blanco, con cambios internos y sillín confort.', 1250000.00, 28, 'uploads/productos/seed-bicicletas-041.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Quimbaya Sport V830 R20', 'Bicicleta BMX Quimbaya línea Sport, rodada 20, color negro, con pegs incluidos y cuadro de cromoly.', 1869000.00, 1, 'uploads/productos/seed-bicicletas-042.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Pacífico Max T584 R28', 'Bicicleta eléctrica Pacífico línea Max, rodada 28, color gris, con pantalla LCD y pantalla LCD.', 12253000.00, 13, 'uploads/productos/seed-bicicletas-043.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Orinoco Expert U476 R700c', 'Bicicleta gravel Orinoco línea Expert, rodada 700c, color gris, con manubrio drop y frenos de disco.', 5213000.00, 31, 'uploads/productos/seed-bicicletas-044.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Orinoco Lite H818 R16', 'Bicicleta plegable Orinoco línea Lite, rodada 16, color blanco, con plegado en 10 segundos y cuadro de aluminio.', 3684000.00, 47, 'uploads/productos/seed-bicicletas-045.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Quimbaya Classic E726 R20', 'Bicicleta infantil Quimbaya línea Classic, rodada 20, color amarillo, con ruedas de entrenamiento y cuadro liviano.', 403000.00, 59, 'uploads/productos/seed-bicicletas-046.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Magdalena Elite M207 R700c', 'Bicicleta de piñón fijo Magdalena línea Elite, rodada 700c, color azul, con rines de perfil alto y manubrio bullhorn.', 2435000.00, 4, 'uploads/productos/seed-bicicletas-047.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Tayrona Expert W131 R26', 'Bicicleta de cicloturismo Tayrona línea Expert, rodada 26, color rojo, con cuadro de acero y portaequipajes delantero y trasero.', 2778000.00, 38, 'uploads/productos/seed-bicicletas-048.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Colibrí Race P297 R27.5', 'Bicicleta de montaña Colibrí línea Race, rodada 27.5, color gris, con doble suspensión y doble suspensión.', 5875000.00, 48, 'uploads/productos/seed-bicicletas-049.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Cumbre Pro H544 R700c', 'Bicicleta de ruta Cumbre línea Pro, rodada 700c, color naranja, con grupo de 22 velocidades y ruedas aerodinámicas.', 13084000.00, 59, 'uploads/productos/seed-bicicletas-050.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Nevado Race K148 R28', 'Bicicleta urbana Nevado línea Race, rodada 28, color azul, con guardabarros y sillín confort.', 1141000.00, 7, 'uploads/productos/seed-bicicletas-051.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Sierra Nevada Comp M904 R20', 'Bicicleta BMX Sierra Nevada línea Comp, rodada 20, color azul, con cuadro de cromoly y rotor 360°.', 1641000.00, 11, 'uploads/productos/seed-bicicletas-052.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Colibrí Pro U606 R28', 'Bicicleta eléctrica Colibrí línea Pro, rodada 28, color negro, con batería de 500 Wh y autonomía de 80 km.', 8556000.00, 31, 'uploads/productos/seed-bicicletas-053.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Volcán Max E745 R650b', 'Bicicleta gravel Volcán línea Max, rodada 650b, color verde, con frenos de disco y manubrio drop.', 8655000.00, 26, 'uploads/productos/seed-bicicletas-054.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Puma Elite E309 R16', 'Bicicleta plegable Puma línea Elite, rodada 16, color azul, con plegado en 10 segundos y bolsa de transporte.', 2342000.00, 4, 'uploads/productos/seed-bicicletas-055.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Ráfaga Classic D846 R12', 'Bicicleta infantil Ráfaga línea Classic, rodada 12, color azul, con frenos V-brake y ruedas de entrenamiento.', 1024000.00, 18, 'uploads/productos/seed-bicicletas-056.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Cóndor Comp V523 R700c', 'Bicicleta de piñón fijo Cóndor línea Comp, rodada 700c, color negro, con cuadro de acero y rines de perfil alto.', 1950000.00, 9, 'uploads/productos/seed-bicicletas-057.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Orinoco Sport I104 R700c', 'Bicicleta de cicloturismo Orinoco línea Sport, rodada 700c, color amarillo, con 27 velocidades y dínamo en buje.', 2603000.00, 3, 'uploads/productos/seed-bicicletas-058.jpg', 'Activo'),
 (@cat_Bicicletas, 'MTB Andina Max Q809 R29', 'Bicicleta de montaña Andina línea Max, rodada 29, color blanco, con doble suspensión y doble suspensión.', 4026000.00, 51, 'uploads/productos/seed-bicicletas-059.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Colibrí Neo I345 R700c', 'Bicicleta de ruta Colibrí línea Neo, rodada 700c, color amarillo, con frenos de disco y grupo de 22 velocidades.', 4385000.00, 50, 'uploads/productos/seed-bicicletas-060.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Cumbre Expert Q818 R26', 'Bicicleta urbana Cumbre línea Expert, rodada 26, color blanco, con sillín confort y parrilla trasera.', 1625000.00, 11, 'uploads/productos/seed-bicicletas-061.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Puma Lite P159 R20', 'Bicicleta BMX Puma línea Lite, rodada 20, color gris, con rotor 360° y pegs incluidos.', 2065000.00, 41, 'uploads/productos/seed-bicicletas-062.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Andina Expert N125 R27.5', 'Bicicleta eléctrica Andina línea Expert, rodada 27.5, color naranja, con autonomía de 80 km y autonomía de 80 km.', 8534000.00, 38, 'uploads/productos/seed-bicicletas-063.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Volcán Max C272 R650b', 'Bicicleta gravel Volcán línea Max, rodada 650b, color gris, con frenos de disco y llantas tubeless.', 8637000.00, 38, 'uploads/productos/seed-bicicletas-064.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Orinoco Comp T588 R16', 'Bicicleta plegable Orinoco línea Comp, rodada 16, color azul, con plegado en 10 segundos y 7 velocidades.', 3278000.00, 4, 'uploads/productos/seed-bicicletas-065.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Colibrí Expert R650 R24', 'Bicicleta infantil Colibrí línea Expert, rodada 24, color blanco, con cadena protegida y cuadro liviano.', 688000.00, 8, 'uploads/productos/seed-bicicletas-066.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Pacífico Explorer Z439 R700c', 'Bicicleta de piñón fijo Pacífico línea Explorer, rodada 700c, color blanco, con manubrio bullhorn y cuadro de acero.', 827000.00, 29, 'uploads/productos/seed-bicicletas-067.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Cóndor Neo V125 R700c', 'Bicicleta de cicloturismo Cóndor línea Neo, rodada 700c, color verde, con 27 velocidades y cuadro de acero.', 4768000.00, 25, 'uploads/productos/seed-bicicletas-068.jpg', 'Inactivo'),
 (@cat_Bicicletas, 'MTB Volcán Race E807 R29', 'Bicicleta de montaña Volcán línea Race, rodada 29, color naranja, con transmisión 1x12 y suspensión delantera.', 8884000.00, 0, 'uploads/productos/seed-bicicletas-069.jpg', 'Activo'),
 (@cat_Bicicletas, 'Ruta Orinoco Explorer G158 R700c', 'Bicicleta de ruta Orinoco línea Explorer, rodada 700c, color verde, con grupo de 22 velocidades y ruedas aerodinámicas.', 12991000.00, 57, 'uploads/productos/seed-bicicletas-070.jpg', 'Activo'),
 (@cat_Bicicletas, 'Urbana Sierra Nevada Comp J462 R26', 'Bicicleta urbana Sierra Nevada línea Comp, rodada 26, color verde, con guardabarros y sillín confort.', 1492000.00, 42, 'uploads/productos/seed-bicicletas-071.jpg', 'Activo'),
 (@cat_Bicicletas, 'BMX Cumbre Max O914 R20', 'Bicicleta BMX Cumbre línea Max, rodada 20, color azul, con pegs incluidos y pegs incluidos.', 1664000.00, 10, 'uploads/productos/seed-bicicletas-072.jpg', 'Activo'),
 (@cat_Bicicletas, 'Eléctrica Puma Neo E891 R26', 'Bicicleta eléctrica Puma línea Neo, rodada 26, color rojo, con autonomía de 80 km y autonomía de 80 km.', 13842000.00, 3, 'uploads/productos/seed-bicicletas-073.jpg', 'Activo'),
 (@cat_Bicicletas, 'Gravel Sierra Nevada Race Z528 R650b', 'Bicicleta gravel Sierra Nevada línea Race, rodada 650b, color naranja, con anclajes para bikepacking y llantas tubeless.', 3801000.00, 16, 'uploads/productos/seed-bicicletas-074.jpg', 'Activo'),
 (@cat_Bicicletas, 'Plegable Sierra Nevada Expert J123 R16', 'Bicicleta plegable Sierra Nevada línea Expert, rodada 16, color naranja, con cuadro de aluminio y 7 velocidades.', 1465000.00, 48, 'uploads/productos/seed-bicicletas-075.jpg', 'Activo'),
 (@cat_Bicicletas, 'Infantil Volcán Expert L462 R20', 'Bicicleta infantil Volcán línea Expert, rodada 20, color amarillo, con ruedas de entrenamiento y frenos V-brake.', 997000.00, 20, 'uploads/productos/seed-bicicletas-076.jpg', 'Activo'),
 (@cat_Bicicletas, 'Fixie Orinoco Comp Y605 R700c', 'Bicicleta de piñón fijo Orinoco línea Comp, rodada 700c, color amarillo, con piñón fijo/libre y manubrio bullhorn.', 1941000.00, 7, 'uploads/productos/seed-bicicletas-077.jpg', 'Activo'),
 (@cat_Bicicletas, 'Touring Pacífico Lite R731 R700c', 'Bicicleta de cicloturismo Pacífico línea Lite, rodada 700c, color blanco, con portaequipajes delantero y trasero y portaequipajes delantero y trasero.', 6460000.00, 32, 'uploads/productos/seed-bicicletas-078.jpg', 'Activo')
ON DUPLICATE KEY UPDATE nombre_producto = nombre_producto;
INSERT INTO producto (id_categoria, nombre_producto, descripcion_producto, precio_producto, cantidad_stock, imagen_producto, estado_producto) VALUES
 (@cat_Repuestos, 'Llanta Puma rodada 27.5 98', 'Llanta para bicicleta Puma, rodada 27.5. Compatible con la mayoría de bicicletas.', 231000.00, 44, 'uploads/productos/seed-repuestos-001.jpg', 'Activo'),
 (@cat_Repuestos, 'Neumático tubeless Halcón 27.5x2.4 66', 'Neumático sin cámara Halcón, 27.5x2.4. Compatible con la mayoría de bicicletas.', 203000.00, 0, 'uploads/productos/seed-repuestos-002.jpg', 'Activo'),
 (@cat_Repuestos, 'Cámara Volcán válvula schrader 52', 'Cámara de aire Volcán, válvula schrader. Compatible con la mayoría de bicicletas.', 20000.00, 19, 'uploads/productos/seed-repuestos-003.jpg', 'Activo'),
 (@cat_Repuestos, 'Cadena Ráfaga 12 velocidades 52', 'Cadena de transmisión Ráfaga, 12 velocidades. Compatible con la mayoría de bicicletas.', 251000.00, 51, 'uploads/productos/seed-repuestos-004.jpg', 'Activo'),
 (@cat_Repuestos, 'Cassette Tayrona 10-51T 41', 'Piñonera trasera Tayrona, 10-51T. Compatible con la mayoría de bicicletas.', 333000.00, 50, 'uploads/productos/seed-repuestos-005.jpg', 'Activo'),
 (@cat_Repuestos, 'Pastillas de freno Volcán orgánicas 51', 'Juego de pastillas para freno de disco Volcán, orgánicas. Compatible con la mayoría de bicicletas.', 45000.00, 10, 'uploads/productos/seed-repuestos-006.jpg', 'Activo'),
 (@cat_Repuestos, 'Disco de freno Pacífico 180 mm 99', 'Rotor de freno Pacífico, 180 mm. Compatible con la mayoría de bicicletas.', 103000.00, 0, 'uploads/productos/seed-repuestos-007.jpg', 'Activo'),
 (@cat_Repuestos, 'Pedales Cumbre automáticos SPD 35', 'Par de pedales Cumbre, automáticos SPD. Compatible con la mayoría de bicicletas.', 342000.00, 40, 'uploads/productos/seed-repuestos-008.jpg', 'Activo'),
 (@cat_Repuestos, 'Sillín Magdalena de gel 56', 'Sillín ergonómico Magdalena, de gel. Compatible con la mayoría de bicicletas.', 310000.00, 34, 'uploads/productos/seed-repuestos-009.jpg', 'Activo'),
 (@cat_Repuestos, 'Manubrio Colibrí riser 780 mm 60', 'Manubrio de aluminio Colibrí, riser 780 mm. Compatible con la mayoría de bicicletas.', 382000.00, 31, 'uploads/productos/seed-repuestos-010.jpg', 'Activo'),
 (@cat_Repuestos, 'Desviador trasero Ráfaga 12 velocidades 18', 'Descarrilador trasero Ráfaga, 12 velocidades. Compatible con la mayoría de bicicletas.', 1150000.00, 1, 'uploads/productos/seed-repuestos-011.jpg', 'Activo'),
 (@cat_Repuestos, 'Plato Volcán 32T 53', 'Plato delantero Volcán, 32T. Compatible con la mayoría de bicicletas.', 489000.00, 6, 'uploads/productos/seed-repuestos-012.jpg', 'Activo'),
 (@cat_Repuestos, 'Rin Cumbre 29 pulgadas 84', 'Rin de doble pared Cumbre, 29 pulgadas. Compatible con la mayoría de bicicletas.', 629000.00, 3, 'uploads/productos/seed-repuestos-013.jpg', 'Activo'),
 (@cat_Repuestos, 'Tija de sillín Colibrí 31.6 mm 94', 'Tija de sillín Colibrí, 31.6 mm. Compatible con la mayoría de bicicletas.', 320000.00, 11, 'uploads/productos/seed-repuestos-014.jpg', 'Activo'),
 (@cat_Repuestos, 'Llanta Ráfaga 700x25c 78', 'Llanta para bicicleta Ráfaga, 700x25c. Compatible con la mayoría de bicicletas.', 138000.00, 32, 'uploads/productos/seed-repuestos-015.jpg', 'Activo'),
 (@cat_Repuestos, 'Neumático tubeless Cumbre 29x2.25 65', 'Neumático sin cámara Cumbre, 29x2.25. Compatible con la mayoría de bicicletas.', 133000.00, 33, 'uploads/productos/seed-repuestos-016.jpg', 'Activo'),
 (@cat_Repuestos, 'Cámara Colibrí válvula presta 48', 'Cámara de aire Colibrí, válvula presta. Compatible con la mayoría de bicicletas.', 32000.00, 20, 'uploads/productos/seed-repuestos-017.jpg', 'Activo'),
 (@cat_Repuestos, 'Cadena Pacífico 12 velocidades 19', 'Cadena de transmisión Pacífico, 12 velocidades. Compatible con la mayoría de bicicletas.', 76000.00, 8, 'uploads/productos/seed-repuestos-018.jpg', 'Activo'),
 (@cat_Repuestos, 'Cassette Ráfaga 11-28T 34', 'Piñonera trasera Ráfaga, 11-28T. Compatible con la mayoría de bicicletas.', 640000.00, 15, 'uploads/productos/seed-repuestos-019.jpg', 'Activo'),
 (@cat_Repuestos, 'Pastillas de freno Ráfaga orgánicas 13', 'Juego de pastillas para freno de disco Ráfaga, orgánicas. Compatible con la mayoría de bicicletas.', 43000.00, 15, 'uploads/productos/seed-repuestos-020.jpg', 'Activo'),
 (@cat_Repuestos, 'Disco de freno Magdalena 180 mm 67', 'Rotor de freno Magdalena, 180 mm. Compatible con la mayoría de bicicletas.', 120000.00, 27, 'uploads/productos/seed-repuestos-021.jpg', 'Activo'),
 (@cat_Repuestos, 'Pedales Colibrí de plataforma 35', 'Par de pedales Colibrí, de plataforma. Compatible con la mayoría de bicicletas.', 388000.00, 8, 'uploads/productos/seed-repuestos-022.jpg', 'Activo'),
 (@cat_Repuestos, 'Sillín Cóndor de gel 38', 'Sillín ergonómico Cóndor, de gel. Compatible con la mayoría de bicicletas.', 384000.00, 59, 'uploads/productos/seed-repuestos-023.jpg', 'Activo'),
 (@cat_Repuestos, 'Manubrio Orinoco drop 420 mm 97', 'Manubrio de aluminio Orinoco, drop 420 mm. Compatible con la mayoría de bicicletas.', 504000.00, 32, 'uploads/productos/seed-repuestos-024.jpg', 'Activo'),
 (@cat_Repuestos, 'Desviador trasero Magdalena 11 velocidades 99', 'Descarrilador trasero Magdalena, 11 velocidades. Compatible con la mayoría de bicicletas.', 573000.00, 11, 'uploads/productos/seed-repuestos-025.jpg', 'Activo'),
 (@cat_Repuestos, 'Plato Sierra Nevada 36T 12', 'Plato delantero Sierra Nevada, 36T. Compatible con la mayoría de bicicletas.', 126000.00, 3, 'uploads/productos/seed-repuestos-026.jpg', 'Activo'),
 (@cat_Repuestos, 'Rin Puma 700c 59', 'Rin de doble pared Puma, 700c. Compatible con la mayoría de bicicletas.', 647000.00, 46, 'uploads/productos/seed-repuestos-027.jpg', 'Inactivo'),
 (@cat_Repuestos, 'Tija de sillín Andina telescópica 150 mm 18', 'Tija de sillín Andina, telescópica 150 mm. Compatible con la mayoría de bicicletas.', 829000.00, 40, 'uploads/productos/seed-repuestos-028.jpg', 'Activo'),
 (@cat_Repuestos, 'Llanta Ráfaga rodada 29 14', 'Llanta para bicicleta Ráfaga, rodada 29. Compatible con la mayoría de bicicletas.', 271000.00, 47, 'uploads/productos/seed-repuestos-029.jpg', 'Activo'),
 (@cat_Repuestos, 'Neumático tubeless Quimbaya 29x2.25 99', 'Neumático sin cámara Quimbaya, 29x2.25. Compatible con la mayoría de bicicletas.', 372000.00, 0, 'uploads/productos/seed-repuestos-030.jpg', 'Activo'),
 (@cat_Repuestos, 'Cámara Sierra Nevada válvula schrader 39', 'Cámara de aire Sierra Nevada, válvula schrader. Compatible con la mayoría de bicicletas.', 22000.00, 53, 'uploads/productos/seed-repuestos-031.jpg', 'Activo'),
 (@cat_Repuestos, 'Cadena Cóndor 8 velocidades 32', 'Cadena de transmisión Cóndor, 8 velocidades. Compatible con la mayoría de bicicletas.', 142000.00, 2, 'uploads/productos/seed-repuestos-032.jpg', 'Activo'),
 (@cat_Repuestos, 'Cassette Volcán 11-28T 12', 'Piñonera trasera Volcán, 11-28T. Compatible con la mayoría de bicicletas.', 770000.00, 11, 'uploads/productos/seed-repuestos-033.jpg', 'Activo'),
 (@cat_Repuestos, 'Pastillas de freno Sierra Nevada orgánicas 55', 'Juego de pastillas para freno de disco Sierra Nevada, orgánicas. Compatible con la mayoría de bicicletas.', 112000.00, 4, 'uploads/productos/seed-repuestos-034.jpg', 'Activo'),
 (@cat_Repuestos, 'Disco de freno Cumbre 160 mm 72', 'Rotor de freno Cumbre, 160 mm. Compatible con la mayoría de bicicletas.', 87000.00, 56, 'uploads/productos/seed-repuestos-035.jpg', 'Activo'),
 (@cat_Repuestos, 'Pedales Orinoco de plataforma 91', 'Par de pedales Orinoco, de plataforma. Compatible con la mayoría de bicicletas.', 247000.00, 40, 'uploads/productos/seed-repuestos-036.jpg', 'Activo'),
 (@cat_Repuestos, 'Sillín Andina de carbono 57', 'Sillín ergonómico Andina, de carbono. Compatible con la mayoría de bicicletas.', 173000.00, 49, 'uploads/productos/seed-repuestos-001.jpg', 'Activo'),
 (@cat_Repuestos, 'Manubrio Magdalena plano 760 mm 57', 'Manubrio de aluminio Magdalena, plano 760 mm. Compatible con la mayoría de bicicletas.', 167000.00, 41, 'uploads/productos/seed-repuestos-002.jpg', 'Activo'),
 (@cat_Repuestos, 'Desviador trasero Orinoco 11 velocidades 21', 'Descarrilador trasero Orinoco, 11 velocidades. Compatible con la mayoría de bicicletas.', 831000.00, 4, 'uploads/productos/seed-repuestos-003.jpg', 'Activo'),
 (@cat_Repuestos, 'Plato Cumbre 36T 19', 'Plato delantero Cumbre, 36T. Compatible con la mayoría de bicicletas.', 160000.00, 5, 'uploads/productos/seed-repuestos-004.jpg', 'Activo'),
 (@cat_Repuestos, 'Rin Andina 27.5 pulgadas 96', 'Rin de doble pared Andina, 27.5 pulgadas. Compatible con la mayoría de bicicletas.', 786000.00, 55, 'uploads/productos/seed-repuestos-005.jpg', 'Activo'),
 (@cat_Repuestos, 'Tija de sillín Puma 31.6 mm 24', 'Tija de sillín Puma, 31.6 mm. Compatible con la mayoría de bicicletas.', 251000.00, 31, 'uploads/productos/seed-repuestos-006.jpg', 'Activo'),
 (@cat_Repuestos, 'Llanta Tayrona rodada 27.5 55', 'Llanta para bicicleta Tayrona, rodada 27.5. Compatible con la mayoría de bicicletas.', 100000.00, 30, 'uploads/productos/seed-repuestos-007.jpg', 'Activo'),
 (@cat_Repuestos, 'Neumático tubeless Halcón 29x2.25 59', 'Neumático sin cámara Halcón, 29x2.25. Compatible con la mayoría de bicicletas.', 135000.00, 36, 'uploads/productos/seed-repuestos-008.jpg', 'Activo'),
 (@cat_Repuestos, 'Cámara Quimbaya válvula schrader 24', 'Cámara de aire Quimbaya, válvula schrader. Compatible con la mayoría de bicicletas.', 42000.00, 47, 'uploads/productos/seed-repuestos-009.jpg', 'Activo'),
 (@cat_Repuestos, 'Cadena Andina 12 velocidades 69', 'Cadena de transmisión Andina, 12 velocidades. Compatible con la mayoría de bicicletas.', 124000.00, 60, 'uploads/productos/seed-repuestos-010.jpg', 'Activo'),
 (@cat_Repuestos, 'Cassette Orinoco 11-42T 78', 'Piñonera trasera Orinoco, 11-42T. Compatible con la mayoría de bicicletas.', 790000.00, 10, 'uploads/productos/seed-repuestos-011.jpg', 'Activo'),
 (@cat_Repuestos, 'Pastillas de freno Nevado orgánicas 58', 'Juego de pastillas para freno de disco Nevado, orgánicas. Compatible con la mayoría de bicicletas.', 72000.00, 32, 'uploads/productos/seed-repuestos-012.jpg', 'Activo'),
 (@cat_Repuestos, 'Disco de freno Pacífico 160 mm 32', 'Rotor de freno Pacífico, 160 mm. Compatible con la mayoría de bicicletas.', 221000.00, 44, 'uploads/productos/seed-repuestos-013.jpg', 'Activo'),
 (@cat_Repuestos, 'Pedales Quimbaya de plataforma 42', 'Par de pedales Quimbaya, de plataforma. Compatible con la mayoría de bicicletas.', 273000.00, 46, 'uploads/productos/seed-repuestos-014.jpg', 'Activo'),
 (@cat_Repuestos, 'Sillín Tayrona de gel 80', 'Sillín ergonómico Tayrona, de gel. Compatible con la mayoría de bicicletas.', 243000.00, 48, 'uploads/productos/seed-repuestos-015.jpg', 'Activo'),
 (@cat_Repuestos, 'Manubrio Orinoco riser 780 mm 49', 'Manubrio de aluminio Orinoco, riser 780 mm. Compatible con la mayoría de bicicletas.', 282000.00, 54, 'uploads/productos/seed-repuestos-016.jpg', 'Activo'),
 (@cat_Repuestos, 'Desviador trasero Magdalena 12 velocidades 82', 'Descarrilador trasero Magdalena, 12 velocidades. Compatible con la mayoría de bicicletas.', 522000.00, 49, 'uploads/productos/seed-repuestos-017.jpg', 'Activo'),
 (@cat_Repuestos, 'Plato Magdalena 34T 25', 'Plato delantero Magdalena, 34T. Compatible con la mayoría de bicicletas.', 592000.00, 14, 'uploads/productos/seed-repuestos-018.jpg', 'Activo'),
 (@cat_Repuestos, 'Rin Tayrona 27.5 pulgadas 22', 'Rin de doble pared Tayrona, 27.5 pulgadas. Compatible con la mayoría de bicicletas.', 588000.00, 58, 'uploads/productos/seed-repuestos-019.jpg', 'Activo'),
 (@cat_Repuestos, 'Tija de sillín Halcón telescópica 150 mm 80', 'Tija de sillín Halcón, telescópica 150 mm. Compatible con la mayoría de bicicletas.', 503000.00, 60, 'uploads/productos/seed-repuestos-020.jpg', 'Activo'),
 (@cat_Repuestos, 'Llanta Tayrona 700x32c 75', 'Llanta para bicicleta Tayrona, 700x32c. Compatible con la mayoría de bicicletas.', 74000.00, 22, 'uploads/productos/seed-repuestos-021.jpg', 'Activo'),
 (@cat_Repuestos, 'Neumático tubeless Puma 27.5x2.4 64', 'Neumático sin cámara Puma, 27.5x2.4. Compatible con la mayoría de bicicletas.', 284000.00, 40, 'uploads/productos/seed-repuestos-022.jpg', 'Activo'),
 (@cat_Repuestos, 'Cámara Puma válvula schrader 68', 'Cámara de aire Puma, válvula schrader. Compatible con la mayoría de bicicletas.', 38000.00, 58, 'uploads/productos/seed-repuestos-023.jpg', 'Activo'),
 (@cat_Repuestos, 'Cadena Puma 12 velocidades 90', 'Cadena de transmisión Puma, 12 velocidades. Compatible con la mayoría de bicicletas.', 80000.00, 1, 'uploads/productos/seed-repuestos-024.jpg', 'Activo'),
 (@cat_Repuestos, 'Cassette Cóndor 10-51T 62', 'Piñonera trasera Cóndor, 10-51T. Compatible con la mayoría de bicicletas.', 760000.00, 60, 'uploads/productos/seed-repuestos-025.jpg', 'Activo'),
 (@cat_Repuestos, 'Pastillas de freno Sierra Nevada orgánicas 11', 'Juego de pastillas para freno de disco Sierra Nevada, orgánicas. Compatible con la mayoría de bicicletas.', 96000.00, 39, 'uploads/productos/seed-repuestos-026.jpg', 'Activo'),
 (@cat_Repuestos, 'Disco de freno Andina 203 mm 81', 'Rotor de freno Andina, 203 mm. Compatible con la mayoría de bicicletas.', 105000.00, 57, 'uploads/productos/seed-repuestos-027.jpg', 'Activo'),
 (@cat_Repuestos, 'Pedales Quimbaya de plataforma 96', 'Par de pedales Quimbaya, de plataforma. Compatible con la mayoría de bicicletas.', 283000.00, 54, 'uploads/productos/seed-repuestos-028.jpg', 'Activo'),
 (@cat_Repuestos, 'Sillín Orinoco de carbono 81', 'Sillín ergonómico Orinoco, de carbono. Compatible con la mayoría de bicicletas.', 93000.00, 52, 'uploads/productos/seed-repuestos-029.jpg', 'Activo'),
 (@cat_Repuestos, 'Manubrio Cumbre drop 420 mm 49', 'Manubrio de aluminio Cumbre, drop 420 mm. Compatible con la mayoría de bicicletas.', 473000.00, 30, 'uploads/productos/seed-repuestos-030.jpg', 'Activo'),
 (@cat_Repuestos, 'Desviador trasero Halcón 11 velocidades 47', 'Descarrilador trasero Halcón, 11 velocidades. Compatible con la mayoría de bicicletas.', 725000.00, 33, 'uploads/productos/seed-repuestos-031.jpg', 'Activo'),
 (@cat_Repuestos, 'Plato Orinoco 34T 97', 'Plato delantero Orinoco, 34T. Compatible con la mayoría de bicicletas.', 173000.00, 41, 'uploads/productos/seed-repuestos-032.jpg', 'Activo'),
 (@cat_Repuestos, 'Rin Orinoco 29 pulgadas 95', 'Rin de doble pared Orinoco, 29 pulgadas. Compatible con la mayoría de bicicletas.', 158000.00, 38, 'uploads/productos/seed-repuestos-033.jpg', 'Activo'),
 (@cat_Repuestos, 'Tija de sillín Nevado 31.6 mm 35', 'Tija de sillín Nevado, 31.6 mm. Compatible con la mayoría de bicicletas.', 510000.00, 51, 'uploads/productos/seed-repuestos-034.jpg', 'Activo'),
 (@cat_Repuestos, 'Llanta Volcán rodada 29 26', 'Llanta para bicicleta Volcán, rodada 29. Compatible con la mayoría de bicicletas.', 117000.00, 5, 'uploads/productos/seed-repuestos-035.jpg', 'Activo'),
 (@cat_Repuestos, 'Neumático tubeless Cóndor 27.5x2.4 95', 'Neumático sin cámara Cóndor, 27.5x2.4. Compatible con la mayoría de bicicletas.', 226000.00, 46, 'uploads/productos/seed-repuestos-036.jpg', 'Activo'),
 (@cat_Repuestos, 'Cámara Puma válvula schrader 40', 'Cámara de aire Puma, válvula schrader. Compatible con la mayoría de bicicletas.', 17000.00, 19, 'uploads/productos/seed-repuestos-001.jpg', 'Activo'),
 (@cat_Repuestos, 'Cadena Andina 8 velocidades 73', 'Cadena de transmisión Andina, 8 velocidades. Compatible con la mayoría de bicicletas.', 157000.00, 0, 'uploads/productos/seed-repuestos-002.jpg', 'Activo'),
 (@cat_Repuestos, 'Cassette Volcán 10-51T 25', 'Piñonera trasera Volcán, 10-51T. Compatible con la mayoría de bicicletas.', 878000.00, 0, 'uploads/productos/seed-repuestos-003.jpg', 'Activo'),
 (@cat_Repuestos, 'Pastillas de freno Ráfaga orgánicas 37', 'Juego de pastillas para freno de disco Ráfaga, orgánicas. Compatible con la mayoría de bicicletas.', 119000.00, 20, 'uploads/productos/seed-repuestos-004.jpg', 'Activo'),
 (@cat_Repuestos, 'Disco de freno Pacífico 160 mm 89', 'Rotor de freno Pacífico, 160 mm. Compatible con la mayoría de bicicletas.', 61000.00, 35, 'uploads/productos/seed-repuestos-005.jpg', 'Activo'),
 (@cat_Repuestos, 'Pedales Halcón automáticos SPD 35', 'Par de pedales Halcón, automáticos SPD. Compatible con la mayoría de bicicletas.', 107000.00, 32, 'uploads/productos/seed-repuestos-006.jpg', 'Activo'),
 (@cat_Repuestos, 'Sillín Ráfaga de ruta 11', 'Sillín ergonómico Ráfaga, de ruta. Compatible con la mayoría de bicicletas.', 391000.00, 9, 'uploads/productos/seed-repuestos-007.jpg', 'Activo'),
 (@cat_Repuestos, 'Manubrio Quimbaya riser 780 mm 10', 'Manubrio de aluminio Quimbaya, riser 780 mm. Compatible con la mayoría de bicicletas.', 381000.00, 2, 'uploads/productos/seed-repuestos-008.jpg', 'Activo'),
 (@cat_Repuestos, 'Desviador trasero Sierra Nevada 11 velocidades 34', 'Descarrilador trasero Sierra Nevada, 11 velocidades. Compatible con la mayoría de bicicletas.', 370000.00, 44, 'uploads/productos/seed-repuestos-009.jpg', 'Activo'),
 (@cat_Repuestos, 'Plato Puma 34T 40', 'Plato delantero Puma, 34T. Compatible con la mayoría de bicicletas.', 423000.00, 5, 'uploads/productos/seed-repuestos-010.jpg', 'Activo'),
 (@cat_Repuestos, 'Rin Nevado 700c 20', 'Rin de doble pared Nevado, 700c. Compatible con la mayoría de bicicletas.', 641000.00, 14, 'uploads/productos/seed-repuestos-011.jpg', 'Activo'),
 (@cat_Repuestos, 'Tija de sillín Cóndor telescópica 150 mm 85', 'Tija de sillín Cóndor, telescópica 150 mm. Compatible con la mayoría de bicicletas.', 359000.00, 7, 'uploads/productos/seed-repuestos-012.jpg', 'Activo'),
 (@cat_Repuestos, 'Llanta Cóndor rodada 29 92', 'Llanta para bicicleta Cóndor, rodada 29. Compatible con la mayoría de bicicletas.', 111000.00, 31, 'uploads/productos/seed-repuestos-013.jpg', 'Activo'),
 (@cat_Repuestos, 'Neumático tubeless Halcón 29x2.25 28', 'Neumático sin cámara Halcón, 29x2.25. Compatible con la mayoría de bicicletas.', 279000.00, 21, 'uploads/productos/seed-repuestos-014.jpg', 'Activo'),
 (@cat_Repuestos, 'Cámara Quimbaya válvula schrader 97', 'Cámara de aire Quimbaya, válvula schrader. Compatible con la mayoría de bicicletas.', 34000.00, 14, 'uploads/productos/seed-repuestos-015.jpg', 'Activo'),
 (@cat_Repuestos, 'Cadena Quimbaya 12 velocidades 90', 'Cadena de transmisión Quimbaya, 12 velocidades. Compatible con la mayoría de bicicletas.', 91000.00, 48, 'uploads/productos/seed-repuestos-016.jpg', 'Activo'),
 (@cat_Repuestos, 'Cassette Orinoco 11-28T 56', 'Piñonera trasera Orinoco, 11-28T. Compatible con la mayoría de bicicletas.', 932000.00, 56, 'uploads/productos/seed-repuestos-017.jpg', 'Activo'),
 (@cat_Repuestos, 'Pastillas de freno Nevado orgánicas 87', 'Juego de pastillas para freno de disco Nevado, orgánicas. Compatible con la mayoría de bicicletas.', 49000.00, 3, 'uploads/productos/seed-repuestos-018.jpg', 'Activo'),
 (@cat_Repuestos, 'Disco de freno Quimbaya 180 mm 78', 'Rotor de freno Quimbaya, 180 mm. Compatible con la mayoría de bicicletas.', 153000.00, 28, 'uploads/productos/seed-repuestos-019.jpg', 'Activo'),
 (@cat_Repuestos, 'Pedales Andina automáticos SPD 55', 'Par de pedales Andina, automáticos SPD. Compatible con la mayoría de bicicletas.', 187000.00, 9, 'uploads/productos/seed-repuestos-020.jpg', 'Activo'),
 (@cat_Repuestos, 'Sillín Ráfaga de ruta 42', 'Sillín ergonómico Ráfaga, de ruta. Compatible con la mayoría de bicicletas.', 166000.00, 27, 'uploads/productos/seed-repuestos-021.jpg', 'Activo'),
 (@cat_Repuestos, 'Manubrio Pacífico plano 760 mm 70', 'Manubrio de aluminio Pacífico, plano 760 mm. Compatible con la mayoría de bicicletas.', 429000.00, 18, 'uploads/productos/seed-repuestos-022.jpg', 'Activo'),
 (@cat_Repuestos, 'Desviador trasero Ráfaga 12 velocidades 70', 'Descarrilador trasero Ráfaga, 12 velocidades. Compatible con la mayoría de bicicletas.', 705000.00, 38, 'uploads/productos/seed-repuestos-023.jpg', 'Activo'),
 (@cat_Repuestos, 'Plato Puma 32T 68', 'Plato delantero Puma, 32T. Compatible con la mayoría de bicicletas.', 214000.00, 34, 'uploads/productos/seed-repuestos-024.jpg', 'Activo'),
 (@cat_Repuestos, 'Rin Nevado 27.5 pulgadas 83', 'Rin de doble pared Nevado, 27.5 pulgadas. Compatible con la mayoría de bicicletas.', 201000.00, 7, 'uploads/productos/seed-repuestos-025.jpg', 'Activo'),
 (@cat_Repuestos, 'Tija de sillín Sierra Nevada 31.6 mm 14', 'Tija de sillín Sierra Nevada, 31.6 mm. Compatible con la mayoría de bicicletas.', 130000.00, 1, 'uploads/productos/seed-repuestos-026.jpg', 'Activo'),
 (@cat_Repuestos, 'Llanta Pacífico 700x32c 69', 'Llanta para bicicleta Pacífico, 700x32c. Compatible con la mayoría de bicicletas.', 46000.00, 33, 'uploads/productos/seed-repuestos-027.jpg', 'Activo'),
 (@cat_Repuestos, 'Neumático tubeless Quimbaya 27.5x2.4 43', 'Neumático sin cámara Quimbaya, 27.5x2.4. Compatible con la mayoría de bicicletas.', 278000.00, 7, 'uploads/productos/seed-repuestos-028.jpg', 'Activo')
ON DUPLICATE KEY UPDATE nombre_producto = nombre_producto;
INSERT INTO producto (id_categoria, nombre_producto, descripcion_producto, precio_producto, cantidad_stock, imagen_producto, estado_producto) VALUES
 (@cat_Repuestos, 'Cámara Halcón válvula schrader 84', 'Cámara de aire Halcón, válvula schrader. Compatible con la mayoría de bicicletas.', 20000.00, 19, 'uploads/productos/seed-repuestos-029.jpg', 'Activo'),
 (@cat_Repuestos, 'Cadena Orinoco 8 velocidades 17', 'Cadena de transmisión Orinoco, 8 velocidades. Compatible con la mayoría de bicicletas.', 236000.00, 4, 'uploads/productos/seed-repuestos-030.jpg', 'Activo'),
 (@cat_Repuestos, 'Cassette Colibrí 11-28T 41', 'Piñonera trasera Colibrí, 11-28T. Compatible con la mayoría de bicicletas.', 571000.00, 5, 'uploads/productos/seed-repuestos-031.jpg', 'Activo'),
 (@cat_Repuestos, 'Pastillas de freno Ráfaga orgánicas 89', 'Juego de pastillas para freno de disco Ráfaga, orgánicas. Compatible con la mayoría de bicicletas.', 77000.00, 6, 'uploads/productos/seed-repuestos-032.jpg', 'Activo'),
 (@cat_Repuestos, 'Disco de freno Tayrona 180 mm 58', 'Rotor de freno Tayrona, 180 mm. Compatible con la mayoría de bicicletas.', 229000.00, 34, 'uploads/productos/seed-repuestos-033.jpg', 'Activo'),
 (@cat_Repuestos, 'Pedales Volcán de plataforma 84', 'Par de pedales Volcán, de plataforma. Compatible con la mayoría de bicicletas.', 318000.00, 3, 'uploads/productos/seed-repuestos-034.jpg', 'Activo'),
 (@cat_Repuestos, 'Sillín Halcón de gel 45', 'Sillín ergonómico Halcón, de gel. Compatible con la mayoría de bicicletas.', 361000.00, 51, 'uploads/productos/seed-repuestos-035.jpg', 'Activo'),
 (@cat_Repuestos, 'Manubrio Ráfaga plano 760 mm 25', 'Manubrio de aluminio Ráfaga, plano 760 mm. Compatible con la mayoría de bicicletas.', 95000.00, 14, 'uploads/productos/seed-repuestos-036.jpg', 'Activo'),
 (@cat_Repuestos, 'Desviador trasero Volcán 12 velocidades 11', 'Descarrilador trasero Volcán, 12 velocidades. Compatible con la mayoría de bicicletas.', 649000.00, 28, 'uploads/productos/seed-repuestos-001.jpg', 'Activo'),
 (@cat_Repuestos, 'Plato Quimbaya 36T 50', 'Plato delantero Quimbaya, 36T. Compatible con la mayoría de bicicletas.', 220000.00, 18, 'uploads/productos/seed-repuestos-002.jpg', 'Activo'),
 (@cat_Repuestos, 'Rin Pacífico 27.5 pulgadas 26', 'Rin de doble pared Pacífico, 27.5 pulgadas. Compatible con la mayoría de bicicletas.', 269000.00, 18, 'uploads/productos/seed-repuestos-003.jpg', 'Activo'),
 (@cat_Repuestos, 'Tija de sillín Ráfaga 31.6 mm 48', 'Tija de sillín Ráfaga, 31.6 mm. Compatible con la mayoría de bicicletas.', 246000.00, 60, 'uploads/productos/seed-repuestos-004.jpg', 'Activo'),
 (@cat_Repuestos, 'Llanta Halcón 700x32c 49', 'Llanta para bicicleta Halcón, 700x32c. Compatible con la mayoría de bicicletas.', 240000.00, 4, 'uploads/productos/seed-repuestos-005.jpg', 'Activo'),
 (@cat_Repuestos, 'Neumático tubeless Colibrí 27.5x2.4 39', 'Neumático sin cámara Colibrí, 27.5x2.4. Compatible con la mayoría de bicicletas.', 238000.00, 46, 'uploads/productos/seed-repuestos-006.jpg', 'Activo'),
 (@cat_Repuestos, 'Cámara Andina válvula schrader 84', 'Cámara de aire Andina, válvula schrader. Compatible con la mayoría de bicicletas.', 20000.00, 38, 'uploads/productos/seed-repuestos-007.jpg', 'Activo'),
 (@cat_Repuestos, 'Cadena Nevado 11 velocidades 67', 'Cadena de transmisión Nevado, 11 velocidades. Compatible con la mayoría de bicicletas.', 123000.00, 27, 'uploads/productos/seed-repuestos-008.jpg', 'Activo'),
 (@cat_Repuestos, 'Cassette Volcán 11-42T 51', 'Piñonera trasera Volcán, 11-42T. Compatible con la mayoría de bicicletas.', 443000.00, 25, 'uploads/productos/seed-repuestos-009.jpg', 'Activo'),
 (@cat_Repuestos, 'Pastillas de freno Cumbre metálicas 85', 'Juego de pastillas para freno de disco Cumbre, metálicas. Compatible con la mayoría de bicicletas.', 51000.00, 27, 'uploads/productos/seed-repuestos-010.jpg', 'Activo'),
 (@cat_Repuestos, 'Disco de freno Cumbre 160 mm 65', 'Rotor de freno Cumbre, 160 mm. Compatible con la mayoría de bicicletas.', 176000.00, 23, 'uploads/productos/seed-repuestos-011.jpg', 'Activo'),
 (@cat_Repuestos, 'Pedales Quimbaya automáticos SPD 12', 'Par de pedales Quimbaya, automáticos SPD. Compatible con la mayoría de bicicletas.', 335000.00, 60, 'uploads/productos/seed-repuestos-012.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Tayrona Verde talla S 27', 'Casco para montaña con visera, marca Tayrona, talla S, color verde. Certificado de seguridad.', 539000.00, 1, 'uploads/productos/seed-cascos-001.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Ráfaga Rojo talla M 36', 'Casco aerodinámico para ruta, marca Ráfaga, talla M, color rojo. Certificado de seguridad.', 775000.00, 22, 'uploads/productos/seed-cascos-002.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Ráfaga Negro talla M 15', 'Casco urbano con luz trasera, marca Ráfaga, talla M, color negro. Certificado de seguridad.', 333000.00, 3, 'uploads/productos/seed-cascos-003.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Tayrona Amarillo talla XL 77', 'Casco integral para enduro y descenso, marca Tayrona, talla XL, color amarillo. Certificado de seguridad.', 533000.00, 60, 'uploads/productos/seed-cascos-004.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Colibrí Rojo talla M 73', 'Casco para niños con ajuste rápido, marca Colibrí, talla M, color rojo. Certificado de seguridad.', 126000.00, 29, 'uploads/productos/seed-cascos-005.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Magdalena Blanco talla XL 42', 'Casco para montaña con visera, marca Magdalena, talla XL, color blanco. Certificado de seguridad.', 595000.00, 42, 'uploads/productos/seed-cascos-006.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Nevado Negro talla S 52', 'Casco aerodinámico para ruta, marca Nevado, talla S, color negro. Certificado de seguridad.', 378000.00, 3, 'uploads/productos/seed-cascos-007.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Volcán Azul talla M 72', 'Casco urbano con luz trasera, marca Volcán, talla M, color azul. Certificado de seguridad.', 228000.00, 23, 'uploads/productos/seed-cascos-008.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Nevado Negro talla M 53', 'Casco integral para enduro y descenso, marca Nevado, talla M, color negro. Certificado de seguridad.', 733000.00, 14, 'uploads/productos/seed-cascos-009.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Cumbre Blanco talla S 35', 'Casco para niños con ajuste rápido, marca Cumbre, talla S, color blanco. Certificado de seguridad.', 132000.00, 51, 'uploads/productos/seed-cascos-010.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Nevado Gris talla M 10', 'Casco para montaña con visera, marca Nevado, talla M, color gris. Certificado de seguridad.', 360000.00, 38, 'uploads/productos/seed-cascos-011.jpg', 'Inactivo'),
 (@cat_Cascos, 'Casco de ruta Orinoco Verde talla L 90', 'Casco aerodinámico para ruta, marca Orinoco, talla L, color verde. Certificado de seguridad.', 218000.00, 38, 'uploads/productos/seed-cascos-012.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Cóndor Gris talla S 69', 'Casco urbano con luz trasera, marca Cóndor, talla S, color gris. Certificado de seguridad.', 252000.00, 10, 'uploads/productos/seed-cascos-013.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Colibrí Rojo talla M 89', 'Casco integral para enduro y descenso, marca Colibrí, talla M, color rojo. Certificado de seguridad.', 955000.00, 60, 'uploads/productos/seed-cascos-014.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Andina Rojo talla M 84', 'Casco para niños con ajuste rápido, marca Andina, talla M, color rojo. Certificado de seguridad.', 93000.00, 14, 'uploads/productos/seed-cascos-015.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Sierra Nevada Negro talla XL 52', 'Casco para montaña con visera, marca Sierra Nevada, talla XL, color negro. Certificado de seguridad.', 341000.00, 8, 'uploads/productos/seed-cascos-016.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Magdalena Gris talla XL 92', 'Casco aerodinámico para ruta, marca Magdalena, talla XL, color gris. Certificado de seguridad.', 307000.00, 16, 'uploads/productos/seed-cascos-017.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Orinoco Gris talla L 16', 'Casco urbano con luz trasera, marca Orinoco, talla L, color gris. Certificado de seguridad.', 196000.00, 0, 'uploads/productos/seed-cascos-018.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Andina Rojo talla S 89', 'Casco integral para enduro y descenso, marca Andina, talla S, color rojo. Certificado de seguridad.', 1166000.00, 2, 'uploads/productos/seed-cascos-019.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Ráfaga Blanco talla XL 57', 'Casco para niños con ajuste rápido, marca Ráfaga, talla XL, color blanco. Certificado de seguridad.', 138000.00, 9, 'uploads/productos/seed-cascos-001.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Magdalena Azul talla XL 28', 'Casco para montaña con visera, marca Magdalena, talla XL, color azul. Certificado de seguridad.', 417000.00, 41, 'uploads/productos/seed-cascos-002.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Colibrí Negro talla M 64', 'Casco aerodinámico para ruta, marca Colibrí, talla M, color negro. Certificado de seguridad.', 775000.00, 33, 'uploads/productos/seed-cascos-003.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Nevado Naranja talla S 69', 'Casco urbano con luz trasera, marca Nevado, talla S, color naranja. Certificado de seguridad.', 345000.00, 1, 'uploads/productos/seed-cascos-004.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Ráfaga Azul talla L 34', 'Casco integral para enduro y descenso, marca Ráfaga, talla L, color azul. Certificado de seguridad.', 1062000.00, 20, 'uploads/productos/seed-cascos-005.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Cóndor Blanco talla M 67', 'Casco para niños con ajuste rápido, marca Cóndor, talla M, color blanco. Certificado de seguridad.', 109000.00, 25, 'uploads/productos/seed-cascos-006.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Magdalena Naranja talla S 17', 'Casco para montaña con visera, marca Magdalena, talla S, color naranja. Certificado de seguridad.', 247000.00, 6, 'uploads/productos/seed-cascos-007.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Orinoco Negro talla M 54', 'Casco aerodinámico para ruta, marca Orinoco, talla M, color negro. Certificado de seguridad.', 376000.00, 36, 'uploads/productos/seed-cascos-008.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Quimbaya Gris talla S 38', 'Casco urbano con luz trasera, marca Quimbaya, talla S, color gris. Certificado de seguridad.', 309000.00, 59, 'uploads/productos/seed-cascos-009.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Quimbaya Blanco talla S 15', 'Casco integral para enduro y descenso, marca Quimbaya, talla S, color blanco. Certificado de seguridad.', 1298000.00, 4, 'uploads/productos/seed-cascos-010.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Tayrona Verde talla XL 54', 'Casco para niños con ajuste rápido, marca Tayrona, talla XL, color verde. Certificado de seguridad.', 105000.00, 49, 'uploads/productos/seed-cascos-011.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Colibrí Naranja talla XL 31', 'Casco para montaña con visera, marca Colibrí, talla XL, color naranja. Certificado de seguridad.', 335000.00, 20, 'uploads/productos/seed-cascos-012.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Magdalena Rojo talla L 11', 'Casco aerodinámico para ruta, marca Magdalena, talla L, color rojo. Certificado de seguridad.', 521000.00, 0, 'uploads/productos/seed-cascos-013.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Colibrí Rojo talla S 99', 'Casco urbano con luz trasera, marca Colibrí, talla S, color rojo. Certificado de seguridad.', 253000.00, 29, 'uploads/productos/seed-cascos-014.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Tayrona Rojo talla L 24', 'Casco integral para enduro y descenso, marca Tayrona, talla L, color rojo. Certificado de seguridad.', 1137000.00, 9, 'uploads/productos/seed-cascos-015.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Cumbre Amarillo talla L 88', 'Casco para niños con ajuste rápido, marca Cumbre, talla L, color amarillo. Certificado de seguridad.', 135000.00, 13, 'uploads/productos/seed-cascos-016.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Tayrona Negro talla L 45', 'Casco para montaña con visera, marca Tayrona, talla L, color negro. Certificado de seguridad.', 223000.00, 20, 'uploads/productos/seed-cascos-017.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Ráfaga Negro talla XL 77', 'Casco aerodinámico para ruta, marca Ráfaga, talla XL, color negro. Certificado de seguridad.', 825000.00, 45, 'uploads/productos/seed-cascos-018.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Puma Amarillo talla M 20', 'Casco urbano con luz trasera, marca Puma, talla M, color amarillo. Certificado de seguridad.', 317000.00, 41, 'uploads/productos/seed-cascos-019.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Puma Gris talla S 18', 'Casco integral para enduro y descenso, marca Puma, talla S, color gris. Certificado de seguridad.', 629000.00, 39, 'uploads/productos/seed-cascos-001.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Magdalena Amarillo talla L 74', 'Casco para niños con ajuste rápido, marca Magdalena, talla L, color amarillo. Certificado de seguridad.', 162000.00, 54, 'uploads/productos/seed-cascos-002.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Puma Naranja talla M 45', 'Casco para montaña con visera, marca Puma, talla M, color naranja. Certificado de seguridad.', 160000.00, 6, 'uploads/productos/seed-cascos-003.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Volcán Azul talla XL 55', 'Casco aerodinámico para ruta, marca Volcán, talla XL, color azul. Certificado de seguridad.', 463000.00, 26, 'uploads/productos/seed-cascos-004.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Tayrona Naranja talla S 98', 'Casco urbano con luz trasera, marca Tayrona, talla S, color naranja. Certificado de seguridad.', 245000.00, 5, 'uploads/productos/seed-cascos-005.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Cóndor Verde talla S 59', 'Casco integral para enduro y descenso, marca Cóndor, talla S, color verde. Certificado de seguridad.', 1115000.00, 26, 'uploads/productos/seed-cascos-006.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Pacífico Negro talla S 87', 'Casco para niños con ajuste rápido, marca Pacífico, talla S, color negro. Certificado de seguridad.', 134000.00, 54, 'uploads/productos/seed-cascos-007.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Sierra Nevada Gris talla M 50', 'Casco para montaña con visera, marca Sierra Nevada, talla M, color gris. Certificado de seguridad.', 424000.00, 59, 'uploads/productos/seed-cascos-008.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Nevado Azul talla XL 52', 'Casco aerodinámico para ruta, marca Nevado, talla XL, color azul. Certificado de seguridad.', 836000.00, 53, 'uploads/productos/seed-cascos-009.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Cóndor Negro talla S 29', 'Casco urbano con luz trasera, marca Cóndor, talla S, color negro. Certificado de seguridad.', 239000.00, 20, 'uploads/productos/seed-cascos-010.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Quimbaya Verde talla M 59', 'Casco integral para enduro y descenso, marca Quimbaya, talla M, color verde. Certificado de seguridad.', 629000.00, 0, 'uploads/productos/seed-cascos-011.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Cóndor Verde talla M 75', 'Casco para niños con ajuste rápido, marca Cóndor, talla M, color verde. Certificado de seguridad.', 72000.00, 30, 'uploads/productos/seed-cascos-012.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Cumbre Rojo talla S 27', 'Casco para montaña con visera, marca Cumbre, talla S, color rojo. Certificado de seguridad.', 609000.00, 8, 'uploads/productos/seed-cascos-013.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Halcón Azul talla L 48', 'Casco aerodinámico para ruta, marca Halcón, talla L, color azul. Certificado de seguridad.', 205000.00, 35, 'uploads/productos/seed-cascos-014.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Sierra Nevada Naranja talla M 23', 'Casco urbano con luz trasera, marca Sierra Nevada, talla M, color naranja. Certificado de seguridad.', 200000.00, 44, 'uploads/productos/seed-cascos-015.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Cóndor Amarillo talla L 34', 'Casco integral para enduro y descenso, marca Cóndor, talla L, color amarillo. Certificado de seguridad.', 703000.00, 22, 'uploads/productos/seed-cascos-016.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Nevado Azul talla M 98', 'Casco para niños con ajuste rápido, marca Nevado, talla M, color azul. Certificado de seguridad.', 87000.00, 3, 'uploads/productos/seed-cascos-017.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Nevado Blanco talla S 94', 'Casco para montaña con visera, marca Nevado, talla S, color blanco. Certificado de seguridad.', 273000.00, 15, 'uploads/productos/seed-cascos-018.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Colibrí Naranja talla XL 48', 'Casco aerodinámico para ruta, marca Colibrí, talla XL, color naranja. Certificado de seguridad.', 497000.00, 13, 'uploads/productos/seed-cascos-019.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Tayrona Verde talla M 75', 'Casco urbano con luz trasera, marca Tayrona, talla M, color verde. Certificado de seguridad.', 143000.00, 9, 'uploads/productos/seed-cascos-001.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Halcón Naranja talla XL 42', 'Casco integral para enduro y descenso, marca Halcón, talla XL, color naranja. Certificado de seguridad.', 939000.00, 9, 'uploads/productos/seed-cascos-002.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Cóndor Azul talla M 64', 'Casco para niños con ajuste rápido, marca Cóndor, talla M, color azul. Certificado de seguridad.', 76000.00, 37, 'uploads/productos/seed-cascos-003.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Halcón Gris talla L 88', 'Casco para montaña con visera, marca Halcón, talla L, color gris. Certificado de seguridad.', 501000.00, 31, 'uploads/productos/seed-cascos-004.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Andina Negro talla M 36', 'Casco aerodinámico para ruta, marca Andina, talla M, color negro. Certificado de seguridad.', 539000.00, 31, 'uploads/productos/seed-cascos-005.jpg', 'Inactivo'),
 (@cat_Cascos, 'Casco urbano Cumbre Verde talla M 37', 'Casco urbano con luz trasera, marca Cumbre, talla M, color verde. Certificado de seguridad.', 270000.00, 54, 'uploads/productos/seed-cascos-006.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Magdalena Blanco talla XL 36', 'Casco integral para enduro y descenso, marca Magdalena, talla XL, color blanco. Certificado de seguridad.', 1111000.00, 49, 'uploads/productos/seed-cascos-007.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Pacífico Rojo talla M 40', 'Casco para niños con ajuste rápido, marca Pacífico, talla M, color rojo. Certificado de seguridad.', 103000.00, 22, 'uploads/productos/seed-cascos-008.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Quimbaya Negro talla XL 97', 'Casco para montaña con visera, marca Quimbaya, talla XL, color negro. Certificado de seguridad.', 327000.00, 25, 'uploads/productos/seed-cascos-009.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Magdalena Blanco talla M 13', 'Casco aerodinámico para ruta, marca Magdalena, talla M, color blanco. Certificado de seguridad.', 665000.00, 39, 'uploads/productos/seed-cascos-010.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Magdalena Amarillo talla S 64', 'Casco urbano con luz trasera, marca Magdalena, talla S, color amarillo. Certificado de seguridad.', 138000.00, 57, 'uploads/productos/seed-cascos-011.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Orinoco Azul talla L 93', 'Casco integral para enduro y descenso, marca Orinoco, talla L, color azul. Certificado de seguridad.', 1393000.00, 52, 'uploads/productos/seed-cascos-012.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Pacífico Blanco talla XL 53', 'Casco para niños con ajuste rápido, marca Pacífico, talla XL, color blanco. Certificado de seguridad.', 124000.00, 41, 'uploads/productos/seed-cascos-013.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Pacífico Blanco talla XL 14', 'Casco para montaña con visera, marca Pacífico, talla XL, color blanco. Certificado de seguridad.', 347000.00, 3, 'uploads/productos/seed-cascos-014.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Sierra Nevada Verde talla XL 92', 'Casco aerodinámico para ruta, marca Sierra Nevada, talla XL, color verde. Certificado de seguridad.', 499000.00, 2, 'uploads/productos/seed-cascos-015.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Tayrona Blanco talla XL 12', 'Casco urbano con luz trasera, marca Tayrona, talla XL, color blanco. Certificado de seguridad.', 279000.00, 55, 'uploads/productos/seed-cascos-016.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Andina Negro talla M 40', 'Casco integral para enduro y descenso, marca Andina, talla M, color negro. Certificado de seguridad.', 1183000.00, 24, 'uploads/productos/seed-cascos-017.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Volcán Rojo talla S 20', 'Casco para niños con ajuste rápido, marca Volcán, talla S, color rojo. Certificado de seguridad.', 162000.00, 28, 'uploads/productos/seed-cascos-018.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Cumbre Rojo talla M 42', 'Casco para montaña con visera, marca Cumbre, talla M, color rojo. Certificado de seguridad.', 534000.00, 56, 'uploads/productos/seed-cascos-019.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Magdalena Naranja talla L 35', 'Casco aerodinámico para ruta, marca Magdalena, talla L, color naranja. Certificado de seguridad.', 183000.00, 50, 'uploads/productos/seed-cascos-001.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Orinoco Blanco talla M 84', 'Casco urbano con luz trasera, marca Orinoco, talla M, color blanco. Certificado de seguridad.', 308000.00, 3, 'uploads/productos/seed-cascos-002.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Pacífico Naranja talla XL 33', 'Casco integral para enduro y descenso, marca Pacífico, talla XL, color naranja. Certificado de seguridad.', 1008000.00, 43, 'uploads/productos/seed-cascos-003.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Colibrí Gris talla S 87', 'Casco para niños con ajuste rápido, marca Colibrí, talla S, color gris. Certificado de seguridad.', 71000.00, 29, 'uploads/productos/seed-cascos-004.jpg', 'Activo')
ON DUPLICATE KEY UPDATE nombre_producto = nombre_producto;
INSERT INTO producto (id_categoria, nombre_producto, descripcion_producto, precio_producto, cantidad_stock, imagen_producto, estado_producto) VALUES
 (@cat_Cascos, 'Casco MTB Magdalena Amarillo talla L 64', 'Casco para montaña con visera, marca Magdalena, talla L, color amarillo. Certificado de seguridad.', 201000.00, 3, 'uploads/productos/seed-cascos-005.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Ráfaga Rojo talla S 96', 'Casco aerodinámico para ruta, marca Ráfaga, talla S, color rojo. Certificado de seguridad.', 369000.00, 21, 'uploads/productos/seed-cascos-006.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Ráfaga Gris talla XL 78', 'Casco urbano con luz trasera, marca Ráfaga, talla XL, color gris. Certificado de seguridad.', 247000.00, 24, 'uploads/productos/seed-cascos-007.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Ráfaga Amarillo talla XL 16', 'Casco integral para enduro y descenso, marca Ráfaga, talla XL, color amarillo. Certificado de seguridad.', 557000.00, 14, 'uploads/productos/seed-cascos-008.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Sierra Nevada Verde talla XL 24', 'Casco para niños con ajuste rápido, marca Sierra Nevada, talla XL, color verde. Certificado de seguridad.', 111000.00, 39, 'uploads/productos/seed-cascos-009.jpg', 'Activo'),
 (@cat_Cascos, 'Casco MTB Cumbre Verde talla XL 61', 'Casco para montaña con visera, marca Cumbre, talla XL, color verde. Certificado de seguridad.', 633000.00, 57, 'uploads/productos/seed-cascos-010.jpg', 'Activo'),
 (@cat_Cascos, 'Casco de ruta Quimbaya Naranja talla S 28', 'Casco aerodinámico para ruta, marca Quimbaya, talla S, color naranja. Certificado de seguridad.', 292000.00, 57, 'uploads/productos/seed-cascos-011.jpg', 'Activo'),
 (@cat_Cascos, 'Casco urbano Andina Negro talla L 49', 'Casco urbano con luz trasera, marca Andina, talla L, color negro. Certificado de seguridad.', 357000.00, 40, 'uploads/productos/seed-cascos-012.jpg', 'Activo'),
 (@cat_Cascos, 'Casco integral Pacífico Negro talla S 45', 'Casco integral para enduro y descenso, marca Pacífico, talla S, color negro. Certificado de seguridad.', 1242000.00, 12, 'uploads/productos/seed-cascos-013.jpg', 'Activo'),
 (@cat_Cascos, 'Casco infantil Quimbaya Verde talla M 29', 'Casco para niños con ajuste rápido, marca Quimbaya, talla M, color verde. Certificado de seguridad.', 118000.00, 4, 'uploads/productos/seed-cascos-014.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz LED delantera Nevado Explorer 28', 'Luz recargable USB de la marca Nevado.', 122000.00, 13, 'uploads/productos/seed-accesorios-001.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz trasera Magdalena Neo 92', 'Luz trasera intermitente de la marca Magdalena.', 103000.00, 2, 'uploads/productos/seed-accesorios-002.jpg', 'Activo'),
 (@cat_Accesorios, 'Candado en U Ráfaga Lite 72', 'Candado de acero reforzado de la marca Ráfaga.', 78000.00, 7, 'uploads/productos/seed-accesorios-003.jpg', 'Activo'),
 (@cat_Accesorios, 'Guantes Halcón Classic 87', 'Guantes de ciclismo acolchados de la marca Halcón.', 110000.00, 14, 'uploads/productos/seed-accesorios-004.jpg', 'Activo'),
 (@cat_Accesorios, 'Caramañola Pacífico Pro 16', 'Botella para hidratación de la marca Pacífico.', 33000.00, 57, 'uploads/productos/seed-accesorios-005.jpg', 'Activo'),
 (@cat_Accesorios, 'Portacaramañola Ráfaga Classic 76', 'Soporte para botella de la marca Ráfaga.', 26000.00, 18, 'uploads/productos/seed-accesorios-006.jpg', 'Activo'),
 (@cat_Accesorios, 'Bomba de aire Halcón Pro 97', 'Bomba de aire portátil de la marca Halcón.', 82000.00, 41, 'uploads/productos/seed-accesorios-007.jpg', 'Activo'),
 (@cat_Accesorios, 'Ciclocomputador Orinoco Lite 10', 'Ciclocomputador GPS de la marca Orinoco.', 1492000.00, 44, 'uploads/productos/seed-accesorios-008.jpg', 'Activo'),
 (@cat_Accesorios, 'Gafas de ciclismo Orinoco Race 34', 'Gafas con protección UV de la marca Orinoco.', 321000.00, 13, 'uploads/productos/seed-accesorios-009.jpg', 'Activo'),
 (@cat_Accesorios, 'Maleta de sillín Halcón Lite 84', 'Bolso para herramientas bajo el sillín de la marca Halcón.', 65000.00, 45, 'uploads/productos/seed-accesorios-010.jpg', 'Activo'),
 (@cat_Accesorios, 'Multiherramienta Nevado Comp 67', 'Kit de herramientas plegable de la marca Nevado.', 44000.00, 23, 'uploads/productos/seed-accesorios-011.jpg', 'Activo'),
 (@cat_Accesorios, 'Jersey Orinoco Max 92', 'Camiseta técnica de ciclismo de la marca Orinoco.', 95000.00, 3, 'uploads/productos/seed-accesorios-012.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz LED delantera Tayrona Sport 90', 'Luz recargable USB de la marca Tayrona.', 82000.00, 0, 'uploads/productos/seed-accesorios-013.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz trasera Ráfaga Race 79', 'Luz trasera intermitente de la marca Ráfaga.', 57000.00, 20, 'uploads/productos/seed-accesorios-014.jpg', 'Activo'),
 (@cat_Accesorios, 'Candado en U Orinoco Neo 71', 'Candado de acero reforzado de la marca Orinoco.', 233000.00, 13, 'uploads/productos/seed-accesorios-001.jpg', 'Activo'),
 (@cat_Accesorios, 'Guantes Andina Sport 79', 'Guantes de ciclismo acolchados de la marca Andina.', 40000.00, 50, 'uploads/productos/seed-accesorios-002.jpg', 'Activo'),
 (@cat_Accesorios, 'Caramañola Orinoco Pro 43', 'Botella para hidratación de la marca Orinoco.', 33000.00, 45, 'uploads/productos/seed-accesorios-003.jpg', 'Activo'),
 (@cat_Accesorios, 'Portacaramañola Halcón Classic 25', 'Soporte para botella de la marca Halcón.', 64000.00, 2, 'uploads/productos/seed-accesorios-004.jpg', 'Activo'),
 (@cat_Accesorios, 'Bomba de aire Nevado Comp 98', 'Bomba de aire portátil de la marca Nevado.', 195000.00, 36, 'uploads/productos/seed-accesorios-005.jpg', 'Activo'),
 (@cat_Accesorios, 'Ciclocomputador Nevado Expert 15', 'Ciclocomputador GPS de la marca Nevado.', 1159000.00, 29, 'uploads/productos/seed-accesorios-006.jpg', 'Activo'),
 (@cat_Accesorios, 'Gafas de ciclismo Orinoco Pro 92', 'Gafas con protección UV de la marca Orinoco.', 347000.00, 3, 'uploads/productos/seed-accesorios-007.jpg', 'Activo'),
 (@cat_Accesorios, 'Maleta de sillín Quimbaya Max 45', 'Bolso para herramientas bajo el sillín de la marca Quimbaya.', 91000.00, 1, 'uploads/productos/seed-accesorios-008.jpg', 'Activo'),
 (@cat_Accesorios, 'Multiherramienta Andina Race 58', 'Kit de herramientas plegable de la marca Andina.', 57000.00, 24, 'uploads/productos/seed-accesorios-009.jpg', 'Activo'),
 (@cat_Accesorios, 'Jersey Halcón Classic 35', 'Camiseta técnica de ciclismo de la marca Halcón.', 99000.00, 53, 'uploads/productos/seed-accesorios-010.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz LED delantera Quimbaya Explorer 90', 'Luz recargable USB de la marca Quimbaya.', 204000.00, 11, 'uploads/productos/seed-accesorios-011.jpg', 'Inactivo'),
 (@cat_Accesorios, 'Luz trasera Cóndor Expert 40', 'Luz trasera intermitente de la marca Cóndor.', 31000.00, 23, 'uploads/productos/seed-accesorios-012.jpg', 'Activo'),
 (@cat_Accesorios, 'Candado en U Cóndor Classic 52', 'Candado de acero reforzado de la marca Cóndor.', 179000.00, 5, 'uploads/productos/seed-accesorios-013.jpg', 'Activo'),
 (@cat_Accesorios, 'Guantes Pacífico Lite 93', 'Guantes de ciclismo acolchados de la marca Pacífico.', 154000.00, 5, 'uploads/productos/seed-accesorios-014.jpg', 'Activo'),
 (@cat_Accesorios, 'Caramañola Puma Classic 35', 'Botella para hidratación de la marca Puma.', 63000.00, 24, 'uploads/productos/seed-accesorios-001.jpg', 'Activo'),
 (@cat_Accesorios, 'Portacaramañola Puma Max 60', 'Soporte para botella de la marca Puma.', 79000.00, 31, 'uploads/productos/seed-accesorios-002.jpg', 'Activo'),
 (@cat_Accesorios, 'Bomba de aire Ráfaga Max 10', 'Bomba de aire portátil de la marca Ráfaga.', 114000.00, 39, 'uploads/productos/seed-accesorios-003.jpg', 'Activo'),
 (@cat_Accesorios, 'Ciclocomputador Tayrona Elite 89', 'Ciclocomputador GPS de la marca Tayrona.', 924000.00, 0, 'uploads/productos/seed-accesorios-004.jpg', 'Activo'),
 (@cat_Accesorios, 'Gafas de ciclismo Cóndor Elite 75', 'Gafas con protección UV de la marca Cóndor.', 178000.00, 47, 'uploads/productos/seed-accesorios-005.jpg', 'Activo'),
 (@cat_Accesorios, 'Maleta de sillín Volcán Race 50', 'Bolso para herramientas bajo el sillín de la marca Volcán.', 57000.00, 3, 'uploads/productos/seed-accesorios-006.jpg', 'Activo'),
 (@cat_Accesorios, 'Multiherramienta Andina Neo 32', 'Kit de herramientas plegable de la marca Andina.', 165000.00, 10, 'uploads/productos/seed-accesorios-007.jpg', 'Activo'),
 (@cat_Accesorios, 'Jersey Ráfaga Comp 67', 'Camiseta técnica de ciclismo de la marca Ráfaga.', 221000.00, 45, 'uploads/productos/seed-accesorios-008.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz LED delantera Orinoco Neo 72', 'Luz recargable USB de la marca Orinoco.', 167000.00, 54, 'uploads/productos/seed-accesorios-009.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz trasera Tayrona Trail 55', 'Luz trasera intermitente de la marca Tayrona.', 97000.00, 17, 'uploads/productos/seed-accesorios-010.jpg', 'Activo'),
 (@cat_Accesorios, 'Candado en U Halcón Classic 65', 'Candado de acero reforzado de la marca Halcón.', 259000.00, 5, 'uploads/productos/seed-accesorios-011.jpg', 'Activo'),
 (@cat_Accesorios, 'Guantes Ráfaga Classic 64', 'Guantes de ciclismo acolchados de la marca Ráfaga.', 70000.00, 16, 'uploads/productos/seed-accesorios-012.jpg', 'Activo'),
 (@cat_Accesorios, 'Caramañola Puma Classic 78', 'Botella para hidratación de la marca Puma.', 68000.00, 4, 'uploads/productos/seed-accesorios-013.jpg', 'Activo'),
 (@cat_Accesorios, 'Portacaramañola Quimbaya Expert 86', 'Soporte para botella de la marca Quimbaya.', 87000.00, 11, 'uploads/productos/seed-accesorios-014.jpg', 'Activo'),
 (@cat_Accesorios, 'Bomba de aire Colibrí Race 30', 'Bomba de aire portátil de la marca Colibrí.', 147000.00, 5, 'uploads/productos/seed-accesorios-001.jpg', 'Activo'),
 (@cat_Accesorios, 'Ciclocomputador Sierra Nevada Trail 50', 'Ciclocomputador GPS de la marca Sierra Nevada.', 664000.00, 0, 'uploads/productos/seed-accesorios-002.jpg', 'Activo'),
 (@cat_Accesorios, 'Gafas de ciclismo Volcán Sport 36', 'Gafas con protección UV de la marca Volcán.', 170000.00, 29, 'uploads/productos/seed-accesorios-003.jpg', 'Activo'),
 (@cat_Accesorios, 'Maleta de sillín Colibrí Pro 46', 'Bolso para herramientas bajo el sillín de la marca Colibrí.', 99000.00, 23, 'uploads/productos/seed-accesorios-004.jpg', 'Activo'),
 (@cat_Accesorios, 'Multiherramienta Sierra Nevada Race 41', 'Kit de herramientas plegable de la marca Sierra Nevada.', 183000.00, 50, 'uploads/productos/seed-accesorios-005.jpg', 'Activo'),
 (@cat_Accesorios, 'Jersey Orinoco Expert 58', 'Camiseta técnica de ciclismo de la marca Orinoco.', 209000.00, 19, 'uploads/productos/seed-accesorios-006.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz LED delantera Quimbaya Expert 55', 'Luz recargable USB de la marca Quimbaya.', 45000.00, 47, 'uploads/productos/seed-accesorios-007.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz trasera Nevado Classic 70', 'Luz trasera intermitente de la marca Nevado.', 85000.00, 51, 'uploads/productos/seed-accesorios-008.jpg', 'Activo'),
 (@cat_Accesorios, 'Candado en U Pacífico Neo 82', 'Candado de acero reforzado de la marca Pacífico.', 85000.00, 37, 'uploads/productos/seed-accesorios-009.jpg', 'Activo'),
 (@cat_Accesorios, 'Guantes Cumbre Classic 18', 'Guantes de ciclismo acolchados de la marca Cumbre.', 46000.00, 24, 'uploads/productos/seed-accesorios-010.jpg', 'Activo'),
 (@cat_Accesorios, 'Caramañola Cumbre Trail 37', 'Botella para hidratación de la marca Cumbre.', 68000.00, 48, 'uploads/productos/seed-accesorios-011.jpg', 'Activo'),
 (@cat_Accesorios, 'Portacaramañola Cóndor Elite 86', 'Soporte para botella de la marca Cóndor.', 80000.00, 6, 'uploads/productos/seed-accesorios-012.jpg', 'Activo'),
 (@cat_Accesorios, 'Bomba de aire Magdalena Lite 91', 'Bomba de aire portátil de la marca Magdalena.', 73000.00, 29, 'uploads/productos/seed-accesorios-013.jpg', 'Activo'),
 (@cat_Accesorios, 'Ciclocomputador Pacífico Lite 55', 'Ciclocomputador GPS de la marca Pacífico.', 1514000.00, 54, 'uploads/productos/seed-accesorios-014.jpg', 'Activo'),
 (@cat_Accesorios, 'Gafas de ciclismo Quimbaya Expert 15', 'Gafas con protección UV de la marca Quimbaya.', 120000.00, 52, 'uploads/productos/seed-accesorios-001.jpg', 'Activo'),
 (@cat_Accesorios, 'Maleta de sillín Tayrona Sport 68', 'Bolso para herramientas bajo el sillín de la marca Tayrona.', 102000.00, 32, 'uploads/productos/seed-accesorios-002.jpg', 'Activo'),
 (@cat_Accesorios, 'Multiherramienta Quimbaya Max 66', 'Kit de herramientas plegable de la marca Quimbaya.', 184000.00, 51, 'uploads/productos/seed-accesorios-003.jpg', 'Activo'),
 (@cat_Accesorios, 'Jersey Nevado Max 48', 'Camiseta técnica de ciclismo de la marca Nevado.', 287000.00, 27, 'uploads/productos/seed-accesorios-004.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz LED delantera Sierra Nevada Classic 73', 'Luz recargable USB de la marca Sierra Nevada.', 229000.00, 52, 'uploads/productos/seed-accesorios-005.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz trasera Magdalena Lite 83', 'Luz trasera intermitente de la marca Magdalena.', 35000.00, 25, 'uploads/productos/seed-accesorios-006.jpg', 'Activo'),
 (@cat_Accesorios, 'Candado en U Colibrí Race 80', 'Candado de acero reforzado de la marca Colibrí.', 219000.00, 50, 'uploads/productos/seed-accesorios-007.jpg', 'Activo'),
 (@cat_Accesorios, 'Guantes Magdalena Comp 38', 'Guantes de ciclismo acolchados de la marca Magdalena.', 153000.00, 41, 'uploads/productos/seed-accesorios-008.jpg', 'Activo'),
 (@cat_Accesorios, 'Caramañola Orinoco Classic 84', 'Botella para hidratación de la marca Orinoco.', 22000.00, 42, 'uploads/productos/seed-accesorios-009.jpg', 'Activo'),
 (@cat_Accesorios, 'Portacaramañola Cumbre Trail 96', 'Soporte para botella de la marca Cumbre.', 63000.00, 13, 'uploads/productos/seed-accesorios-010.jpg', 'Activo'),
 (@cat_Accesorios, 'Bomba de aire Colibrí Pro 74', 'Bomba de aire portátil de la marca Colibrí.', 168000.00, 50, 'uploads/productos/seed-accesorios-011.jpg', 'Activo'),
 (@cat_Accesorios, 'Ciclocomputador Orinoco Classic 25', 'Ciclocomputador GPS de la marca Orinoco.', 1228000.00, 18, 'uploads/productos/seed-accesorios-012.jpg', 'Activo'),
 (@cat_Accesorios, 'Gafas de ciclismo Colibrí Expert 92', 'Gafas con protección UV de la marca Colibrí.', 126000.00, 53, 'uploads/productos/seed-accesorios-013.jpg', 'Activo'),
 (@cat_Accesorios, 'Maleta de sillín Sierra Nevada Pro 56', 'Bolso para herramientas bajo el sillín de la marca Sierra Nevada.', 118000.00, 50, 'uploads/productos/seed-accesorios-014.jpg', 'Activo'),
 (@cat_Accesorios, 'Multiherramienta Nevado Classic 47', 'Kit de herramientas plegable de la marca Nevado.', 157000.00, 0, 'uploads/productos/seed-accesorios-001.jpg', 'Activo'),
 (@cat_Accesorios, 'Jersey Sierra Nevada Comp 84', 'Camiseta técnica de ciclismo de la marca Sierra Nevada.', 166000.00, 0, 'uploads/productos/seed-accesorios-002.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz LED delantera Halcón Sport 64', 'Luz recargable USB de la marca Halcón.', 221000.00, 19, 'uploads/productos/seed-accesorios-003.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz trasera Halcón Expert 72', 'Luz trasera intermitente de la marca Halcón.', 103000.00, 20, 'uploads/productos/seed-accesorios-004.jpg', 'Activo'),
 (@cat_Accesorios, 'Candado en U Pacífico Explorer 80', 'Candado de acero reforzado de la marca Pacífico.', 110000.00, 17, 'uploads/productos/seed-accesorios-005.jpg', 'Activo'),
 (@cat_Accesorios, 'Guantes Tayrona Comp 10', 'Guantes de ciclismo acolchados de la marca Tayrona.', 149000.00, 41, 'uploads/productos/seed-accesorios-006.jpg', 'Activo'),
 (@cat_Accesorios, 'Caramañola Pacífico Expert 71', 'Botella para hidratación de la marca Pacífico.', 44000.00, 18, 'uploads/productos/seed-accesorios-007.jpg', 'Activo'),
 (@cat_Accesorios, 'Portacaramañola Pacífico Comp 54', 'Soporte para botella de la marca Pacífico.', 89000.00, 54, 'uploads/productos/seed-accesorios-008.jpg', 'Activo'),
 (@cat_Accesorios, 'Bomba de aire Puma Lite 67', 'Bomba de aire portátil de la marca Puma.', 67000.00, 0, 'uploads/productos/seed-accesorios-009.jpg', 'Activo'),
 (@cat_Accesorios, 'Ciclocomputador Pacífico Elite 71', 'Ciclocomputador GPS de la marca Pacífico.', 1323000.00, 37, 'uploads/productos/seed-accesorios-010.jpg', 'Activo'),
 (@cat_Accesorios, 'Gafas de ciclismo Colibrí Classic 59', 'Gafas con protección UV de la marca Colibrí.', 251000.00, 5, 'uploads/productos/seed-accesorios-011.jpg', 'Activo'),
 (@cat_Accesorios, 'Maleta de sillín Magdalena Neo 32', 'Bolso para herramientas bajo el sillín de la marca Magdalena.', 107000.00, 48, 'uploads/productos/seed-accesorios-012.jpg', 'Activo'),
 (@cat_Accesorios, 'Multiherramienta Colibrí Expert 84', 'Kit de herramientas plegable de la marca Colibrí.', 120000.00, 0, 'uploads/productos/seed-accesorios-013.jpg', 'Activo'),
 (@cat_Accesorios, 'Jersey Pacífico Classic 53', 'Camiseta técnica de ciclismo de la marca Pacífico.', 203000.00, 47, 'uploads/productos/seed-accesorios-014.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz LED delantera Cumbre Explorer 35', 'Luz recargable USB de la marca Cumbre.', 112000.00, 22, 'uploads/productos/seed-accesorios-001.jpg', 'Activo'),
 (@cat_Accesorios, 'Luz trasera Pacífico Elite 16', 'Luz trasera intermitente de la marca Pacífico.', 91000.00, 32, 'uploads/productos/seed-accesorios-002.jpg', 'Activo'),
 (@cat_Accesorios, 'Candado en U Tayrona Max 74', 'Candado de acero reforzado de la marca Tayrona.', 165000.00, 29, 'uploads/productos/seed-accesorios-003.jpg', 'Activo'),
 (@cat_Accesorios, 'Guantes Nevado Race 38', 'Guantes de ciclismo acolchados de la marca Nevado.', 97000.00, 48, 'uploads/productos/seed-accesorios-004.jpg', 'Activo'),
 (@cat_Accesorios, 'Caramañola Volcán Explorer 20', 'Botella para hidratación de la marca Volcán.', 21000.00, 0, 'uploads/productos/seed-accesorios-005.jpg', 'Activo'),
 (@cat_Accesorios, 'Portacaramañola Halcón Sport 12', 'Soporte para botella de la marca Halcón.', 72000.00, 27, 'uploads/productos/seed-accesorios-006.jpg', 'Activo')
ON DUPLICATE KEY UPDATE nombre_producto = nombre_producto;

-- 4) Clientes
SET @preg_0 := (SELECT id_pregunta FROM pregunta_seguridad ORDER BY id_pregunta LIMIT 1 OFFSET 0);
SET @preg_1 := (SELECT id_pregunta FROM pregunta_seguridad ORDER BY id_pregunta LIMIT 1 OFFSET 1);
SET @preg_2 := (SELECT id_pregunta FROM pregunta_seguridad ORDER BY id_pregunta LIMIT 1 OFFSET 2);
SET @preg_3 := (SELECT id_pregunta FROM pregunta_seguridad ORDER BY id_pregunta LIMIT 1 OFFSET 3);
SET @preg_4 := (SELECT id_pregunta FROM pregunta_seguridad ORDER BY id_pregunta LIMIT 1 OFFSET 4);
SET @preg_1 := COALESCE(@preg_1, @preg_0), @preg_2 := COALESCE(@preg_2, @preg_0), @preg_3 := COALESCE(@preg_3, @preg_0), @preg_4 := COALESCE(@preg_4, @preg_0);
INSERT INTO usuario (id_pregunta, nombre_usuario, correo_usuario, password_usuario, respuesta_usuario, estado_usuario, rol_usuario) VALUES
 (@preg_0, 'Natalia Ortiz Ospina', 'cliente001@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_0, 'Sara López García', 'cliente002@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Esteban Martínez López', 'cliente003@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Andrés López Restrepo', 'cliente004@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Felipe Ospina López', 'cliente005@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_0, 'Mariana Rojas Ortiz', 'cliente006@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Natalia Castro Rojas', 'cliente007@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_0, 'Gabriela Vargas Rodríguez', 'cliente008@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Laura Ramírez Vargas', 'cliente009@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Sofía Ortiz Ramírez', 'cliente010@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Inactivo', 'Cliente'),
 (@preg_2, 'Paula Hernández López', 'cliente011@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Laura Castro Gómez', 'cliente012@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Laura Rojas Hernández', 'cliente013@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Paula García Ospina', 'cliente014@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Ana Ortiz Jiménez', 'cliente015@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Sofía Ospina Moreno', 'cliente016@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Gabriela Moreno Moreno', 'cliente017@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Julián Valencia Jiménez', 'cliente018@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_0, 'Juliana Ortiz Restrepo', 'cliente019@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Paula García Valencia', 'cliente020@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Inactivo', 'Cliente'),
 (@preg_2, 'Paula Vargas Torres', 'cliente021@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Santiago Hernández Muñoz', 'cliente022@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Santiago Restrepo Martínez', 'cliente023@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Sara Martínez Ospina', 'cliente024@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Mariana Rodríguez Ramírez', 'cliente025@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Manuela Cárdenas Restrepo', 'cliente026@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Nicolás Rojas Castro', 'cliente027@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Manuela Caicedo López', 'cliente028@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Paula Ramírez Ortiz', 'cliente029@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Camila Rodríguez Cárdenas', 'cliente030@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Inactivo', 'Cliente'),
 (@preg_2, 'Paula Valencia Ospina', 'cliente031@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Santiago Torres Ortiz', 'cliente032@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Diego Rojas Caicedo', 'cliente033@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_0, 'Carolina Ospina Hernández', 'cliente034@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'David Hernández Valencia', 'cliente035@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Natalia Castro Gómez', 'cliente036@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Daniela Ortiz Gómez', 'cliente037@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Sebastián Vargas Gómez', 'cliente038@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Andrés Moreno Caicedo', 'cliente039@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Santiago Torres Restrepo', 'cliente040@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Inactivo', 'Cliente'),
 (@preg_2, 'Luis Caicedo López', 'cliente041@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Carolina Ramírez Rodríguez', 'cliente042@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Miguel Restrepo López', 'cliente043@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Sara Caicedo García', 'cliente044@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Miguel Ramírez Rodríguez', 'cliente045@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'David Castro Hernández', 'cliente046@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Laura Martínez Moreno', 'cliente047@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Isabella Valencia Hernández', 'cliente048@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Ana Muñoz Valencia', 'cliente049@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Andrés Valencia Restrepo', 'cliente050@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Inactivo', 'Cliente'),
 (@preg_4, 'Ana Rojas Torres', 'cliente051@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Isabella Valencia López', 'cliente052@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Isabella Rodríguez Vargas', 'cliente053@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Carlos Moreno Torres', 'cliente054@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'David Gómez Moreno', 'cliente055@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Nicolás Jiménez Martínez', 'cliente056@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Sebastián Jiménez Hernández', 'cliente057@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Manuela Torres Rodríguez', 'cliente058@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Luis Caicedo Ortiz', 'cliente059@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_0, 'Camila Cárdenas Hernández', 'cliente060@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Inactivo', 'Cliente'),
 (@preg_2, 'Carolina Martínez Muñoz', 'cliente061@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Santiago García Gómez', 'cliente062@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Esteban Moreno Martínez', 'cliente063@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Manuela Cárdenas Torres', 'cliente064@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Isabella Gómez García', 'cliente065@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_0, 'Andrés Martínez Martínez', 'cliente066@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Juan Martínez Moreno', 'cliente067@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Gabriela García Ramírez', 'cliente068@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Valentina Restrepo Valencia', 'cliente069@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Mariana Cárdenas Valencia', 'cliente070@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Inactivo', 'Cliente'),
 (@preg_3, 'Paula Martínez Ospina', 'cliente071@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Julián Cárdenas Ramírez', 'cliente072@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Juliana Vargas Castro', 'cliente073@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Gabriela Valencia Martínez', 'cliente074@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Sofía Moreno Hernández', 'cliente075@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Laura Moreno Cárdenas', 'cliente076@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Valentina Torres Hernández', 'cliente077@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Andrés Muñoz García', 'cliente078@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Mateo Ospina Moreno', 'cliente079@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Paula Restrepo Ramírez', 'cliente080@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Inactivo', 'Cliente'),
 (@preg_0, 'Alejandro Caicedo Rodríguez', 'cliente081@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Julián Cárdenas Valencia', 'cliente082@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Ana Hernández Rojas', 'cliente083@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Santiago Vargas Gómez', 'cliente084@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Sofía Torres Caicedo', 'cliente085@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Valentina Rodríguez Rodríguez', 'cliente086@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Julián Rojas Ramírez', 'cliente087@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Sofía Hernández Martínez', 'cliente088@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Julián Ortiz Moreno', 'cliente089@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Carlos Rodríguez Martínez', 'cliente090@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Inactivo', 'Cliente'),
 (@preg_0, 'Juliana Caicedo Ortiz', 'cliente091@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Mariana Castro Gómez', 'cliente092@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Juan Ortiz Cárdenas', 'cliente093@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'David Torres Caicedo', 'cliente094@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_2, 'Ana Cárdenas Vargas', 'cliente095@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Carolina Martínez Ramírez', 'cliente096@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Luis García López', 'cliente097@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_1, 'Sofía Caicedo Restrepo', 'cliente098@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_4, 'Nicolás Torres Ospina', 'cliente099@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Activo', 'Cliente'),
 (@preg_3, 'Paula Ramírez Ospina', 'cliente100@bikestore.test', '$2b$10$VbLGccwsaPsdGbIq1O4dG.NYlWFX4tJuijhZsIwhiCDLNNWSaYE6i', '$2b$10$.VCsjgky./Gcu.JIm3gqBedcEwtdMIj70ksR8pGeF/duUUHI525Fi', 'Inactivo', 'Cliente')
ON DUPLICATE KEY UPDATE correo_usuario = correo_usuario;

-- 5) Carritos activos (sin pedido) con 1 a 10 productos
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente001@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Gravel Puma Lite F350 R650b' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco infantil Volcán Rojo talla S 20' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente002@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Disco de freno Pacífico 160 mm 89' AS nom, 2 AS cant
  UNION ALL SELECT 'Llanta Cóndor rodada 29 92' AS nom, 1 AS cant
  UNION ALL SELECT 'Eléctrica Volcán Expert H291 R28' AS nom, 1 AS cant
  UNION ALL SELECT 'Fixie Puma Race M212 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Eléctrica Colibrí Pro L288 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'Pastillas de freno Ráfaga orgánicas 37' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente003@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco de ruta Magdalena Gris talla XL 92' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco MTB Magdalena Blanco talla XL 42' AS nom, 3 AS cant
  UNION ALL SELECT 'Touring Pacífico Lite R731 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Portacaramañola Puma Max 60' AS nom, 1 AS cant
  UNION ALL SELECT 'MTB Cóndor Classic L138 R29' AS nom, 1 AS cant
  UNION ALL SELECT 'Cámara Colibrí válvula presta 48' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente004@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Touring Andina Classic Q295 R26' AS nom, 3 AS cant
  UNION ALL SELECT 'Llanta Tayrona rodada 27.5 55' AS nom, 3 AS cant
  UNION ALL SELECT 'Urbana Pacífico Elite G619 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'Infantil Volcán Comp O998 R12' AS nom, 3 AS cant
  UNION ALL SELECT 'BMX Magdalena Neo M259 R20' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente005@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Fixie Cóndor Trail O600 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Portacaramañola Halcón Classic 25' AS nom, 1 AS cant
  UNION ALL SELECT 'Infantil Cumbre Neo N686 R12' AS nom, 1 AS cant
  UNION ALL SELECT 'Urbana Sierra Nevada Neo P408 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Urbana Sierra Nevada Elite X792 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Eléctrica Ráfaga Max U202 R26' AS nom, 3 AS cant
  UNION ALL SELECT 'Ruta Volcán Comp Y846 R700c' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente006@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Plegable Orinoco Classic V952 R16' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Halcón Max W884 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'Fixie Quimbaya Race F898 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Orinoco Comp T588 R16' AS nom, 3 AS cant
  UNION ALL SELECT 'Fixie Magdalena Elite Z817 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Ruta Nevado Neo J931 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Urbana Ráfaga Neo I189 R26' AS nom, 3 AS cant
  UNION ALL SELECT 'MTB Magdalena Neo G338 R29' AS nom, 1 AS cant
  UNION ALL SELECT 'Infantil Volcán Elite M221 R24' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente007@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Eléctrica Andina Race U664 R26' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente008@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Gravel Colibrí Sport V730 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Fixie Pacífico Comp C688 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Pacífico Sport A232 R26' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente009@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Plegable Cóndor Classic R750 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'Urbana Andina Comp H780 R28' AS nom, 1 AS cant
  UNION ALL SELECT 'Urbana Colibrí Explorer B790 R26' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Andina Lite T661 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco urbano Cumbre Verde talla M 37' AS nom, 3 AS cant
  UNION ALL SELECT 'Sillín Ráfaga de ruta 11' AS nom, 1 AS cant
  UNION ALL SELECT 'Desviador trasero Sierra Nevada 11 velocidades 34' AS nom, 3 AS cant
  UNION ALL SELECT 'Infantil Volcán Elite Z325 R16' AS nom, 2 AS cant
  UNION ALL SELECT 'Gravel Sierra Nevada Explorer X775 R650b' AS nom, 1 AS cant
  UNION ALL SELECT 'Eléctrica Cumbre Explorer D370 R27.5' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente010@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Infantil Cumbre Neo N686 R12' AS nom, 1 AS cant
  UNION ALL SELECT 'BMX Tayrona Neo D725 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco infantil Volcán Rojo talla S 20' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco urbano Tayrona Blanco talla XL 12' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Quimbaya Elite Y443 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Urbana Andina Elite M265 R28' AS nom, 3 AS cant
  UNION ALL SELECT 'Urbana Magdalena Race W517 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Andina Expert W504 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco urbano Orinoco Blanco talla M 84' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente011@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ruta Colibrí Neo A443 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Urbana Ráfaga Neo I189 R26' AS nom, 3 AS cant
  UNION ALL SELECT 'Tija de sillín Ráfaga 31.6 mm 48' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco integral Ráfaga Amarillo talla XL 16' AS nom, 3 AS cant
  UNION ALL SELECT 'Gravel Nevado Neo N966 R650b' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco integral Tayrona Rojo talla L 24' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Quimbaya Trail Z104 R650b' AS nom, 3 AS cant
  UNION ALL SELECT 'Pedales Andina automáticos SPD 55' AS nom, 3 AS cant
  UNION ALL SELECT 'Infantil Magdalena Pro U547 R24' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente012@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'BMX Puma Elite Z151 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'MTB Volcán Sport W871 R29' AS nom, 1 AS cant
  UNION ALL SELECT 'Candado en U Cóndor Classic 52' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Cóndor Explorer K219 R16' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Halcón Sport O803 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Tija de sillín Sierra Nevada 31.6 mm 14' AS nom, 1 AS cant
  UNION ALL SELECT 'Pedales Quimbaya de plataforma 42' AS nom, 2 AS cant
  UNION ALL SELECT 'BMX Volcán Max M495 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'Eléctrica Pacífico Max H197 R26' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco urbano Volcán Azul talla M 72' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente013@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco infantil Cumbre Amarillo talla L 88' AS nom, 3 AS cant
  UNION ALL SELECT 'MTB Colibrí Race P297 R27.5' AS nom, 3 AS cant
  UNION ALL SELECT 'Cassette Orinoco 11-28T 56' AS nom, 2 AS cant
  UNION ALL SELECT 'Multiherramienta Andina Neo 32' AS nom, 2 AS cant
  UNION ALL SELECT 'Plato Puma 32T 68' AS nom, 2 AS cant
  UNION ALL SELECT 'Fixie Cóndor Trail R329 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Tayrona Max I604 R26' AS nom, 2 AS cant
  UNION ALL SELECT 'Fixie Orinoco Comp Y605 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Desviador trasero Orinoco 11 velocidades 21' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente014@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco de ruta Ráfaga Rojo talla S 96' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Tayrona Elite D577 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Touring Tayrona Max I604 R26' AS nom, 3 AS cant
  UNION ALL SELECT 'Plegable Pacífico Neo K554 R16' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente015@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ruta Nevado Comp L864 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco infantil Pacífico Blanco talla XL 53' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Cumbre Lite U228 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Cumbre Pro H544 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Plegable Cóndor Classic R750 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'MTB Andina Sport N505 R29' AS nom, 3 AS cant
  UNION ALL SELECT 'Rin Cumbre 29 pulgadas 84' AS nom, 1 AS cant
  UNION ALL SELECT 'Manubrio Colibrí riser 780 mm 60' AS nom, 1 AS cant
  UNION ALL SELECT 'Sillín Tayrona de gel 80' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente016@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Fixie Cóndor Trail O600 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco integral Pacífico Naranja talla XL 33' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Volcán Comp Y846 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Plegable Halcón Max W884 R20' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente017@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'BMX Sierra Nevada Comp M904 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'Manubrio Magdalena plano 760 mm 57' AS nom, 1 AS cant
  UNION ALL SELECT 'Eléctrica Ráfaga Trail J951 R27.5' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente018@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'BMX Colibrí Classic C511 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Guantes Tayrona Comp 10' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco integral Pacífico Naranja talla XL 33' AS nom, 1 AS cant
  UNION ALL SELECT 'BMX Colibrí Race S886 R20' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente019@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'BMX Tayrona Pro U126 R20' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente020@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Caramañola Pacífico Pro 16' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Sierra Nevada Pro P616 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Fixie Pacífico Comp C688 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Infantil Orinoco Sport P262 R24' AS nom, 1 AS cant
  UNION ALL SELECT 'Urbana Ráfaga Race G585 R28' AS nom, 3 AS cant
  UNION ALL SELECT 'Multiherramienta Sierra Nevada Race 41' AS nom, 3 AS cant
  UNION ALL SELECT 'Eléctrica Pacífico Classic Y976 R28' AS nom, 2 AS cant
  UNION ALL SELECT 'Infantil Colibrí Elite N243 R16' AS nom, 3 AS cant
  UNION ALL SELECT 'Jersey Halcón Classic 35' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente021@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Gravel Tayrona Classic B271 R650b' AS nom, 2 AS cant
  UNION ALL SELECT 'Infantil Colibrí Elite N243 R16' AS nom, 2 AS cant
  UNION ALL SELECT 'BMX Colibrí Expert R660 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Puma Race A329 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Disco de freno Quimbaya 180 mm 78' AS nom, 2 AS cant
  UNION ALL SELECT 'Urbana Pacífico Trail S420 R28' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente022@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ruta Nevado Classic K688 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Caramañola Orinoco Classic 84' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente023@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ruta Magdalena Explorer I617 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Eléctrica Volcán Expert X151 R27.5' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Nevado Max P750 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Plegable Quimbaya Elite T460 R16' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Nevado Neo C510 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Bomba de aire Ráfaga Max 10' AS nom, 3 AS cant
  UNION ALL SELECT 'MTB Andina Max Q809 R29' AS nom, 1 AS cant
  UNION ALL SELECT 'Fixie Quimbaya Race F898 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Gravel Sierra Nevada Explorer X775 R650b' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente024@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Touring Orinoco Sport I104 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Cassette Tayrona 10-51T 41' AS nom, 3 AS cant
  UNION ALL SELECT 'Gravel Quimbaya Elite Y443 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Pedales Quimbaya de plataforma 96' AS nom, 3 AS cant
  UNION ALL SELECT 'Plegable Puma Lite H887 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'Jersey Halcón Classic 35' AS nom, 2 AS cant
  UNION ALL SELECT 'Gravel Ráfaga Max W572 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Gravel Halcón Comp V123 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'BMX Halcón Pro P614 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Ráfaga Pro C387 R650b' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente025@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco de ruta Ráfaga Rojo talla S 96' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente026@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Eléctrica Magdalena Max G477 R26' AS nom, 3 AS cant
  UNION ALL SELECT 'Infantil Colibrí Elite N243 R16' AS nom, 3 AS cant
  UNION ALL SELECT 'Infantil Nevado Max Q572 R24' AS nom, 2 AS cant
  UNION ALL SELECT 'MTB Pacífico Elite B139 R27.5' AS nom, 2 AS cant
  UNION ALL SELECT 'Infantil Colibrí Comp P845 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'Eléctrica Cóndor Lite T477 R26' AS nom, 2 AS cant
  UNION ALL SELECT 'BMX Halcón Pro N660 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Fixie Magdalena Comp A490 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco MTB Magdalena Naranja talla S 17' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente027@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Eléctrica Magdalena Trail H740 R28' AS nom, 1 AS cant
  UNION ALL SELECT 'MTB Cumbre Lite D524 R27.5' AS nom, 2 AS cant
  UNION ALL SELECT 'Infantil Magdalena Neo T916 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'Jersey Nevado Max 48' AS nom, 2 AS cant
  UNION ALL SELECT 'MTB Andina Explorer X746 R27.5' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente028@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Fixie Cóndor Trail O600 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Nevado Neo J931 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco urbano Tayrona Verde talla M 75' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente029@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco urbano Tayrona Naranja talla S 98' AS nom, 3 AS cant
  UNION ALL SELECT 'MTB Colibrí Explorer N526 R29' AS nom, 3 AS cant
  UNION ALL SELECT 'Eléctrica Halcón Classic T793 R27.5' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente030@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Fixie Ráfaga Classic V991 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Puma Lite R272 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Andina Pro L260 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco de ruta Colibrí Negro talla M 64' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Orinoco Pro M138 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Volcán Max C272 R650b' AS nom, 2 AS cant
  UNION ALL SELECT 'Cadena Ráfaga 12 velocidades 52' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Puma Sport S749 R20' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente031@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco urbano Tayrona Blanco talla XL 12' AS nom, 3 AS cant
  UNION ALL SELECT 'MTB Colibrí Neo M478 R29' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Tayrona Expert W131 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'Gafas de ciclismo Orinoco Race 34' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco MTB Halcón Gris talla L 88' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente032@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco MTB Sierra Nevada Gris talla M 50' AS nom, 1 AS cant
  UNION ALL SELECT 'Caramañola Cumbre Trail 37' AS nom, 3 AS cant
  UNION ALL SELECT 'MTB Andina Max N185 R29' AS nom, 2 AS cant
  UNION ALL SELECT 'Touring Andina Max E100 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Touring Quimbaya Lite Q773 R700c' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente033@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ruta Sierra Nevada Lite X886 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Llanta Ráfaga rodada 29 14' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente034@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Luz LED delantera Sierra Nevada Classic 73' AS nom, 3 AS cant
  UNION ALL SELECT 'Urbana Orinoco Max C677 R28' AS nom, 2 AS cant
  UNION ALL SELECT 'Desviador trasero Ráfaga 12 velocidades 18' AS nom, 1 AS cant
  UNION ALL SELECT 'Caramañola Pacífico Expert 71' AS nom, 2 AS cant
  UNION ALL SELECT 'Manubrio Cumbre drop 420 mm 49' AS nom, 3 AS cant
  UNION ALL SELECT 'Infantil Colibrí Expert R650 R24' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente035@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Caramañola Pacífico Expert 71' AS nom, 1 AS cant
  UNION ALL SELECT 'Fixie Cóndor Comp V523 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Luz trasera Magdalena Neo 92' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente036@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Urbana Sierra Nevada Elite X792 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Luz LED delantera Orinoco Neo 72' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Andina Comp M271 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Eléctrica Tayrona Comp G692 R28' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Cóndor Max Z606 R650b' AS nom, 3 AS cant
  UNION ALL SELECT 'Touring Puma Lite R272 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Orinoco Pro D544 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Tija de sillín Colibrí 31.6 mm 94' AS nom, 1 AS cant
  UNION ALL SELECT 'BMX Puma Sport T521 R20' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente037@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Plegable Orinoco Pro S920 R16' AS nom, 1 AS cant
  UNION ALL SELECT 'Urbana Halcón Sport X882 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco MTB Pacífico Blanco talla XL 14' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco urbano Tayrona Blanco talla XL 12' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Orinoco Sport L105 R700c' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente038@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ruta Colibrí Pro L823 R700c' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente039@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Fixie Quimbaya Max C340 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Pastillas de freno Ráfaga orgánicas 13' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente040@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Desviador trasero Ráfaga 12 velocidades 18' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente041@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco de ruta Orinoco Verde talla L 90' AS nom, 2 AS cant
  UNION ALL SELECT 'Bomba de aire Magdalena Lite 91' AS nom, 3 AS cant
  UNION ALL SELECT 'Llanta Ráfaga 700x25c 78' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente042@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Fixie Nevado Explorer O477 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Eléctrica Andina Classic T803 R27.5' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Nevado Comp L864 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'MTB Colibrí Race P297 R27.5' AS nom, 3 AS cant
  UNION ALL SELECT 'Infantil Volcán Lite K611 R12' AS nom, 2 AS cant
  UNION ALL SELECT 'Fixie Puma Neo U861 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Caramañola Pacífico Expert 71' AS nom, 1 AS cant
  UNION ALL SELECT 'MTB Andina Max Y799 R29' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco MTB Magdalena Blanco talla XL 42' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente043@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Urbana Quimbaya Sport N112 R28' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco urbano Cóndor Gris talla S 69' AS nom, 3 AS cant
  UNION ALL SELECT 'Infantil Puma Pro S122 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Maleta de sillín Colibrí Pro 46' AS nom, 1 AS cant
  UNION ALL SELECT 'Urbana Tayrona Sport Y311 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'BMX Quimbaya Neo I781 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'Ruta Nevado Neo J931 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco urbano Cumbre Verde talla M 37' AS nom, 3 AS cant
  UNION ALL SELECT 'Cámara Puma válvula schrader 40' AS nom, 3 AS cant
  UNION ALL SELECT 'Urbana Colibrí Trail Q195 R700c' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente044@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Eléctrica Andina Classic T803 R27.5' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente045@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Eléctrica Orinoco Explorer H811 R28' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Nevado Neo C510 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Plato Magdalena 34T 25' AS nom, 3 AS cant
  UNION ALL SELECT 'Eléctrica Sierra Nevada Explorer A382 R28' AS nom, 1 AS cant
  UNION ALL SELECT 'Rin Nevado 700c 20' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente046@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Caramañola Orinoco Pro 43' AS nom, 3 AS cant
  UNION ALL SELECT 'BMX Halcón Comp F984 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco urbano Tayrona Naranja talla S 98' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Ráfaga Race X286 R650b' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Tayrona Pro Y883 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Eléctrica Cóndor Lite T477 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Nevado Comp L864 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Urbana Quimbaya Race T900 R26' AS nom, 3 AS cant
  UNION ALL SELECT 'Fixie Andina Expert S586 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Nevado Max P750 R700c' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente047@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ruta Pacífico Trail Z470 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Cámara Quimbaya válvula schrader 24' AS nom, 1 AS cant
  UNION ALL SELECT 'Fixie Puma Comp F993 R700c' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente048@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Cadena Quimbaya 12 velocidades 90' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Puma Explorer V487 R26' AS nom, 2 AS cant
  UNION ALL SELECT 'Bomba de aire Magdalena Lite 91' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente049@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Infantil Volcán Explorer Q346 R16' AS nom, 2 AS cant
  UNION ALL SELECT 'Caramañola Orinoco Pro 43' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Pacífico Trail Z470 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Eléctrica Puma Neo E891 R26' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco MTB Tayrona Negro talla L 45' AS nom, 2 AS cant
  UNION ALL SELECT 'Pastillas de freno Ráfaga orgánicas 13' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente050@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Touring Nevado Race R922 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'MTB Orinoco Expert A606 R29' AS nom, 1 AS cant
  UNION ALL SELECT 'Cadena Cóndor 8 velocidades 32' AS nom, 2 AS cant
  UNION ALL SELECT 'Desviador trasero Ráfaga 12 velocidades 70' AS nom, 3 AS cant
  UNION ALL SELECT 'Touring Quimbaya Classic G487 R26' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente051@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Desviador trasero Magdalena 11 velocidades 99' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco infantil Andina Rojo talla M 84' AS nom, 2 AS cant
  UNION ALL SELECT 'Tija de sillín Andina telescópica 150 mm 18' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente052@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Urbana Pacífico Lite Y316 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Fixie Volcán Classic L785 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'BMX Ráfaga Explorer M798 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Puma Max G760 R16' AS nom, 2 AS cant
  UNION ALL SELECT 'MTB Andina Sport N505 R29' AS nom, 3 AS cant
  UNION ALL SELECT 'Fixie Cóndor Expert A197 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Tija de sillín Andina telescópica 150 mm 18' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente053@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco integral Cóndor Verde talla S 59' AS nom, 3 AS cant
  UNION ALL SELECT 'BMX Cumbre Max H927 R20' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente054@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Caramañola Pacífico Expert 71' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Ráfaga Max Q471 R26' AS nom, 3 AS cant
  UNION ALL SELECT 'Plegable Quimbaya Comp Q743 R16' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Tayrona Trail J791 R700c' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente055@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Gafas de ciclismo Volcán Sport 36' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Quimbaya Lite V743 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco urbano Magdalena Amarillo talla S 64' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente056@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Plato Quimbaya 36T 50' AS nom, 3 AS cant
  UNION ALL SELECT 'Cassette Orinoco 11-42T 78' AS nom, 3 AS cant
  UNION ALL SELECT 'Plegable Ráfaga Expert N771 R16' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco integral Quimbaya Blanco talla S 15' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Puma Elite E309 R16' AS nom, 2 AS cant
  UNION ALL SELECT 'BMX Volcán Elite B509 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'Infantil Puma Lite V482 R24' AS nom, 3 AS cant
  UNION ALL SELECT 'Touring Orinoco Sport I104 R700c' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente057@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Pedales Quimbaya de plataforma 96' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Colibrí Race F922 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'Llanta Ráfaga rodada 29 14' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco de ruta Magdalena Gris talla XL 92' AS nom, 1 AS cant
  UNION ALL SELECT 'Urbana Andina Race G858 R28' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente058@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Manubrio Orinoco riser 780 mm 49' AS nom, 2 AS cant
  UNION ALL SELECT 'Cadena Quimbaya 12 velocidades 90' AS nom, 3 AS cant
  UNION ALL SELECT 'Touring Colibrí Race F922 R26' AS nom, 2 AS cant
  UNION ALL SELECT 'Luz trasera Magdalena Neo 92' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Cóndor Classic B953 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'BMX Andina Comp O686 R20' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente059@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'BMX Magdalena Neo M259 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Tayrona Race C312 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'MTB Nevado Comp D311 R29' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente060@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Plegable Quimbaya Sport Y746 R16' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco integral Andina Rojo talla S 89' AS nom, 2 AS cant
  UNION ALL SELECT 'BMX Colibrí Explorer H735 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'BMX Magdalena Neo Y680 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'Plegable Ráfaga Expert Y286 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'Infantil Sierra Nevada Lite A757 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'Eléctrica Pacífico Explorer H323 R26' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente061@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'MTB Andina Max Y799 R29' AS nom, 3 AS cant
  UNION ALL SELECT 'Plegable Andina Lite T661 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Plato Cumbre 36T 19' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente062@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Desviador trasero Ráfaga 12 velocidades 70' AS nom, 3 AS cant
  UNION ALL SELECT 'Gravel Puma Comp M731 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'BMX Tayrona Neo D725 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Plegable Andina Classic N339 R16' AS nom, 2 AS cant
  UNION ALL SELECT 'Urbana Cumbre Elite V932 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'Fixie Cóndor Expert A197 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'MTB Tayrona Elite R946 R29' AS nom, 1 AS cant
  UNION ALL SELECT 'Infantil Nevado Max Q572 R24' AS nom, 1 AS cant
  UNION ALL SELECT 'Plato Magdalena 34T 25' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente063@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Infantil Colibrí Elite N243 R16' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco urbano Cóndor Gris talla S 69' AS nom, 2 AS cant
  UNION ALL SELECT 'Eléctrica Cóndor Elite E270 R26' AS nom, 2 AS cant
  UNION ALL SELECT 'Eléctrica Volcán Comp M153 R28' AS nom, 2 AS cant
  UNION ALL SELECT 'Caramañola Cumbre Trail 37' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco urbano Magdalena Amarillo talla S 64' AS nom, 2 AS cant
  UNION ALL SELECT 'Gravel Cumbre Sport G947 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Urbana Cóndor Sport Y273 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Ciclocomputador Orinoco Classic 25' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente064@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Fixie Cóndor Comp V523 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Gravel Tayrona Sport J552 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Ruta Magdalena Explorer I617 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Pacífico Lite G975 R16' AS nom, 2 AS cant
  UNION ALL SELECT 'Urbana Quimbaya Trail O744 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco urbano Quimbaya Gris talla S 38' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Colibrí Explorer C729 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Cassette Cóndor 10-51T 62' AS nom, 2 AS cant
  UNION ALL SELECT 'Touring Orinoco Sport I104 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco infantil Magdalena Amarillo talla L 74' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente065@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco urbano Volcán Azul talla M 72' AS nom, 2 AS cant
  UNION ALL SELECT 'Fixie Puma Race M212 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Jersey Orinoco Expert 58' AS nom, 3 AS cant
  UNION ALL SELECT 'Gravel Orinoco Expert U476 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Urbana Quimbaya Expert P728 R28' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente066@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Candado en U Ráfaga Lite 72' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Orinoco Classic V952 R16' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Cumbre Expert C360 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Bomba de aire Colibrí Race 30' AS nom, 1 AS cant
  UNION ALL SELECT 'Plato Orinoco 34T 97' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Magdalena Sport B949 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Plegable Nevado Expert N340 R16' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente067@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Infantil Colibrí Comp P845 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'Plato Magdalena 34T 25' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Ráfaga Trail D979 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'Cadena Pacífico 12 velocidades 19' AS nom, 2 AS cant
  UNION ALL SELECT 'MTB Magdalena Explorer C567 R27.5' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco de ruta Orinoco Negro talla M 54' AS nom, 2 AS cant
  UNION ALL SELECT 'Rin Cumbre 29 pulgadas 84' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente068@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Sillín Orinoco de carbono 81' AS nom, 2 AS cant
  UNION ALL SELECT 'Pedales Volcán de plataforma 84' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Colibrí Trail P170 R700c' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente069@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'BMX Cóndor Classic O313 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Tayrona Race C312 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Cóndor Explorer K491 R20' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente070@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco infantil Cóndor Verde talla M 75' AS nom, 3 AS cant
  UNION ALL SELECT 'Touring Quimbaya Trail V416 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Fixie Halcón Max Q447 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Bomba de aire Colibrí Pro 74' AS nom, 3 AS cant
  UNION ALL SELECT 'Manubrio Orinoco drop 420 mm 97' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente071@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'MTB Andina Sport N505 R29' AS nom, 3 AS cant
  UNION ALL SELECT 'Plegable Nevado Sport A348 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'Luz trasera Pacífico Elite 16' AS nom, 1 AS cant
  UNION ALL SELECT 'Jersey Halcón Classic 35' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Orinoco Trail S832 R26' AS nom, 3 AS cant
  UNION ALL SELECT 'Eléctrica Colibrí Pro U606 R28' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Volcán Lite B983 R20' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente072@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Llanta Ráfaga 700x25c 78' AS nom, 3 AS cant
  UNION ALL SELECT 'Ruta Orinoco Pro D544 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Eléctrica Puma Neo E891 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco infantil Nevado Azul talla M 98' AS nom, 3 AS cant
  UNION ALL SELECT 'Desviador trasero Volcán 12 velocidades 11' AS nom, 3 AS cant
  UNION ALL SELECT 'Ruta Colibrí Neo I345 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Candado en U Pacífico Explorer 80' AS nom, 2 AS cant
  UNION ALL SELECT 'Manubrio Ráfaga plano 760 mm 25' AS nom, 2 AS cant
  UNION ALL SELECT 'Touring Orinoco Race D672 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Guantes Halcón Classic 87' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente073@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Urbana Tayrona Sport Y311 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Fixie Ráfaga Neo P440 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Pastillas de freno Sierra Nevada orgánicas 55' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente074@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'BMX Volcán Max M495 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'Infantil Andina Sport U445 R12' AS nom, 1 AS cant
  UNION ALL SELECT 'Disco de freno Quimbaya 180 mm 78' AS nom, 3 AS cant
  UNION ALL SELECT 'Eléctrica Ráfaga Comp Y384 R28' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco MTB Halcón Gris talla L 88' AS nom, 2 AS cant
  UNION ALL SELECT 'Urbana Magdalena Max X674 R28' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco infantil Sierra Nevada Verde talla XL 24' AS nom, 3 AS cant
  UNION ALL SELECT 'Gafas de ciclismo Volcán Sport 36' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente075@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'MTB Sierra Nevada Max W675 R29' AS nom, 3 AS cant
  UNION ALL SELECT 'Eléctrica Halcón Lite M950 R28' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Volcán Classic J854 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Eléctrica Quimbaya Explorer U736 R28' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente076@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ruta Cumbre Lite U228 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Disco de freno Andina 203 mm 81' AS nom, 2 AS cant
  UNION ALL SELECT 'Fixie Cóndor Comp V523 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Urbana Andina Expert I346 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'Fixie Volcán Elite E641 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco infantil Magdalena Amarillo talla L 74' AS nom, 3 AS cant
  UNION ALL SELECT 'Gravel Sierra Nevada Comp X586 R650b' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Nevado Classic K688 R700c' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente077@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Llanta Ráfaga 700x25c 78' AS nom, 3 AS cant
  UNION ALL SELECT 'MTB Magdalena Explorer C567 R27.5' AS nom, 1 AS cant
  UNION ALL SELECT 'BMX Quimbaya Comp H794 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Disco de freno Andina 203 mm 81' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Magdalena Comp U139 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'Neumático tubeless Halcón 29x2.25 59' AS nom, 1 AS cant
  UNION ALL SELECT 'Fixie Nevado Explorer O477 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Urbana Andina Comp H780 R28' AS nom, 1 AS cant
  UNION ALL SELECT 'Portacaramañola Cóndor Elite 86' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Sierra Nevada Pro P616 R700c' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente078@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Infantil Puma Neo P864 R12' AS nom, 2 AS cant
  UNION ALL SELECT 'Tija de sillín Colibrí 31.6 mm 94' AS nom, 2 AS cant
  UNION ALL SELECT 'BMX Magdalena Neo M259 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco de ruta Sierra Nevada Verde talla XL 92' AS nom, 1 AS cant
  UNION ALL SELECT 'Plegable Pacífico Neo K554 R16' AS nom, 2 AS cant
  UNION ALL SELECT 'Urbana Nevado Elite O952 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Cámara Quimbaya válvula schrader 24' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente079@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Llanta Ráfaga rodada 29 14' AS nom, 3 AS cant
  UNION ALL SELECT 'Portacaramañola Cóndor Elite 86' AS nom, 2 AS cant
  UNION ALL SELECT 'Urbana Quimbaya Trail O744 R700c' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente080@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'MTB Andina Max Q809 R29' AS nom, 3 AS cant
  UNION ALL SELECT 'Sillín Andina de carbono 57' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente081@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Fixie Ráfaga Elite Y723 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco integral Tayrona Amarillo talla XL 77' AS nom, 3 AS cant
  UNION ALL SELECT 'Infantil Andina Sport U445 R12' AS nom, 1 AS cant
  UNION ALL SELECT 'BMX Cumbre Max O914 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'BMX Andina Comp A443 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Sierra Nevada Pro P616 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'BMX Volcán Comp N172 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'Cadena Andina 12 velocidades 69' AS nom, 3 AS cant
  UNION ALL SELECT 'Infantil Ráfaga Classic D846 R12' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente082@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Infantil Nevado Neo C376 R16' AS nom, 1 AS cant
  UNION ALL SELECT 'Eléctrica Cóndor Lite T477 R26' AS nom, 3 AS cant
  UNION ALL SELECT 'Plegable Puma Sport R607 R20' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente083@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Manubrio Orinoco drop 420 mm 97' AS nom, 3 AS cant
  UNION ALL SELECT 'Disco de freno Magdalena 180 mm 67' AS nom, 3 AS cant
  UNION ALL SELECT 'Portacaramañola Halcón Classic 25' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente084@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Luz trasera Nevado Classic 70' AS nom, 3 AS cant
  UNION ALL SELECT 'Jersey Nevado Max 48' AS nom, 1 AS cant
  UNION ALL SELECT 'Fixie Cumbre Neo K277 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Pacífico Explorer F340 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Infantil Nevado Comp J894 R24' AS nom, 3 AS cant
  UNION ALL SELECT 'MTB Volcán Lite M272 R27.5' AS nom, 3 AS cant
  UNION ALL SELECT 'Cassette Orinoco 11-28T 56' AS nom, 3 AS cant
  UNION ALL SELECT 'Manubrio Ráfaga plano 760 mm 25' AS nom, 2 AS cant
  UNION ALL SELECT 'Gravel Sierra Nevada Pro P616 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Plegable Nevado Neo K100 R20' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente085@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco urbano Sierra Nevada Naranja talla M 23' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Halcón Sport O803 R700c' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente086@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Plegable Orinoco Comp T588 R16' AS nom, 3 AS cant
  UNION ALL SELECT 'BMX Tayrona Explorer S704 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'Gravel Cumbre Neo M620 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Pedales Quimbaya automáticos SPD 12' AS nom, 1 AS cant
  UNION ALL SELECT 'Eléctrica Tayrona Classic D483 R26' AS nom, 2 AS cant
  UNION ALL SELECT 'Guantes Nevado Race 38' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente087@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Gafas de ciclismo Orinoco Race 34' AS nom, 2 AS cant
  UNION ALL SELECT 'Desviador trasero Ráfaga 12 velocidades 18' AS nom, 1 AS cant
  UNION ALL SELECT 'Cadena Nevado 11 velocidades 67' AS nom, 1 AS cant
  UNION ALL SELECT 'MTB Volcán Race D806 R29' AS nom, 2 AS cant
  UNION ALL SELECT 'Desviador trasero Orinoco 11 velocidades 21' AS nom, 2 AS cant
  UNION ALL SELECT 'Fixie Cumbre Neo K277 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'BMX Tayrona Explorer S704 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Sierra Nevada Pro B575 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Eléctrica Cóndor Elite E270 R26' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Andina Comp T755 R16' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente088@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Eléctrica Volcán Expert X151 R27.5' AS nom, 3 AS cant
  UNION ALL SELECT 'Bomba de aire Magdalena Lite 91' AS nom, 2 AS cant
  UNION ALL SELECT 'Desviador trasero Halcón 11 velocidades 47' AS nom, 2 AS cant
  UNION ALL SELECT 'Infantil Nevado Comp J894 R24' AS nom, 3 AS cant
  UNION ALL SELECT 'BMX Puma Lite S532 R20' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente089@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Cadena Nevado 11 velocidades 67' AS nom, 2 AS cant
  UNION ALL SELECT 'Infantil Andina Race Q698 R24' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente090@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Gafas de ciclismo Quimbaya Expert 15' AS nom, 3 AS cant
  UNION ALL SELECT 'Fixie Sierra Nevada Trail W186 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Cámara Quimbaya válvula schrader 97' AS nom, 3 AS cant
  UNION ALL SELECT 'Candado en U Halcón Classic 65' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Sierra Nevada Classic I243 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'Gravel Pacífico Sport N793 R650b' AS nom, 3 AS cant
  UNION ALL SELECT 'Plegable Orinoco Trail F377 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'BMX Pacífico Lite N643 R20' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente091@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Touring Orinoco Trail S832 R26' AS nom, 3 AS cant
  UNION ALL SELECT 'MTB Halcón Race J910 R29' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Tayrona Sport S184 R700c' AS nom, 3 AS cant
  UNION ALL SELECT 'Fixie Volcán Classic L785 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Nevado Race R922 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'Gravel Cóndor Pro U773 R700c' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente092@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'BMX Andina Race Q465 R20' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente093@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Plegable Nevado Sport J430 R16' AS nom, 2 AS cant
  UNION ALL SELECT 'Touring Colibrí Race W947 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'Touring Sierra Nevada Lite C741 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco integral Tayrona Amarillo talla XL 77' AS nom, 3 AS cant
  UNION ALL SELECT 'Urbana Andina Comp H780 R28' AS nom, 3 AS cant
  UNION ALL SELECT 'Fixie Pacífico Comp C688 R700c' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente094@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco MTB Magdalena Naranja talla S 17' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Colibrí Neo A443 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'MTB Colibrí Race P297 R27.5' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente095@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Cassette Colibrí 11-28T 41' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Volcán Classic I117 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Pacífico Neo K554 R16' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco integral Tayrona Amarillo talla XL 77' AS nom, 3 AS cant
  UNION ALL SELECT 'BMX Andina Race Q465 R20' AS nom, 1 AS cant
  UNION ALL SELECT 'Infantil Andina Race Q698 R24' AS nom, 2 AS cant
  UNION ALL SELECT 'Touring Ráfaga Max Q471 R26' AS nom, 1 AS cant
  UNION ALL SELECT 'Eléctrica Pacífico Explorer H323 R26' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente096@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Touring Tayrona Trail J791 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco infantil Cóndor Verde talla M 75' AS nom, 2 AS cant
  UNION ALL SELECT 'Urbana Sierra Nevada Pro D343 R26' AS nom, 3 AS cant
  UNION ALL SELECT 'Cassette Orinoco 11-42T 78' AS nom, 2 AS cant
  UNION ALL SELECT 'Urbana Andina Comp H780 R28' AS nom, 3 AS cant
  UNION ALL SELECT 'Touring Ráfaga Max Q471 R26' AS nom, 3 AS cant
  UNION ALL SELECT 'Luz trasera Magdalena Neo 92' AS nom, 2 AS cant
  UNION ALL SELECT 'Urbana Quimbaya Sport N112 R28' AS nom, 1 AS cant
  UNION ALL SELECT 'Fixie Andina Expert S586 R700c' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente097@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ruta Puma Elite U598 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Urbana Tayrona Sport Y311 R700c' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente098@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'BMX Tayrona Explorer S704 R20' AS nom, 3 AS cant
  UNION ALL SELECT 'MTB Cóndor Pro J260 R27.5' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Cumbre Expert C360 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Bomba de aire Ráfaga Max 10' AS nom, 3 AS cant
  UNION ALL SELECT 'Llanta Tayrona rodada 27.5 55' AS nom, 2 AS cant
  UNION ALL SELECT 'Cassette Ráfaga 11-28T 34' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente099@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco de ruta Nevado Negro talla S 52' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco urbano Ráfaga Gris talla XL 78' AS nom, 2 AS cant
  UNION ALL SELECT 'Ruta Nevado Classic N192 R700c' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente100@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Fixie Halcón Pro F287 R700c' AS nom, 1 AS cant
  UNION ALL SELECT 'Fixie Halcón Neo I950 R700c' AS nom, 2 AS cant
  UNION ALL SELECT 'Plegable Pacífico Neo K554 R16' AS nom, 3 AS cant
  UNION ALL SELECT 'Plegable Nevado Expert L976 R20' AS nom, 2 AS cant
  UNION ALL SELECT 'Eléctrica Pacífico Pro K411 R28' AS nom, 1 AS cant
  UNION ALL SELECT 'Ruta Cóndor Max I991 R700c' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;

COMMIT;
SET SQL_SAFE_UPDATES = @bs_safe_updates;

