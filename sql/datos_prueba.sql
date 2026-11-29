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
