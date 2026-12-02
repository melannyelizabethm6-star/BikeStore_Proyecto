-- =====================================================================
-- BIKE STORE - Base de datos COMPLETA y poblada (un solo archivo)
-- Trae el esquema, 80 productos reales (20 por categoría) y 100 clientes con carrito.
-- ATENCIÓN: borra y vuelve a crear la base de datos bikestore.
-- Workbench: abrir y ejecutar todo con el rayo. Consola: mysql -u root -p --default-character-set=utf8mb4 < sql/bikestore_completo.sql
-- =====================================================================
-- =====================================================================
-- BIKE STORE - Base de datos BD_bikestore (MySQL 8)
-- Sigue el ER, el MER y el Diccionario de Datos del equipo.
-- 9 tablas, 8 relaciones, SIN ciclos cerrados.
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


-- Datos de prueba
SET NAMES utf8mb4;
USE bikestore;

INSERT INTO categoria (nombre_categoria) VALUES ('Bicicletas'), ('Cascos'), ('Accesorios'), ('Repuestos');

-- 80 productos reales: 20 bicicletas, 20 cascos, 20 accesorios y 20 repuestos.
-- En las bicicletas el tipo (Montaña, Ruta, Urbana o BMX) va al inicio de la descripción.
-- Las imágenes son de ejemplo; se cambian desde Administración > Productos.
INSERT INTO producto (id_categoria, nombre_producto, descripcion_producto, precio_producto, cantidad_stock, imagen_producto) VALUES
 (1, 'Specialized Rockhopper Sport 29', 'Tipo: Montaña (MTB). Cuadro de aluminio A1, rines de 29 pulgadas, suspensión delantera SR Suntour XCM de 100 mm, transmisión Shimano 1x9 y frenos de disco hidráulicos.', 4500000.00, 8, 'uploads/productos/seed-bicicletas-specialized-rockhopper-sport-29.jpg'),
 (1, 'Trek FX 2', 'Tipo: Urbana (híbrida). Cuadro liviano de aluminio Alpha Gold, transmisión Shimano 2x9, frenos de disco hidráulicos y llantas 700x35c para andar en la ciudad.', 3800000.00, 3, 'uploads/productos/seed-bicicletas-trek-fx-2.jpg'),
 (2, 'Casco Giro Register', 'Casco de uso general para ruta, montaña y ciudad. Ajuste Roc Loc Sport, 22 ventilaciones, carcasa In-Mold y talla única universal (54-61 cm).', 185000.00, 25, 'uploads/productos/seed-cascos-casco-giro-register.jpg'),
 (3, 'Caramañola Elite Fly 550 ml', 'Caramañola ultraliviana de 54 g, libre de BPA, con boquilla de válvula que se abre con los dientes. Capacidad de 550 ml.', 45000.00, 4, 'uploads/productos/seed-accesorios-caramanola-elite-fly-550-ml.jpg'),
 (3, 'Candado Kryptonite Evolution Mini-7', 'Candado en U de acero endurecido de 13 mm con cable flexible de 1,2 m y soporte para el marco. Nivel de seguridad 9/15 según Kryptonite.', 420000.00, 0, 'uploads/productos/seed-accesorios-candado-kryptonite-evolution-mini-7.jpg'),
 (4, 'Llanta Maxxis Ardent 29x2.40', 'Llanta para montaña de 29x2.40 con compuesto EXO, lista para tubeless (TR). Buen agarre en curvas y rodada rápida en senderos secos.', 230000.00, 12, 'uploads/productos/seed-repuestos-llanta-maxxis-ardent-29x2-40.jpg'),
 (1, 'Trek Marlin 5', 'Tipo: Montaña (MTB). Cuadro de aluminio Alpha Silver, suspensión delantera de 100 mm, transmisión Shimano 2x8 y frenos de disco hidráulicos.', 3500000.00, 10, 'uploads/productos/seed-bicicletas-trek-marlin-5.jpg'),
 (1, 'Giant Talon 2 29', 'Tipo: Montaña (MTB). Cuadro ALUXX de aluminio, horquilla SR Suntour XCE de 100 mm, transmisión Shimano 1x10 y frenos de disco hidráulicos Tektro.', 3600000.00, 7, 'uploads/productos/seed-bicicletas-giant-talon-2-29.jpg'),
 (1, 'Scott Aspect 950', 'Tipo: Montaña (MTB). Cuadro de aluminio 6061, horquilla Suntour XCM de 100 mm, transmisión Shimano Deore 1x10 y rines de 29 pulgadas.', 3900000.00, 5, 'uploads/productos/seed-bicicletas-scott-aspect-950.jpg'),
 (1, 'Cannondale Trail 6', 'Tipo: Montaña (MTB). Cuadro SmartForm C3 de aluminio, horquilla SR Suntour XCT de 100 mm, transmisión microSHIFT 2x8 y frenos de disco mecánicos.', 3400000.00, 9, 'uploads/productos/seed-bicicletas-cannondale-trail-6.jpg'),
 (1, 'GW Zebra 29', 'Tipo: Montaña (MTB). Bicicleta colombiana GW con cuadro de aluminio, rines de 29 pulgadas, 24 velocidades Shimano y frenos de disco mecánicos.', 1450000.00, 15, 'uploads/productos/seed-bicicletas-gw-zebra-29.jpg'),
 (1, 'Specialized Stumpjumper 15 Comp Alloy', 'Tipo: Montaña (MTB, doble suspensión). Cuadro de aluminio M5, 145 mm de recorrido atrás y 150 mm adelante, transmisión SRAM GX Eagle de 12 velocidades.', 22000000.00, 2, 'uploads/productos/seed-bicicletas-specialized-stumpjumper-15-comp-alloy.jpg'),
 (1, 'Trek Domane AL 2', 'Tipo: Ruta. Cuadro de aluminio 100 Alpha con geometría endurance, horquilla de carbono, Shimano Claris 2x8 y frenos de rin.', 5200000.00, 6, 'uploads/productos/seed-bicicletas-trek-domane-al-2.jpg'),
 (1, 'Giant Contend AR 3', 'Tipo: Ruta. Cuadro ALUXX de aluminio, horquilla de carbono, Shimano Sora 2x9, frenos de disco mecánicos y espacio para llantas de hasta 38 mm.', 5500000.00, 4, 'uploads/productos/seed-bicicletas-giant-contend-ar-3.jpg'),
 (1, 'Specialized Allez', 'Tipo: Ruta. Cuadro de aluminio E5 Premium, horquilla de carbono FACT, transmisión Shimano Claris 2x8 y frenos de rin de doble pivote.', 5900000.00, 6, 'uploads/productos/seed-bicicletas-specialized-allez.jpg'),
 (1, 'Cannondale CAAD Optimo 1', 'Tipo: Ruta. Cuadro de aluminio SmartForm C2, horquilla de carbono, Shimano 105 de 11 velocidades y frenos de rin.', 6800000.00, 3, 'uploads/productos/seed-bicicletas-cannondale-caad-optimo-1.jpg'),
 (1, 'Scott Speedster 50', 'Tipo: Ruta. Cuadro de aluminio Speedster, horquilla de aluminio, Shimano Claris 2x8 y llantas 700x28c.', 5000000.00, 5, 'uploads/productos/seed-bicicletas-scott-speedster-50.jpg'),
 (1, 'Specialized Tarmac SL8 Sport', 'Tipo: Ruta (competición). Cuadro de carbono FACT 10r, transmisión Shimano 105 Di2 de 12 velocidades electrónica y frenos de disco hidráulicos.', 21000000.00, 2, 'uploads/productos/seed-bicicletas-specialized-tarmac-sl8-sport.jpg'),
 (1, 'Giant Escape 3', 'Tipo: Urbana. Cuadro ALUXX de aluminio, posición cómoda y erguida, transmisión Shimano 3x7 y frenos V-brake. Ideal para ir al trabajo.', 2600000.00, 11, 'uploads/productos/seed-bicicletas-giant-escape-3.jpg'),
 (1, 'Cannondale Quick 4', 'Tipo: Urbana (fitness). Cuadro SmartForm C3 de aluminio, transmisión Shimano 2x8, frenos de disco mecánicos y llantas 700x35c.', 3300000.00, 7, 'uploads/productos/seed-bicicletas-cannondale-quick-4.jpg'),
 (1, 'Specialized Sirrus 2.0', 'Tipo: Urbana (fitness). Cuadro de aluminio A1, transmisión Shimano 2x8, frenos de disco hidráulicos y llantas 700x38c resistentes.', 3400000.00, 6, 'uploads/productos/seed-bicicletas-specialized-sirrus-2-0.jpg'),
 (1, 'Brompton C Line Explore', 'Tipo: Urbana (plegable). Bicicleta plegable de acero con rines de 16 pulgadas y 6 velocidades. Se dobla en unos 20 segundos para llevarla en transporte público.', 12000000.00, 2, 'uploads/productos/seed-bicicletas-brompton-c-line-explore.jpg'),
 (1, 'Mongoose Legion L20', 'Tipo: BMX (freestyle). Cuadro de acero Hi-Ten con tubo superior de 20,5 pulgadas, rines de 20 pulgadas, rotor Gyro y freno U-brake.', 2200000.00, 8, 'uploads/productos/seed-bicicletas-mongoose-legion-l20.jpg'),
 (1, 'GT Performer 20', 'Tipo: BMX (freestyle). Cuadro de cromoly en el triángulo principal, rines de 20 pulgadas, manubrio de 4 piezas y freno U-brake.', 2600000.00, 4, 'uploads/productos/seed-bicicletas-gt-performer-20.jpg'),
 (2, 'Casco Giro Fixture MIPS II', 'Casco para montaña con sistema MIPS contra impactos rotacionales, visera fija, 18 ventilaciones y ajuste Roc Loc Sport. Talla única universal.', 260000.00, 14, 'uploads/productos/seed-cascos-casco-giro-fixture-mips-ii.jpg'),
 (2, 'Casco Giro Agilis MIPS', 'Casco para ruta y gravel con MIPS, 21 ventilaciones con canales internos, carcasa In-Mold y ajuste Roc Loc 5.5.', 520000.00, 6, 'uploads/productos/seed-cascos-casco-giro-agilis-mips.jpg'),
 (2, 'Casco Giro Syntax MIPS', 'Casco de ruta con MIPS, 25 ventilaciones Wind Tunnel, ajuste Roc Loc 5 Air y peso aproximado de 270 g.', 650000.00, 5, 'uploads/productos/seed-cascos-casco-giro-syntax-mips.jpg'),
 (2, 'Casco Giro Aether Spherical', 'Casco de ruta de alta gama con tecnología Spherical (MIPS), 11 ventilaciones grandes, peso de unos 250 g y ajuste Roc Loc Air.', 1450000.00, 2, 'uploads/productos/seed-cascos-casco-giro-aether-spherical.jpg'),
 (2, 'Casco Bell Nomad 2 MIPS', 'Casco para montaña recreativa con MIPS, visera ajustable, 15 ventilaciones y ajuste Ergo Fit. Talla universal.', 240000.00, 12, 'uploads/productos/seed-cascos-casco-bell-nomad-2-mips.jpg'),
 (2, 'Casco Bell Formula MIPS', 'Casco de ruta con MIPS, 18 ventilaciones, ajuste Float Fit Race y almohadillas antibacteriales X-Static.', 480000.00, 7, 'uploads/productos/seed-cascos-casco-bell-formula-mips.jpg'),
 (2, 'Casco Bell Super Air R Spherical', 'Casco convertible para enduro: se le quita la mentonera y queda como casco abierto. Tecnología Spherical (MIPS) y 18 ventilaciones.', 1600000.00, 3, 'uploads/productos/seed-cascos-casco-bell-super-air-r-spherical.jpg'),
 (2, 'Casco Bell Sanction 2', 'Casco integral (full face) para BMX y descenso con mentonera fija, carcasa de policarbonato y visera ajustable.', 520000.00, 6, 'uploads/productos/seed-cascos-casco-bell-sanction-2.jpg'),
 (2, 'Casco Specialized Align II MIPS', 'Casco de uso general con MIPS, visera desmontable, luz trasera compatible y ajuste Headset SX. Bueno para ciudad y senderos.', 260000.00, 10, 'uploads/productos/seed-cascos-casco-specialized-align-ii-mips.jpg'),
 (2, 'Casco Specialized Chamonix 2 MIPS', 'Casco de ruta y ciudad con MIPS, 17 ventilaciones, ajuste Headset SX y compatible con la luz ANGi de Specialized.', 360000.00, 8, 'uploads/productos/seed-cascos-casco-specialized-chamonix-2-mips.jpg'),
 (2, 'Casco Specialized S-Works Prevail 3', 'Casco de ruta tope de gama con MIPS Air Node, ventilación 4th Dimension Cooling y peso de unos 240 g.', 1600000.00, 2, 'uploads/productos/seed-cascos-casco-specialized-s-works-prevail-3.jpg'),
 (2, 'Casco Fox Speedframe MIPS', 'Casco para trail y enduro con MIPS, visera ajustable, 11 ventilaciones y ajuste 360° Fit System.', 690000.00, 5, 'uploads/productos/seed-cascos-casco-fox-speedframe-mips.jpg'),
 (2, 'Casco Fox Proframe RS', 'Casco integral liviano para enduro y descenso con MIPS, 26 ventilaciones y certificación ASTM para downhill.', 1550000.00, 3, 'uploads/productos/seed-cascos-casco-fox-proframe-rs.jpg'),
 (2, 'Casco POC Ventral Air MIPS', 'Casco aerodinámico de ruta con MIPS, gran ventilación, carcasa EPS de densidad doble y ajuste de 360°.', 1250000.00, 4, 'uploads/productos/seed-cascos-casco-poc-ventral-air-mips.jpg'),
 (2, 'Casco POC Kortal Race MIPS', 'Casco para enduro con MIPS, mayor cobertura en la nuca, visera ajustable y sensor NFC con información médica.', 1150000.00, 3, 'uploads/productos/seed-cascos-casco-poc-kortal-race-mips.jpg'),
 (2, 'Casco Kask Protone Icon', 'Casco de ruta italiano usado en el WorldTour, diseño aerodinámico con buena ventilación, ajuste Octo Fit y correa de cuero ecológico.', 1400000.00, 2, 'uploads/productos/seed-cascos-casco-kask-protone-icon.jpg'),
 (2, 'Casco Lazer Tonic KinetiCore', 'Casco de ruta con tecnología KinetiCore contra impactos rotacionales, 22 ventilaciones y ajuste Rollsys.', 380000.00, 9, 'uploads/productos/seed-cascos-casco-lazer-tonic-kineticore.jpg'),
 (2, 'Casco Abus Pedelec 2.0', 'Casco urbano para bicicleta eléctrica con luz LED trasera integrada, cubierta para lluvia y certificación NTA 8776.', 450000.00, 6, 'uploads/productos/seed-cascos-casco-abus-pedelec-2-0.jpg'),
 (2, 'Casco Giro Tremor Child MIPS', 'Casco infantil para montaña con MIPS, visera fija, 18 ventilaciones y ajuste Roc Loc Jr. Talla única niño (47-54 cm).', 220000.00, 10, 'uploads/productos/seed-cascos-casco-giro-tremor-child-mips.jpg'),
 (3, 'Luz delantera Cateye AMPP 500', 'Luz delantera LED recargable por USB de 500 lúmenes, con 4 modos y hasta 2 horas en alta. Resistente a la lluvia.', 220000.00, 9, 'uploads/productos/seed-accesorios-luz-delantera-cateye-ampp-500.jpg'),
 (3, 'Luz trasera Cateye Rapid Mini', 'Luz trasera LED recargable por USB de 25 lúmenes con 6 modos de luz. Se ve hasta a 1 km de distancia.', 110000.00, 14, 'uploads/productos/seed-accesorios-luz-trasera-cateye-rapid-mini.jpg'),
 (3, 'Luz delantera Lezyne Lite Drive 1000XL', 'Luz delantera recargable de 1000 lúmenes con cuerpo de aluminio y 6 modos. Buena para rodar de noche en montaña.', 330000.00, 5, 'uploads/productos/seed-accesorios-luz-delantera-lezyne-lite-drive-1000xl.jpg'),
 (3, 'Ciclocomputador Garmin Edge 540', 'GPS para ciclismo con mapas, navegación giro a giro, métricas de entrenamiento y hasta 26 horas de batería. Pantalla a color de 2,6 pulgadas.', 1700000.00, 3, 'uploads/productos/seed-accesorios-ciclocomputador-garmin-edge-540.jpg'),
 (3, 'Ciclocomputador Wahoo ELEMNT Bolt V2', 'GPS para ciclismo con pantalla a color de 2,2 pulgadas, mapas, conexión ANT+ y Bluetooth y se configura desde el celular.', 1450000.00, 4, 'uploads/productos/seed-accesorios-ciclocomputador-wahoo-elemnt-bolt-v2.jpg'),
 (3, 'Bomba de piso Topeak JoeBlow Sport III', 'Bomba de piso con manómetro, cabezal TwinHead para válvula presta y Schrader. Llega hasta 160 psi.', 230000.00, 8, 'uploads/productos/seed-accesorios-bomba-de-piso-topeak-joeblow-sport-iii.jpg'),
 (3, 'Minibomba Lezyne Pocket Drive', 'Bomba de mano de aluminio CNC muy pequeña (115 g) con manguera flexible. Llega hasta 160 psi.', 150000.00, 12, 'uploads/productos/seed-accesorios-minibomba-lezyne-pocket-drive.jpg'),
 (3, 'Multiherramienta Topeak Mini 20 Pro', 'Herramienta de bolsillo con 20 funciones: llaves Allen, Torx, destornilladores, troncha cadena y llaves de radios.', 190000.00, 10, 'uploads/productos/seed-accesorios-multiherramienta-topeak-mini-20-pro.jpg'),
 (3, 'Multiherramienta Crankbrothers M19', 'Herramienta de 19 funciones con troncha cadena, llaves Allen de 2 a 8 mm, Torx T25 y llaves de radios.', 220000.00, 7, 'uploads/productos/seed-accesorios-multiherramienta-crankbrothers-m19.jpg'),
 (3, 'Candado Abus Bordo 6000', 'Candado plegable de barras de acero endurecido de 90 cm con soporte para el marco. Nivel de seguridad 10 de Abus.', 480000.00, 5, 'uploads/productos/seed-accesorios-candado-abus-bordo-6000.jpg'),
 (3, 'Portacaramañola Elite Custom Race Plus', 'Portacaramañola de fibra de vidrio reforzada (34 g) que se puede sacar por el lado derecho o izquierdo.', 60000.00, 20, 'uploads/productos/seed-accesorios-portacaramanola-elite-custom-race-plus.jpg'),
 (3, 'Timbre Knog Oi Classic', 'Timbre minimalista de aluminio que rodea el manubrio. Sonido limpio y discreto. Para manubrios de 22,2 a 31,8 mm.', 95000.00, 11, 'uploads/productos/seed-accesorios-timbre-knog-oi-classic.jpg'),
 (3, 'Guantes Specialized Body Geometry Sport Gel', 'Guantes de dedo corto con almohadillas de gel Body Geometry que reducen la presión en las manos. Palma de cuero sintético.', 140000.00, 13, 'uploads/productos/seed-accesorios-guantes-specialized-body-geometry-sport-gel.jpg'),
 (3, 'Gafas Oakley Sutro Lite', 'Gafas deportivas con lente Prizm Road que mejora el contraste, montura liviana O Matter y protección UV.', 750000.00, 4, 'uploads/productos/seed-accesorios-gafas-oakley-sutro-lite.jpg'),
 (3, 'Soporte de celular Quad Lock Out Front Mount', 'Soporte de aluminio para poner el celular adelante del manubrio. Se usa con un estuche Quad Lock y se gira 1/4 para asegurarlo.', 250000.00, 6, 'uploads/productos/seed-accesorios-soporte-de-celular-quad-lock-out-front-mount.jpg'),
 (3, 'Bolso de sillín Topeak Aero Wedge Pack', 'Bolso para debajo del sillín con cierre de correas y capacidad de 0,66 L para llevar neumático de repuesto y herramientas.', 140000.00, 9, 'uploads/productos/seed-accesorios-bolso-de-sillin-topeak-aero-wedge-pack.jpg'),
 (3, 'Rodillo Elite Novo Force', 'Rodillo de entrenamiento para usar en casa con resistencia magnética de 8 niveles. Se arma sin herramientas.', 850000.00, 3, 'uploads/productos/seed-accesorios-rodillo-elite-novo-force.jpg'),
 (3, 'Parches Park Tool GP-2', 'Kit de 6 parches autoadhesivos para arreglar pinchazos sin pegante, con lija incluida. Funciona en cámaras de ruta y montaña.', 25000.00, 30, 'uploads/productos/seed-accesorios-parches-park-tool-gp-2.jpg'),
 (4, 'Llanta Continental Grand Prix 5000 700x25', 'Llanta de ruta plegable con compuesto BlackChili y protección Vectran contra pinchazos. Peso aproximado de 225 g.', 320000.00, 10, 'uploads/productos/seed-repuestos-llanta-continental-grand-prix-5000-700x25.jpg'),
 (4, 'Llanta Schwalbe Marathon Plus 700x38', 'Llanta urbana con capa SmartGuard de 5 mm contra pinchazos y banda reflectiva lateral. Muy durable para la ciudad.', 210000.00, 8, 'uploads/productos/seed-repuestos-llanta-schwalbe-marathon-plus-700x38.jpg'),
 (4, 'Llanta Maxxis Minion DHF 29x2.50', 'Llanta delantera para enduro y descenso con tacos grandes, compuesto 3C MaxxTerra y protección EXO+.', 260000.00, 6, 'uploads/productos/seed-repuestos-llanta-maxxis-minion-dhf-29x2-50.jpg'),
 (4, 'Cámara Continental MTB 29 válvula presta', 'Cámara de butilo para rines de 29 pulgadas (29x1.75-2.50) con válvula presta de 42 mm.', 35000.00, 40, 'uploads/productos/seed-repuestos-camara-continental-mtb-29-valvula-presta.jpg'),
 (4, 'Cadena Shimano SLX CN-M7100 12V', 'Cadena de 12 velocidades para grupos Shimano de montaña, con 126 eslabones y pasador Quick-Link.', 140000.00, 12, 'uploads/productos/seed-repuestos-cadena-shimano-slx-cn-m7100-12v.jpg'),
 (4, 'Cadena KMC X11', 'Cadena de 11 velocidades compatible con Shimano, SRAM y Campagnolo, con 118 eslabones y eslabón rápido Missing Link.', 130000.00, 9, 'uploads/productos/seed-repuestos-cadena-kmc-x11.jpg'),
 (4, 'Cassette Shimano Deore CS-M5100 11-51T', 'Cassette de 11 velocidades con rango de 11 a 51 dientes para transmisiones 1x de montaña.', 260000.00, 7, 'uploads/productos/seed-repuestos-cassette-shimano-deore-cs-m5100-11-51t.jpg'),
 (4, 'Cassette SRAM PG-1130 11-42T', 'Cassette de 11 velocidades con rango de 11 a 42 dientes, compatible con núcleo Shimano HG.', 240000.00, 5, 'uploads/productos/seed-repuestos-cassette-sram-pg-1130-11-42t.jpg'),
 (4, 'Pastillas de freno Shimano B05S', 'Pastillas de resina para frenos de disco Shimano de 2 pistones (MT200, MT400, Deore). Frenado suave y silencioso.', 55000.00, 25, 'uploads/productos/seed-repuestos-pastillas-de-freno-shimano-b05s.jpg'),
 (4, 'Pastillas de freno SRAM orgánicas Guide/G2', 'Pastillas orgánicas con respaldo de acero para frenos SRAM Guide, G2 y Avid Trail.', 75000.00, 15, 'uploads/productos/seed-repuestos-pastillas-de-freno-sram-organicas-guide-g2.jpg'),
 (4, 'Disco de freno Shimano SM-RT56 180 mm', 'Disco de freno de 180 mm con montaje de 6 tornillos, para frenos de disco de montaña.', 90000.00, 10, 'uploads/productos/seed-repuestos-disco-de-freno-shimano-sm-rt56-180-mm.jpg'),
 (4, 'Frenos hidráulicos Shimano MT200 (par)', 'Juego de frenos de disco hidráulicos delantero y trasero con manetas y mangueras listas para instalar.', 380000.00, 4, 'uploads/productos/seed-repuestos-frenos-hidraulicos-shimano-mt200-par.jpg'),
 (4, 'Desviador trasero Shimano Deore RD-M6100 12V', 'Desviador trasero de 12 velocidades con Shadow RD+ que mantiene la cadena estable en terreno irregular. Hasta 51 dientes.', 380000.00, 5, 'uploads/productos/seed-repuestos-desviador-trasero-shimano-deore-rd-m6100-12v.jpg'),
 (4, 'Desviador trasero Shimano 105 RD-R7000 SS', 'Desviador trasero de ruta de 11 velocidades y caja corta, para cassettes de hasta 30 dientes.', 360000.00, 3, 'uploads/productos/seed-repuestos-desviador-trasero-shimano-105-rd-r7000-ss.jpg'),
 (4, 'Pedales Shimano PD-M520 SPD', 'Pedales automáticos de doble cara para montaña con sistema SPD. Incluye calas SM-SH51.', 170000.00, 11, 'uploads/productos/seed-repuestos-pedales-shimano-pd-m520-spd.jpg'),
 (4, 'Sillín Specialized Power Comp', 'Sillín corto con canal central para aliviar la presión, rieles de acero Hollow Cr-Mo. Ancho de 143 mm.', 430000.00, 6, 'uploads/productos/seed-repuestos-sillin-specialized-power-comp.jpg'),
 (4, 'Biela Shimano Deore FC-M5100 32T', 'Biela de 1x11 velocidades con plato de 32 dientes y brazos de 175 mm. Eje Hollowtech II.', 420000.00, 4, 'uploads/productos/seed-repuestos-biela-shimano-deore-fc-m5100-32t.jpg'),
 (4, 'Juego de dirección Cane Creek 40 ZS44/EC44', 'Juego de dirección semi-integrado para tubo de dirección cónico, con rodamientos sellados.', 250000.00, 5, 'uploads/productos/seed-repuestos-juego-de-direccion-cane-creek-40-zs44-ec44.jpg'),
 (4, 'Puños ODI Elite Pro Lock-On', 'Puños de montaña con abrazadera de aluminio que no se mueven, caucho suave y patrón de agarre.', 120000.00, 14, 'uploads/productos/seed-repuestos-punos-odi-elite-pro-lock-on.jpg');

-- Bike Store: clientes de prueba y sus carritos
-- 100 clientes y 100 carritos activos.
-- Clientes: cliente001@bikestore.test … cliente100@bikestore.test / contraseña Cliente123* / respuesta bikestore
SET NAMES utf8mb4;
USE bikestore;
SET @bs_safe_updates := @@SQL_SAFE_UPDATES;
SET SQL_SAFE_UPDATES = 0;
START TRANSACTION;

-- 1) Clientes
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

-- 2) Carritos activos (sin pedido) con 1 a 6 productos
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente001@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Abus Pedelec 2.0' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente002@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Specialized Allez' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Bell Formula MIPS' AS nom, 3 AS cant
  UNION ALL SELECT 'Biela Shimano Deore FC-M5100 32T' AS nom, 3 AS cant
  UNION ALL SELECT 'Frenos hidráulicos Shimano MT200 (par)' AS nom, 2 AS cant
  UNION ALL SELECT 'Timbre Knog Oi Classic' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente003@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Bell Sanction 2' AS nom, 1 AS cant
  UNION ALL SELECT 'Specialized Rockhopper Sport 29' AS nom, 2 AS cant
  UNION ALL SELECT 'Puños ODI Elite Pro Lock-On' AS nom, 1 AS cant
  UNION ALL SELECT 'Specialized Stumpjumper 15 Comp Alloy' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente004@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Llanta Maxxis Minion DHF 29x2.50' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente005@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Giro Aether Spherical' AS nom, 2 AS cant
  UNION ALL SELECT 'Multiherramienta Crankbrothers M19' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Specialized Chamonix 2 MIPS' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente006@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Cadena KMC X11' AS nom, 2 AS cant
  UNION ALL SELECT 'GW Zebra 29' AS nom, 2 AS cant
  UNION ALL SELECT 'Luz trasera Cateye Rapid Mini' AS nom, 2 AS cant
  UNION ALL SELECT 'Trek Domane AL 2' AS nom, 1 AS cant
  UNION ALL SELECT 'Frenos hidráulicos Shimano MT200 (par)' AS nom, 3 AS cant
  UNION ALL SELECT 'Pastillas de freno Shimano B05S' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente007@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Desviador trasero Shimano 105 RD-R7000 SS' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Lazer Tonic KinetiCore' AS nom, 1 AS cant
  UNION ALL SELECT 'Caramañola Elite Fly 550 ml' AS nom, 2 AS cant
  UNION ALL SELECT 'Bomba de piso Topeak JoeBlow Sport III' AS nom, 3 AS cant
  UNION ALL SELECT 'Ciclocomputador Wahoo ELEMNT Bolt V2' AS nom, 3 AS cant
  UNION ALL SELECT 'Parches Park Tool GP-2' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente008@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Guantes Specialized Body Geometry Sport Gel' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente009@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Llanta Maxxis Minion DHF 29x2.50' AS nom, 3 AS cant
  UNION ALL SELECT 'Multiherramienta Crankbrothers M19' AS nom, 2 AS cant
  UNION ALL SELECT 'Cassette SRAM PG-1130 11-42T' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Specialized S-Works Prevail 3' AS nom, 1 AS cant
  UNION ALL SELECT 'Timbre Knog Oi Classic' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente010@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Specialized Tarmac SL8 Sport' AS nom, 1 AS cant
  UNION ALL SELECT 'Giant Talon 2 29' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente011@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Guantes Specialized Body Geometry Sport Gel' AS nom, 1 AS cant
  UNION ALL SELECT 'Llanta Continental Grand Prix 5000 700x25' AS nom, 3 AS cant
  UNION ALL SELECT 'Cannondale Quick 4' AS nom, 3 AS cant
  UNION ALL SELECT 'Llanta Schwalbe Marathon Plus 700x38' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Bell Super Air R Spherical' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente012@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Pastillas de freno SRAM orgánicas Guide/G2' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Specialized Chamonix 2 MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Frenos hidráulicos Shimano MT200 (par)' AS nom, 3 AS cant
  UNION ALL SELECT 'Candado Abus Bordo 6000' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente013@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Llanta Schwalbe Marathon Plus 700x38' AS nom, 2 AS cant
  UNION ALL SELECT 'Candado Abus Bordo 6000' AS nom, 1 AS cant
  UNION ALL SELECT 'Gafas Oakley Sutro Lite' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Giro Syntax MIPS' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco POC Kortal Race MIPS' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente014@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Rodillo Elite Novo Force' AS nom, 2 AS cant
  UNION ALL SELECT 'Cassette Shimano Deore CS-M5100 11-51T' AS nom, 3 AS cant
  UNION ALL SELECT 'Llanta Maxxis Minion DHF 29x2.50' AS nom, 2 AS cant
  UNION ALL SELECT 'Ciclocomputador Wahoo ELEMNT Bolt V2' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Giro Syntax MIPS' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente015@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Gafas Oakley Sutro Lite' AS nom, 2 AS cant
  UNION ALL SELECT 'Frenos hidráulicos Shimano MT200 (par)' AS nom, 2 AS cant
  UNION ALL SELECT 'Llanta Maxxis Ardent 29x2.40' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco POC Kortal Race MIPS' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente016@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Cadena KMC X11' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Specialized S-Works Prevail 3' AS nom, 2 AS cant
  UNION ALL SELECT 'Bolso de sillín Topeak Aero Wedge Pack' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Giro Fixture MIPS II' AS nom, 2 AS cant
  UNION ALL SELECT 'Guantes Specialized Body Geometry Sport Gel' AS nom, 1 AS cant
  UNION ALL SELECT 'Llanta Schwalbe Marathon Plus 700x38' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente017@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Portacaramañola Elite Custom Race Plus' AS nom, 2 AS cant
  UNION ALL SELECT 'Cannondale Quick 4' AS nom, 3 AS cant
  UNION ALL SELECT 'Bolso de sillín Topeak Aero Wedge Pack' AS nom, 3 AS cant
  UNION ALL SELECT 'Trek FX 2' AS nom, 1 AS cant
  UNION ALL SELECT 'Trek Domane AL 2' AS nom, 3 AS cant
  UNION ALL SELECT 'Specialized Rockhopper Sport 29' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente018@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Scott Speedster 50' AS nom, 3 AS cant
  UNION ALL SELECT 'Trek Marlin 5' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente019@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ciclocomputador Garmin Edge 540' AS nom, 2 AS cant
  UNION ALL SELECT 'Specialized Sirrus 2.0' AS nom, 3 AS cant
  UNION ALL SELECT 'Specialized Rockhopper Sport 29' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Abus Pedelec 2.0' AS nom, 1 AS cant
  UNION ALL SELECT 'Pedales Shimano PD-M520 SPD' AS nom, 3 AS cant
  UNION ALL SELECT 'Desviador trasero Shimano 105 RD-R7000 SS' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente020@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Sillín Specialized Power Comp' AS nom, 2 AS cant
  UNION ALL SELECT 'Specialized Tarmac SL8 Sport' AS nom, 1 AS cant
  UNION ALL SELECT 'Biela Shimano Deore FC-M5100 32T' AS nom, 2 AS cant
  UNION ALL SELECT 'Cadena Shimano SLX CN-M7100 12V' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente021@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Giant Escape 3' AS nom, 2 AS cant
  UNION ALL SELECT 'Sillín Specialized Power Comp' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente022@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Multiherramienta Topeak Mini 20 Pro' AS nom, 2 AS cant
  UNION ALL SELECT 'Specialized Sirrus 2.0' AS nom, 1 AS cant
  UNION ALL SELECT 'Cassette Shimano Deore CS-M5100 11-51T' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Giro Syntax MIPS' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente023@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Giant Talon 2 29' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente024@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ciclocomputador Garmin Edge 540' AS nom, 3 AS cant
  UNION ALL SELECT 'Caramañola Elite Fly 550 ml' AS nom, 2 AS cant
  UNION ALL SELECT 'Juego de dirección Cane Creek 40 ZS44/EC44' AS nom, 2 AS cant
  UNION ALL SELECT 'Cadena KMC X11' AS nom, 2 AS cant
  UNION ALL SELECT 'Llanta Continental Grand Prix 5000 700x25' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Giro Tremor Child MIPS' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente025@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Desviador trasero Shimano 105 RD-R7000 SS' AS nom, 3 AS cant
  UNION ALL SELECT 'Mongoose Legion L20' AS nom, 1 AS cant
  UNION ALL SELECT 'Specialized Sirrus 2.0' AS nom, 2 AS cant
  UNION ALL SELECT 'Sillín Specialized Power Comp' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente026@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Rodillo Elite Novo Force' AS nom, 3 AS cant
  UNION ALL SELECT 'Biela Shimano Deore FC-M5100 32T' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Bell Super Air R Spherical' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente027@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Candado Abus Bordo 6000' AS nom, 3 AS cant
  UNION ALL SELECT 'Llanta Maxxis Ardent 29x2.40' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Giro Syntax MIPS' AS nom, 1 AS cant
  UNION ALL SELECT 'GT Performer 20' AS nom, 2 AS cant
  UNION ALL SELECT 'Trek Marlin 5' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente028@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Llanta Schwalbe Marathon Plus 700x38' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Giro Register' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente029@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Bell Nomad 2 MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Cassette Shimano Deore CS-M5100 11-51T' AS nom, 2 AS cant
  UNION ALL SELECT 'Giant Escape 3' AS nom, 2 AS cant
  UNION ALL SELECT 'Brompton C Line Explore' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Giro Fixture MIPS II' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente030@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Lazer Tonic KinetiCore' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Giro Fixture MIPS II' AS nom, 2 AS cant
  UNION ALL SELECT 'Luz delantera Lezyne Lite Drive 1000XL' AS nom, 2 AS cant
  UNION ALL SELECT 'GT Performer 20' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente031@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Parches Park Tool GP-2' AS nom, 3 AS cant
  UNION ALL SELECT 'GT Performer 20' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Giro Tremor Child MIPS' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente032@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Cassette SRAM PG-1130 11-42T' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente033@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Giant Contend AR 3' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Bell Nomad 2 MIPS' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Bell Super Air R Spherical' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente034@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Luz delantera Cateye AMPP 500' AS nom, 1 AS cant
  UNION ALL SELECT 'Portacaramañola Elite Custom Race Plus' AS nom, 2 AS cant
  UNION ALL SELECT 'Pastillas de freno SRAM orgánicas Guide/G2' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Giro Fixture MIPS II' AS nom, 3 AS cant
  UNION ALL SELECT 'Caramañola Elite Fly 550 ml' AS nom, 3 AS cant
  UNION ALL SELECT 'Ciclocomputador Garmin Edge 540' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente035@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Cannondale CAAD Optimo 1' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Fox Proframe RS' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente036@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Bell Nomad 2 MIPS' AS nom, 1 AS cant
  UNION ALL SELECT 'Desviador trasero Shimano Deore RD-M6100 12V' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco POC Kortal Race MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Juego de dirección Cane Creek 40 ZS44/EC44' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Fox Speedframe MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Frenos hidráulicos Shimano MT200 (par)' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente037@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Scott Aspect 950' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente038@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Giro Fixture MIPS II' AS nom, 2 AS cant
  UNION ALL SELECT 'Specialized Allez' AS nom, 2 AS cant
  UNION ALL SELECT 'Cadena Shimano SLX CN-M7100 12V' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Abus Pedelec 2.0' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Fox Proframe RS' AS nom, 2 AS cant
  UNION ALL SELECT 'Cannondale Trail 6' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente039@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Portacaramañola Elite Custom Race Plus' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente040@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Trek FX 2' AS nom, 1 AS cant
  UNION ALL SELECT 'Scott Aspect 950' AS nom, 2 AS cant
  UNION ALL SELECT 'Giant Contend AR 3' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Bell Sanction 2' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente041@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Frenos hidráulicos Shimano MT200 (par)' AS nom, 2 AS cant
  UNION ALL SELECT 'Desviador trasero Shimano 105 RD-R7000 SS' AS nom, 2 AS cant
  UNION ALL SELECT 'Luz delantera Lezyne Lite Drive 1000XL' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Abus Pedelec 2.0' AS nom, 1 AS cant
  UNION ALL SELECT 'Rodillo Elite Novo Force' AS nom, 3 AS cant
  UNION ALL SELECT 'Llanta Maxxis Ardent 29x2.40' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente042@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Scott Speedster 50' AS nom, 2 AS cant
  UNION ALL SELECT 'Bomba de piso Topeak JoeBlow Sport III' AS nom, 2 AS cant
  UNION ALL SELECT 'Cadena Shimano SLX CN-M7100 12V' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Specialized Chamonix 2 MIPS' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente043@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Gafas Oakley Sutro Lite' AS nom, 2 AS cant
  UNION ALL SELECT 'Caramañola Elite Fly 550 ml' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco POC Ventral Air MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Luz delantera Cateye AMPP 500' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco POC Kortal Race MIPS' AS nom, 1 AS cant
  UNION ALL SELECT 'Scott Speedster 50' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente044@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Giro Syntax MIPS' AS nom, 3 AS cant
  UNION ALL SELECT 'Frenos hidráulicos Shimano MT200 (par)' AS nom, 1 AS cant
  UNION ALL SELECT 'Scott Aspect 950' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente045@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Scott Speedster 50' AS nom, 3 AS cant
  UNION ALL SELECT 'Llanta Maxxis Ardent 29x2.40' AS nom, 3 AS cant
  UNION ALL SELECT 'Specialized Tarmac SL8 Sport' AS nom, 2 AS cant
  UNION ALL SELECT 'Cassette Shimano Deore CS-M5100 11-51T' AS nom, 1 AS cant
  UNION ALL SELECT 'Ciclocomputador Garmin Edge 540' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente046@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Specialized Tarmac SL8 Sport' AS nom, 1 AS cant
  UNION ALL SELECT 'Ciclocomputador Garmin Edge 540' AS nom, 2 AS cant
  UNION ALL SELECT 'Timbre Knog Oi Classic' AS nom, 3 AS cant
  UNION ALL SELECT 'Multiherramienta Topeak Mini 20 Pro' AS nom, 1 AS cant
  UNION ALL SELECT 'Minibomba Lezyne Pocket Drive' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente047@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Pastillas de freno SRAM orgánicas Guide/G2' AS nom, 3 AS cant
  UNION ALL SELECT 'Caramañola Elite Fly 550 ml' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente048@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Frenos hidráulicos Shimano MT200 (par)' AS nom, 1 AS cant
  UNION ALL SELECT 'Multiherramienta Crankbrothers M19' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Specialized Chamonix 2 MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Cannondale Quick 4' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Bell Super Air R Spherical' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente049@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Specialized S-Works Prevail 3' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Abus Pedelec 2.0' AS nom, 1 AS cant
  UNION ALL SELECT 'Giant Escape 3' AS nom, 3 AS cant
  UNION ALL SELECT 'Sillín Specialized Power Comp' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente050@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Cadena KMC X11' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Specialized S-Works Prevail 3' AS nom, 1 AS cant
  UNION ALL SELECT 'Luz trasera Cateye Rapid Mini' AS nom, 3 AS cant
  UNION ALL SELECT 'Cassette Shimano Deore CS-M5100 11-51T' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Abus Pedelec 2.0' AS nom, 2 AS cant
  UNION ALL SELECT 'Scott Aspect 950' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente051@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Cadena KMC X11' AS nom, 3 AS cant
  UNION ALL SELECT 'Specialized Sirrus 2.0' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente052@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ciclocomputador Wahoo ELEMNT Bolt V2' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Bell Super Air R Spherical' AS nom, 2 AS cant
  UNION ALL SELECT 'Frenos hidráulicos Shimano MT200 (par)' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Fox Proframe RS' AS nom, 3 AS cant
  UNION ALL SELECT 'Luz trasera Cateye Rapid Mini' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Giro Syntax MIPS' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente053@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Pedales Shimano PD-M520 SPD' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Lazer Tonic KinetiCore' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Giro Agilis MIPS' AS nom, 1 AS cant
  UNION ALL SELECT 'Brompton C Line Explore' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente054@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ciclocomputador Garmin Edge 540' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente055@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Portacaramañola Elite Custom Race Plus' AS nom, 3 AS cant
  UNION ALL SELECT 'Llanta Maxxis Ardent 29x2.40' AS nom, 3 AS cant
  UNION ALL SELECT 'GT Performer 20' AS nom, 2 AS cant
  UNION ALL SELECT 'Specialized Stumpjumper 15 Comp Alloy' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Kask Protone Icon' AS nom, 1 AS cant
  UNION ALL SELECT 'Bomba de piso Topeak JoeBlow Sport III' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente056@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Bell Nomad 2 MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Pedales Shimano PD-M520 SPD' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Lazer Tonic KinetiCore' AS nom, 3 AS cant
  UNION ALL SELECT 'Desviador trasero Shimano 105 RD-R7000 SS' AS nom, 3 AS cant
  UNION ALL SELECT 'Trek Marlin 5' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente057@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Brompton C Line Explore' AS nom, 2 AS cant
  UNION ALL SELECT 'Cadena KMC X11' AS nom, 3 AS cant
  UNION ALL SELECT 'Specialized Allez' AS nom, 2 AS cant
  UNION ALL SELECT 'Specialized Stumpjumper 15 Comp Alloy' AS nom, 2 AS cant
  UNION ALL SELECT 'Cannondale Quick 4' AS nom, 1 AS cant
  UNION ALL SELECT 'Multiherramienta Topeak Mini 20 Pro' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente058@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Giro Agilis MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Brompton C Line Explore' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco POC Kortal Race MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Pastillas de freno SRAM orgánicas Guide/G2' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco POC Ventral Air MIPS' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente059@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Trek FX 2' AS nom, 1 AS cant
  UNION ALL SELECT 'Juego de dirección Cane Creek 40 ZS44/EC44' AS nom, 3 AS cant
  UNION ALL SELECT 'Llanta Schwalbe Marathon Plus 700x38' AS nom, 3 AS cant
  UNION ALL SELECT 'Guantes Specialized Body Geometry Sport Gel' AS nom, 1 AS cant
  UNION ALL SELECT 'Ciclocomputador Garmin Edge 540' AS nom, 1 AS cant
  UNION ALL SELECT 'Pastillas de freno Shimano B05S' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente060@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Cannondale Quick 4' AS nom, 3 AS cant
  UNION ALL SELECT 'Brompton C Line Explore' AS nom, 1 AS cant
  UNION ALL SELECT 'Caramañola Elite Fly 550 ml' AS nom, 2 AS cant
  UNION ALL SELECT 'Cannondale CAAD Optimo 1' AS nom, 1 AS cant
  UNION ALL SELECT 'Cadena KMC X11' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente061@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Bell Nomad 2 MIPS' AS nom, 3 AS cant
  UNION ALL SELECT 'Pastillas de freno Shimano B05S' AS nom, 3 AS cant
  UNION ALL SELECT 'Specialized Sirrus 2.0' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente062@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Specialized Allez' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Giro Tremor Child MIPS' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente063@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'GW Zebra 29' AS nom, 2 AS cant
  UNION ALL SELECT 'Minibomba Lezyne Pocket Drive' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Specialized S-Works Prevail 3' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Kask Protone Icon' AS nom, 1 AS cant
  UNION ALL SELECT 'Scott Speedster 50' AS nom, 2 AS cant
  UNION ALL SELECT 'Luz delantera Lezyne Lite Drive 1000XL' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente064@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Pedales Shimano PD-M520 SPD' AS nom, 1 AS cant
  UNION ALL SELECT 'Luz delantera Lezyne Lite Drive 1000XL' AS nom, 2 AS cant
  UNION ALL SELECT 'Specialized Stumpjumper 15 Comp Alloy' AS nom, 2 AS cant
  UNION ALL SELECT 'Cannondale Trail 6' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente065@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Bell Formula MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Mongoose Legion L20' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Giro Tremor Child MIPS' AS nom, 3 AS cant
  UNION ALL SELECT 'Gafas Oakley Sutro Lite' AS nom, 3 AS cant
  UNION ALL SELECT 'Cadena Shimano SLX CN-M7100 12V' AS nom, 2 AS cant
  UNION ALL SELECT 'Frenos hidráulicos Shimano MT200 (par)' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente066@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'GT Performer 20' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Giro Syntax MIPS' AS nom, 3 AS cant
  UNION ALL SELECT 'Parches Park Tool GP-2' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente067@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Portacaramañola Elite Custom Race Plus' AS nom, 1 AS cant
  UNION ALL SELECT 'Sillín Specialized Power Comp' AS nom, 1 AS cant
  UNION ALL SELECT 'Minibomba Lezyne Pocket Drive' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente068@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Desviador trasero Shimano Deore RD-M6100 12V' AS nom, 2 AS cant
  UNION ALL SELECT 'Specialized Tarmac SL8 Sport' AS nom, 2 AS cant
  UNION ALL SELECT 'Gafas Oakley Sutro Lite' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Fox Speedframe MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Luz delantera Cateye AMPP 500' AS nom, 1 AS cant
  UNION ALL SELECT 'Scott Speedster 50' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente069@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Fox Speedframe MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Bell Super Air R Spherical' AS nom, 2 AS cant
  UNION ALL SELECT 'Luz delantera Cateye AMPP 500' AS nom, 3 AS cant
  UNION ALL SELECT 'Cannondale Quick 4' AS nom, 2 AS cant
  UNION ALL SELECT 'Frenos hidráulicos Shimano MT200 (par)' AS nom, 3 AS cant
  UNION ALL SELECT 'Scott Speedster 50' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente070@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Giro Register' AS nom, 2 AS cant
  UNION ALL SELECT 'Disco de freno Shimano SM-RT56 180 mm' AS nom, 1 AS cant
  UNION ALL SELECT 'Luz delantera Cateye AMPP 500' AS nom, 3 AS cant
  UNION ALL SELECT 'Portacaramañola Elite Custom Race Plus' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente071@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Pastillas de freno SRAM orgánicas Guide/G2' AS nom, 1 AS cant
  UNION ALL SELECT 'Cassette Shimano Deore CS-M5100 11-51T' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Giro Aether Spherical' AS nom, 1 AS cant
  UNION ALL SELECT 'Guantes Specialized Body Geometry Sport Gel' AS nom, 1 AS cant
  UNION ALL SELECT 'Ciclocomputador Garmin Edge 540' AS nom, 2 AS cant
  UNION ALL SELECT 'Luz delantera Cateye AMPP 500' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente072@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Specialized Chamonix 2 MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Specialized Tarmac SL8 Sport' AS nom, 2 AS cant
  UNION ALL SELECT 'Luz delantera Cateye AMPP 500' AS nom, 1 AS cant
  UNION ALL SELECT 'Pedales Shimano PD-M520 SPD' AS nom, 1 AS cant
  UNION ALL SELECT 'Timbre Knog Oi Classic' AS nom, 1 AS cant
  UNION ALL SELECT 'Llanta Continental Grand Prix 5000 700x25' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente073@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Fox Speedframe MIPS' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente074@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Giro Aether Spherical' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente075@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Fox Proframe RS' AS nom, 3 AS cant
  UNION ALL SELECT 'Bomba de piso Topeak JoeBlow Sport III' AS nom, 1 AS cant
  UNION ALL SELECT 'Specialized Stumpjumper 15 Comp Alloy' AS nom, 1 AS cant
  UNION ALL SELECT 'Frenos hidráulicos Shimano MT200 (par)' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Giro Agilis MIPS' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente076@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Parches Park Tool GP-2' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Giro Aether Spherical' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente077@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Lazer Tonic KinetiCore' AS nom, 1 AS cant
  UNION ALL SELECT 'Specialized Stumpjumper 15 Comp Alloy' AS nom, 1 AS cant
  UNION ALL SELECT 'Desviador trasero Shimano Deore RD-M6100 12V' AS nom, 1 AS cant
  UNION ALL SELECT 'Timbre Knog Oi Classic' AS nom, 2 AS cant
  UNION ALL SELECT 'Cassette Shimano Deore CS-M5100 11-51T' AS nom, 2 AS cant
  UNION ALL SELECT 'Frenos hidráulicos Shimano MT200 (par)' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente078@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Disco de freno Shimano SM-RT56 180 mm' AS nom, 1 AS cant
  UNION ALL SELECT 'Cadena KMC X11' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente079@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Luz trasera Cateye Rapid Mini' AS nom, 2 AS cant
  UNION ALL SELECT 'Puños ODI Elite Pro Lock-On' AS nom, 2 AS cant
  UNION ALL SELECT 'Luz delantera Lezyne Lite Drive 1000XL' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Abus Pedelec 2.0' AS nom, 1 AS cant
  UNION ALL SELECT 'Llanta Schwalbe Marathon Plus 700x38' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Specialized Chamonix 2 MIPS' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente080@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Giro Register' AS nom, 2 AS cant
  UNION ALL SELECT 'Llanta Schwalbe Marathon Plus 700x38' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente081@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Giro Syntax MIPS' AS nom, 3 AS cant
  UNION ALL SELECT 'Bomba de piso Topeak JoeBlow Sport III' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Fox Proframe RS' AS nom, 2 AS cant
  UNION ALL SELECT 'Cadena KMC X11' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente082@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Giant Talon 2 29' AS nom, 2 AS cant
  UNION ALL SELECT 'Portacaramañola Elite Custom Race Plus' AS nom, 2 AS cant
  UNION ALL SELECT 'Cannondale Trail 6' AS nom, 3 AS cant
  UNION ALL SELECT 'Cadena KMC X11' AS nom, 1 AS cant
  UNION ALL SELECT 'Pastillas de freno Shimano B05S' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente083@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Biela Shimano Deore FC-M5100 32T' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Giro Tremor Child MIPS' AS nom, 1 AS cant
  UNION ALL SELECT 'Llanta Maxxis Minion DHF 29x2.50' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Abus Pedelec 2.0' AS nom, 3 AS cant
  UNION ALL SELECT 'Luz trasera Cateye Rapid Mini' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente084@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Cassette SRAM PG-1130 11-42T' AS nom, 3 AS cant
  UNION ALL SELECT 'Cassette Shimano Deore CS-M5100 11-51T' AS nom, 1 AS cant
  UNION ALL SELECT 'Multiherramienta Topeak Mini 20 Pro' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente085@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Caramañola Elite Fly 550 ml' AS nom, 1 AS cant
  UNION ALL SELECT 'Parches Park Tool GP-2' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente086@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Cadena KMC X11' AS nom, 2 AS cant
  UNION ALL SELECT 'Cassette SRAM PG-1130 11-42T' AS nom, 3 AS cant
  UNION ALL SELECT 'Specialized Tarmac SL8 Sport' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Bell Nomad 2 MIPS' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente087@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Giro Tremor Child MIPS' AS nom, 3 AS cant
  UNION ALL SELECT 'Ciclocomputador Wahoo ELEMNT Bolt V2' AS nom, 3 AS cant
  UNION ALL SELECT 'Multiherramienta Crankbrothers M19' AS nom, 1 AS cant
  UNION ALL SELECT 'Pastillas de freno Shimano B05S' AS nom, 1 AS cant
  UNION ALL SELECT 'Puños ODI Elite Pro Lock-On' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente088@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Specialized Sirrus 2.0' AS nom, 3 AS cant
  UNION ALL SELECT 'Cannondale Quick 4' AS nom, 1 AS cant
  UNION ALL SELECT 'Specialized Tarmac SL8 Sport' AS nom, 2 AS cant
  UNION ALL SELECT 'Desviador trasero Shimano 105 RD-R7000 SS' AS nom, 2 AS cant
  UNION ALL SELECT 'Scott Aspect 950' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente089@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Fox Speedframe MIPS' AS nom, 3 AS cant
  UNION ALL SELECT 'Pastillas de freno SRAM orgánicas Guide/G2' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente090@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Rodillo Elite Novo Force' AS nom, 1 AS cant
  UNION ALL SELECT 'Mongoose Legion L20' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente091@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Giro Fixture MIPS II' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente092@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Portacaramañola Elite Custom Race Plus' AS nom, 3 AS cant
  UNION ALL SELECT 'Llanta Maxxis Minion DHF 29x2.50' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente093@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Bell Formula MIPS' AS nom, 3 AS cant
  UNION ALL SELECT 'Cadena KMC X11' AS nom, 1 AS cant
  UNION ALL SELECT 'Ciclocomputador Wahoo ELEMNT Bolt V2' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente094@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Portacaramañola Elite Custom Race Plus' AS nom, 2 AS cant
  UNION ALL SELECT 'Specialized Sirrus 2.0' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Giro Tremor Child MIPS' AS nom, 1 AS cant
  UNION ALL SELECT 'Cannondale Quick 4' AS nom, 1 AS cant
  UNION ALL SELECT 'Cadena KMC X11' AS nom, 2 AS cant
  UNION ALL SELECT 'Trek Marlin 5' AS nom, 3 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente095@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Specialized Chamonix 2 MIPS' AS nom, 1 AS cant
  UNION ALL SELECT 'Luz delantera Cateye AMPP 500' AS nom, 2 AS cant
  UNION ALL SELECT 'Caramañola Elite Fly 550 ml' AS nom, 3 AS cant
  UNION ALL SELECT 'Brompton C Line Explore' AS nom, 2 AS cant
  UNION ALL SELECT 'Cadena Shimano SLX CN-M7100 12V' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Giro Agilis MIPS' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente096@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Bell Formula MIPS' AS nom, 1 AS cant
  UNION ALL SELECT 'Cámara Continental MTB 29 válvula presta' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente097@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Pastillas de freno Shimano B05S' AS nom, 3 AS cant
  UNION ALL SELECT 'Guantes Specialized Body Geometry Sport Gel' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente098@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Ciclocomputador Wahoo ELEMNT Bolt V2' AS nom, 3 AS cant
  UNION ALL SELECT 'Casco Giro Aether Spherical' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco Lazer Tonic KinetiCore' AS nom, 1 AS cant
  UNION ALL SELECT 'Soporte de celular Quad Lock Out Front Mount' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente099@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Casco Giro Syntax MIPS' AS nom, 1 AS cant
  UNION ALL SELECT 'Cannondale CAAD Optimo 1' AS nom, 1 AS cant
  UNION ALL SELECT 'Specialized Stumpjumper 15 Comp Alloy' AS nom, 2 AS cant
  UNION ALL SELECT 'Ciclocomputador Garmin Edge 540' AS nom, 1 AS cant
  UNION ALL SELECT 'Brompton C Line Explore' AS nom, 2 AS cant
  UNION ALL SELECT 'Juego de dirección Cane Creek 40 ZS44/EC44' AS nom, 1 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;
INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = 'cliente100@bikestore.test';
SET @c := LAST_INSERT_ID();
INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (
  SELECT 'Cannondale Quick 4' AS nom, 1 AS cant
  UNION ALL SELECT 'Casco Fox Speedframe MIPS' AS nom, 2 AS cant
  UNION ALL SELECT 'Casco POC Ventral Air MIPS' AS nom, 3 AS cant
  UNION ALL SELECT 'Ciclocomputador Wahoo ELEMNT Bolt V2' AS nom, 2 AS cant
  UNION ALL SELECT 'Multiherramienta Crankbrothers M19' AS nom, 2 AS cant
) v ON v.nom = p.nombre_producto;
UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;

COMMIT;
SET SQL_SAFE_UPDATES = @bs_safe_updates;

