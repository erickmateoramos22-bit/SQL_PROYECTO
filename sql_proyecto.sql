/*
  Script SQL para XAMPP MySQL (MariaDB 10.4.x)
  Proyecto: STREETWISE (según IEEE 830)
  Características solicitadas:
    - Charset: utf8mb4 / collation: utf8mb4_spanish_ci (soporta ñ y tildes)
    - Zona horaria por defecto: -05:00
    - Comprobaciones de existencia antes de crear objetos
    - No eliminar en cascada (ON DELETE RESTRICT)
    - Normalizado hasta 3FN
    - Comentarios por línea explicando cada instrucción
    - Buenas prácticas / optimización (índices, tipos adecuados, Engine InnoDB)

  NOTA: Para ejecutar en XAMPP/MySQL, pegar todo el contenido en el cliente (phpMyAdmin o mysql CLI).
*/

-- ==========================
-- 1) Ajustes de sesión y creación de la base de datos
-- ==========================
SET @tz := '-05:00'; -- zona horaria solicitada
-- Establece la zona horaria de la sesión (no persiste entre reinicios de servidor)
SET time_zone = @tz; -- establece zona horaria de la sesión actual

-- Crear base de datos si no existe con collation español y utf8mb4
CREATE DATABASE IF NOT EXISTS `streetwise_db`
  /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_spanish_ci */; -- asegura soporte de ñ y tildes

-- Usar la base de datos creada
USE `streetwise_db`;

-- ==========================
-- 2) Tablas principales (normalizadas hasta 3FN)
-- ==========================

-- 2.1 Tabla roles (mantiene tipos de usuarios: admin, cliente)
CREATE TABLE IF NOT EXISTS `roles` (
  `role_id` TINYINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: identificador único de rol',
  `name` VARCHAR(30) NOT NULL COMMENT 'Nombre del rol, ej. admin, cliente',
  `description` VARCHAR(255) DEFAULT NULL COMMENT 'Descripción del rol',
  PRIMARY KEY (`role_id`), -- PK única
  UNIQUE KEY `ux_roles_name` (`name`) -- índice único para evitar duplicados en nombre
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Roles de usuario (1:N con usuarios)';

-- 2.2 Tabla users (clientes y administradores)
CREATE TABLE IF NOT EXISTS `users` (
  `user_id` INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: identificador único de usuario',
  `role_id` TINYINT UNSIGNED NOT NULL COMMENT 'FK -> roles.role_id (relación muchos usuarios a un rol)',
  `first_name` VARCHAR(60) NOT NULL COMMENT 'Nombre(s) del usuario',
  `last_name` VARCHAR(60) NOT NULL COMMENT 'Apellido(s) del usuario',
  `email` VARCHAR(150) NOT NULL COMMENT 'Correo electrónico (único)',
  `password_hash` VARCHAR(255) NOT NULL COMMENT 'Hash seguro de contraseña (bcrypt/argon2 recomendado)',
  `phone` VARCHAR(25) DEFAULT NULL COMMENT 'Teléfono de contacto',
  `is_active` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=activo,0=desactivado',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Fecha de creación',
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Fecha última modificación',
  PRIMARY KEY (`user_id`),
  UNIQUE KEY `ux_users_email` (`email`), -- índice único sobre email
  KEY `fk_users_role_idx` (`role_id`), -- índice para la FK y consultas por rol
  CONSTRAINT `fk_users_role` FOREIGN KEY (`role_id`) REFERENCES `roles`(`role_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Usuarios del sistema (clientes y administradores)';

-- 2.3 Tabla categories (categorías de producto)
CREATE TABLE IF NOT EXISTS `categories` (
  `category_id` SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: id categoría',
  `name` VARCHAR(100) NOT NULL COMMENT 'Nombre de la categoría',
  `slug` VARCHAR(120) NOT NULL COMMENT 'Slug para URLs (índice)',
  `description` TEXT DEFAULT NULL COMMENT 'Descripción de la categoría',
  `parent_id` SMALLINT UNSIGNED DEFAULT NULL COMMENT 'Autorreferencia para subcategorías (FK a categories)',
  PRIMARY KEY (`category_id`),
  UNIQUE KEY `ux_categories_slug` (`slug`),
  KEY `idx_categories_parent` (`parent_id`),
  CONSTRAINT `fk_categories_parent` FOREIGN KEY (`parent_id`) REFERENCES `categories`(`category_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Categorías y subcategorías de productos';

-- 2.4 Tabla products (productos)
CREATE TABLE IF NOT EXISTS `products` (
  `product_id` INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: id producto',
  `category_id` SMALLINT UNSIGNED NOT NULL COMMENT 'FK -> categories.category_id (producto pertenece a 1 categoría)',
  `sku` VARCHAR(60) NOT NULL COMMENT 'SKU único del producto',
  `name` VARCHAR(150) NOT NULL COMMENT 'Nombre del producto',
  `description` TEXT DEFAULT NULL COMMENT 'Descripción detallada',
  `price` DECIMAL(10,2) NOT NULL COMMENT 'Precio actual (sin aplicar descuentos)',
  `stock` INT NOT NULL DEFAULT 0 COMMENT 'Cantidad en inventario',
  `is_active` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=activo para venta',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`product_id`),
  UNIQUE KEY `ux_products_sku` (`sku`),
  KEY `idx_products_category` (`category_id`),
  CONSTRAINT `fk_products_category` FOREIGN KEY (`category_id`) REFERENCES `categories`(`category_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Catálogo de productos';

-- 2.5 Tabla product_images (varias imágenes por producto)
CREATE TABLE IF NOT EXISTS `product_images` (
  `image_id` INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: id imagen',
  `product_id` INT UNSIGNED NOT NULL COMMENT 'FK -> products.product_id (1 producto puede tener muchas imágenes)',
  `url` VARCHAR(300) NOT NULL COMMENT 'Ruta/URL de la imagen',
  `alt_text` VARCHAR(150) DEFAULT NULL COMMENT 'Texto alternativo',
  `is_primary` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1=imagen principal',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`image_id`),
  KEY `idx_product_images_product` (`product_id`),
  CONSTRAINT `fk_product_images_product` FOREIGN KEY (`product_id`) REFERENCES `products`(`product_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Imágenes asociadas a productos';

-- 2.6 Tabla product_variants (tallas/colores como variantes)
CREATE TABLE IF NOT EXISTS `product_variants` (
  `variant_id` INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: id variante',
  `product_id` INT UNSIGNED NOT NULL COMMENT 'FK -> products.product_id (muchas variantes por producto)',
  `sku` VARCHAR(80) DEFAULT NULL COMMENT 'SKU variante (opcional)',
  `size` VARCHAR(30) DEFAULT NULL COMMENT 'Talla ej. S, M, L',
  `color` VARCHAR(50) DEFAULT NULL COMMENT 'Color ej. negro',
  `price` DECIMAL(10,2) DEFAULT NULL COMMENT 'Precio específico variante (si aplica)',
  `stock` INT NOT NULL DEFAULT 0 COMMENT 'Stock por variante',
  PRIMARY KEY (`variant_id`),
  KEY `idx_variant_product` (`product_id`),
  CONSTRAINT `fk_variant_product` FOREIGN KEY (`product_id`) REFERENCES `products`(`product_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Variantes de producto (talla, color)';

-- 2.7 Tabla coupons (descuentos / promociones)
CREATE TABLE IF NOT EXISTS `coupons` (
  `coupon_id` INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: id cupón',
  `code` VARCHAR(50) NOT NULL COMMENT 'Código que usuario aplica',
  `description` VARCHAR(255) DEFAULT NULL COMMENT 'Descripción del cupón',
  `discount_percent` DECIMAL(5,2) DEFAULT NULL COMMENT 'Descuento en porcentaje (0-100)',
  `discount_amount` DECIMAL(10,2) DEFAULT NULL COMMENT 'Descuento en valor fijo',
  `valid_from` DATETIME DEFAULT NULL COMMENT 'Fecha inicio vigencia',
  `valid_until` DATETIME DEFAULT NULL COMMENT 'Fecha fin vigencia',
  `active` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=activo',
  PRIMARY KEY (`coupon_id`),
  UNIQUE KEY `ux_coupons_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Cupones y promociones';

-- 2.8 Tabla carts (carrito por usuario, un carrito activo por usuario)
CREATE TABLE IF NOT EXISTS `carts` (
  `cart_id` INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: id carrito',
  `user_id` INT UNSIGNED NOT NULL COMMENT 'FK -> users.user_id (carrito pertenece a 1 usuario)',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Creación del carrito',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Última actualización',
  PRIMARY KEY (`cart_id`),
  UNIQUE KEY `ux_carts_user` (`user_id`) COMMENT '1:1 lógico usuario-carrito activo',
  KEY `idx_carts_user` (`user_id`),
  CONSTRAINT `fk_carts_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Carritos de compra (un carrito activo por usuario)';

-- 2.9 Tabla cart_items (items dentro del carrito)
CREATE TABLE IF NOT EXISTS `cart_items` (
  `cart_item_id` INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: id item en carrito',
  `cart_id` INT UNSIGNED NOT NULL COMMENT 'FK -> carts.cart_id (muchos items por carrito)',
  `variant_id` INT UNSIGNED NOT NULL COMMENT 'FK -> product_variants.variant_id (la variante seleccionada)',
  `quantity` SMALLINT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Cantidad deseada',
  `unit_price` DECIMAL(10,2) NOT NULL COMMENT 'Precio unitario en el momento de agregar',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`cart_item_id`),
  KEY `idx_cart_items_cart` (`cart_id`),
  KEY `idx_cart_items_variant` (`variant_id`),
  CONSTRAINT `fk_cart_items_cart` FOREIGN KEY (`cart_id`) REFERENCES `carts`(`cart_id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_cart_items_variant` FOREIGN KEY (`variant_id`) REFERENCES `product_variants`(`variant_id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `ux_cart_variant_unique` UNIQUE (`cart_id`,`variant_id`) -- evita duplicar la misma variante en un carrito
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Líneas (items) del carrito';

-- 2.10 Tabla orders (pedidos)
CREATE TABLE IF NOT EXISTS `orders` (
  `order_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: id del pedido',
  `user_id` INT UNSIGNED NOT NULL COMMENT 'FK -> users.user_id (pedido hecho por usuario)',
  `status` VARCHAR(30) NOT NULL DEFAULT 'pendiente' COMMENT 'Estado del pedido: pendiente, confirmado, enviado, entregado, cancelado',
  `coupon_id` INT UNSIGNED DEFAULT NULL COMMENT 'FK opcional a coupons',
  `subtotal` DECIMAL(12,2) NOT NULL COMMENT 'Subtotal antes de impuestos y descuentos',
  `tax` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'Impuestos aplicados',
  `discount` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'Valor total descontado',
  `total` DECIMAL(12,2) NOT NULL COMMENT 'Total a pagar',
  `shipping_address` VARCHAR(500) NOT NULL COMMENT 'Dirección de envío completa',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`order_id`),
  KEY `idx_orders_user` (`user_id`),
  KEY `idx_orders_coupon` (`coupon_id`),
  CONSTRAINT `fk_orders_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_orders_coupon` FOREIGN KEY (`coupon_id`) REFERENCES `coupons`(`coupon_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Pedidos realizados por usuarios';

-- 2.11 Tabla order_items (líneas de pedido)
CREATE TABLE IF NOT EXISTS `order_items` (
  `order_item_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: id línea pedido',
  `order_id` BIGINT UNSIGNED NOT NULL COMMENT 'FK -> orders.order_id (muchas líneas por pedido)',
  `variant_id` INT UNSIGNED NOT NULL COMMENT 'FK -> product_variants.variant_id',
  `quantity` SMALLINT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Cantidad comprada',
  `unit_price` DECIMAL(10,2) NOT NULL COMMENT 'Precio unitario al momento de la compra',
  PRIMARY KEY (`order_item_id`),
  KEY `idx_order_items_order` (`order_id`),
  KEY `idx_order_items_variant` (`variant_id`),
  CONSTRAINT `fk_order_items_order` FOREIGN KEY (`order_id`) REFERENCES `orders`(`order_id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_order_items_variant` FOREIGN KEY (`variant_id`) REFERENCES `product_variants`(`variant_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Líneas de los pedidos (historial)';

-- 2.12 Tabla shipments (envíos por pedido)
CREATE TABLE IF NOT EXISTS `shipments` (
  `shipment_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: id envío',
  `order_id` BIGINT UNSIGNED NOT NULL COMMENT 'FK -> orders.order_id (1:N: un pedido puede tener varios envíos)',
  `carrier` VARCHAR(100) DEFAULT NULL COMMENT 'Empresa de mensajería',
  `tracking_number` VARCHAR(120) DEFAULT NULL COMMENT 'Número de seguimiento',
  `status` VARCHAR(50) NOT NULL DEFAULT 'pendiente' COMMENT 'Estado del envío',
  `shipped_at` DATETIME DEFAULT NULL COMMENT 'Fecha envío',
  `delivered_at` DATETIME DEFAULT NULL COMMENT 'Fecha entrega',
  PRIMARY KEY (`shipment_id`),
  KEY `idx_shipments_order` (`order_id`),
  CONSTRAINT `fk_shipments_order` FOREIGN KEY (`order_id`) REFERENCES `orders`(`order_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Información de envíos y seguimiento';

-- 2.13 Tabla invoices (facturas)
CREATE TABLE IF NOT EXISTS `invoices` (
  `invoice_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: id factura',
  `order_id` BIGINT UNSIGNED NOT NULL COMMENT 'FK -> orders.order_id (1:1 relación lógica con order)',
  `invoice_number` VARCHAR(60) NOT NULL COMMENT 'Número de factura único',
  `issued_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Fecha emisión',
  `amount` DECIMAL(12,2) NOT NULL COMMENT 'Valor facturado',
  PRIMARY KEY (`invoice_id`),
  UNIQUE KEY `ux_invoices_number` (`invoice_number`),
  KEY `idx_invoices_order` (`order_id`),
  CONSTRAINT `fk_invoices_order` FOREIGN KEY (`order_id`) REFERENCES `orders`(`order_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Facturas generadas para pedidos';

-- 2.14 Tabla contact_messages (mensajes de contacto/soporte)
CREATE TABLE IF NOT EXISTS `contact_messages` (
  `message_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: id mensaje',
  `user_id` INT UNSIGNED DEFAULT NULL COMMENT 'FK opcional -> users.user_id (si está registrado)',
  `name` VARCHAR(120) NOT NULL COMMENT 'Nombre remitente',
  `email` VARCHAR(150) NOT NULL COMMENT 'Email remitente',
  `subject` VARCHAR(200) NOT NULL COMMENT 'Asunto del mensaje',
  `message` TEXT NOT NULL COMMENT 'Contenido del mensaje',
  `status` VARCHAR(30) NOT NULL DEFAULT 'pendiente' COMMENT 'Estado: pendiente, en_proceso, resuelto',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`message_id`),
  KEY `idx_contact_user` (`user_id`),
  CONSTRAINT `fk_contact_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Mensajes de contacto y soporte';

-- 2.15 Tabla audit_logs (registro de actividad para seguridad / auditoría)
CREATE TABLE IF NOT EXISTS `audit_logs` (
  `log_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK: id log',
  `user_id` INT UNSIGNED DEFAULT NULL COMMENT 'FK opcional -> users.user_id',
  `event_type` VARCHAR(100) NOT NULL COMMENT 'Tipo de evento: login, update_product, delete_order, etc.',
  `description` TEXT DEFAULT NULL COMMENT 'Descripción del evento',
  `ip_address` VARCHAR(45) DEFAULT NULL COMMENT 'IP (IPv4/IPv6)',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`log_id`),
  KEY `idx_audit_user` (`user_id`),
  CONSTRAINT `fk_audit_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci COMMENT='Registro de logs para auditoría y trazabilidad';

-- ==========================
-- 3) Índices adicionales y recomendaciones de rendimiento
-- ==========================
-- Índices compuestos u otros según queries habituales (búsqueda catálogo, historial pedidos)
ALTER TABLE `products` ADD KEY `idx_products_name_price` (`name`(80), `price`); -- ayuda búsquedas por nombre y orden por precio
ALTER TABLE `orders` ADD KEY `idx_orders_status_created` (`status`, `created_at`); -- consultas por estado y fecha

-- ==========================
-- 4) Datos ficticios para verificación (INSERTS)
-- ==========================

-- 4.1 Poblar roles
INSERT INTO `roles` (`name`,`description`) VALUES
  ('admin','Administrador del sistema con todos los privilegios'),
  ('cliente','Usuario final que compra en la plataforma')
ON DUPLICATE KEY UPDATE `name` = `name`; -- evita duplicados si ya existen

-- 4.2 Usuarios de prueba (contraseñas son hashes ficticios, cambiar por reales en producción)
INSERT INTO `users` (`role_id`,`first_name`,`last_name`,`email`,`password_hash`,`phone`) VALUES
  (1,'Andres','Gutierrez','andres.gutierrez@example.com','$2y$12$examplehashadmin','+571300000001'),
  (2,'Laura','Castellanos','laura.castellanos@example.com','$2y$12$examplehashuser','+571300000002'),
  (2,'Mateo','Ramos','mateo.ramos@example.com','$2y$12$examplehashuser2','+571300000003')
ON DUPLICATE KEY UPDATE `email` = `email`;

-- 4.3 Categorías de ejemplo
INSERT INTO `categories` (`name`,`slug`,`description`,`parent_id`) VALUES
  ('Hombres','hombres','Ropa para hombres',NULL),
  ('Mujeres','mujeres','Ropa para mujeres',NULL),
  ('Niños','ninos','Ropa para niños',NULL),
  ('Camisetas','camisetas','Camisetas y polos',1)
ON DUPLICATE KEY UPDATE `slug` = `slug`;

-- 4.4 Productos de ejemplo
INSERT INTO `products` (`category_id`,`sku`,`name`,`description`,`price`,`stock`) VALUES
  (1,'SW-TSHIRT-BLK-001','Camiseta básica negra','Camiseta 100% algodón, color negro.',29.90,120),
  (2,'SW-DRESS-RED-001','Vestido verano rojo','Vestido ligero para temporada de verano.',79.50,30),
  (1,'SW-JEANS-BLU-001','Jean clásico azul','Pantalón jean clásico corte recto.',59.99,50)
ON DUPLICATE KEY UPDATE `sku` = `sku`;

-- 4.5 Variantes para el primer producto (tallas y colores)
-- Encontrar product_id del producto 'Camiseta básica negra'
SET @p1 := (SELECT product_id FROM products WHERE sku = 'SW-TSHIRT-BLK-001' LIMIT 1);
INSERT INTO `product_variants` (`product_id`,`sku`,`size`,`color`,`price`,`stock`) VALUES
  (@p1,'SW-TSHIRT-BLK-001-S','S','negro',29.90,30),
  (@p1,'SW-TSHIRT-BLK-001-M','M','negro',29.90,50),
  (@p1,'SW-TSHIRT-BLK-001-L','L','negro',29.90,40)
ON DUPLICATE KEY UPDATE `sku` = `sku`;

-- 4.6 Imágenes de producto
INSERT INTO `product_images` (`product_id`,`url`,`alt_text`,`is_primary`) VALUES
  (@p1,'/images/products/tshirt_black_main.jpg','Camiseta negra vista frontal',1),
  (@p1,'/images/products/tshirt_black_back.jpg','Camiseta negra vista posterior',0)
ON DUPLICATE KEY UPDATE `url` = `url`;

-- 4.7 Cupón de ejemplo
INSERT INTO `coupons` (`code`,`description`,`discount_percent`,`valid_from`,`valid_until`) VALUES
  ('SUMMER10','10% descuento temporada verano',10.00, NOW(), DATE_ADD(NOW(), INTERVAL 30 DAY))
ON DUPLICATE KEY UPDATE `code` = `code`;

-- 4.8 Crear carrito para el usuario Mateo (ejemplo de uso de FK)
SET @mateo := (SELECT user_id FROM users WHERE email='mateo.ramos@example.com' LIMIT 1);
INSERT INTO `carts` (`user_id`) VALUES (@mateo) ON DUPLICATE KEY UPDATE `user_id` = `user_id`;
SET @cart := (SELECT cart_id FROM carts WHERE user_id = @mateo LIMIT 1);

-- 4.9 Agregar un item al carrito (ej. variante M de la camiseta)
SET @variant_m := (SELECT variant_id FROM product_variants WHERE sku LIKE 'SW-TSHIRT-BLK-001-M' LIMIT 1);
INSERT INTO `cart_items` (`cart_id`,`variant_id`,`quantity`,`unit_price`) VALUES
  (@cart, @variant_m, 2, (SELECT COALESCE(price, (SELECT price FROM products WHERE product_id = product_variants.product_id LIMIT 1)) FROM product_variants WHERE variant_id = @variant_m))
ON DUPLICATE KEY UPDATE `quantity` = VALUES(`quantity`), `unit_price` = VALUES(`unit_price`);

-- 4.10 Simular confirmación de pedido (crear order desde carrito)
-- NOTA: En un flujo real esto se haría en transacción con verificación de stock, pago, etc.
INSERT INTO `orders` (`user_id`,`status`,`coupon_id`,`subtotal`,`tax`,`discount`,`total`,`shipping_address`)
VALUES
  (@mateo,'confirmado',(SELECT coupon_id FROM coupons WHERE code='SUMMER10' LIMIT 1), 59.80, 11.36, 5.98, 65.18, 'Calle Falsa 123, Bogotá, Colombia')
;
SET @order := LAST_INSERT_ID();

-- Insertar líneas del pedido basadas en el carrito (ejemplo simple para la variante)
INSERT INTO `order_items` (`order_id`,`variant_id`,`quantity`,`unit_price`)
VALUES
  (@order, @variant_m, 2, (SELECT price FROM product_variants WHERE variant_id = @variant_m LIMIT 1))
;

-- 4.11 Crear factura para el pedido
INSERT INTO `invoices` (`order_id`,`invoice_number`,`amount`) VALUES
  (@order, CONCAT('INV-',LPAD(@order,8,'0')), (SELECT `total` FROM orders WHERE order_id = @order))
;

-- 4.12 Crear un envío asociado al pedido
INSERT INTO `shipments` (`order_id`,`carrier`,`tracking_number`,`status`,`shipped_at`) VALUES
  (@order,'EnvíosExpress','TRK123456789','en_proceso', NOW())
;

-- 4.13 Mensaje de contacto de ejemplo
INSERT INTO `contact_messages` (`user_id`,`name`,`email`,`subject`,`message`) VALUES
  (@mateo,'Mateo Ramos','mateo.ramos@example.com','Consulta sobre talla','¿La talla M corresponde a 38-40?')
;

-- 4.14 Log de auditoría
INSERT INTO `audit_logs` (`user_id`,`event_type`,`description`,`ip_address`) VALUES
  (@mateo,'create_order',CONCAT('Pedido creado id=', @order),'190.12.34.56')
;

-- ==========================
-- 5) Restricciones y buenas prácticas aplicadas
-- ==========================
-- - Todas las FKs usan ON DELETE RESTRICT para evitar borrados en cascada accidentales.
-- - Se usan índices en columnas consultadas frecuentemente (email, sku, status, created_at).
-- - Columnas con texto corto usan VARCHAR con longitudes razonables para ahorrar espacio.
-- - Engine InnoDB para soportar transacciones y FK.
-- - Collation utf8mb4_spanish_ci para soportar caracteres en español.
-- - Se sugiere implementar procedimientos almacenados/transactions en operaciones críticas (checkout).

-- ==========================
-- 6) MER (modelo entidad-relación) - Notación textual / mermaid para visualizar
-- ==========================
/*
  Diagrama ER en formato mermaid (puede pegarse en un renderizador compatible - p.ej. https://mermaid.live)

  ```mermaid
  erDiagram
    ROLES ||--o{ USERS : has
    USERS ||--o{ CARTS : owns
    USERS ||--o{ ORDERS : places
    USERS ||--o{ CONTACT_MESSAGES : sends
    USERS ||--o{ AUDIT_LOGS : generates

    CATEGORIES ||--o{ PRODUCTS : contains
    PRODUCTS ||--o{ PRODUCT_VARIANTS : has
    PRODUCTS ||--o{ PRODUCT_IMAGES : has
    PRODUCT_VARIANTS ||--o{ CART_ITEMS : referenced_by
    CARTS ||--o{ CART_ITEMS : contains

    ORDERS ||--o{ ORDER_ITEMS : composed_of
    ORDERS ||--o{ SHIPMENTS : has
    ORDERS ||--|| INVOICES : billed_by
    COUPONS ||--o{ ORDERS : applied_to

  ```

  Leyenda de cardinalidades usadas en el script:
    - 1:N representado como PK ||--o{ FK
    - 1:1 representado como PK ||--|| FK (ej. invoices <> orders lógica)
*/

-- ==========================
-- 7) Lista final de relaciones y campos relacionados (se solicita al final del script)
-- ==========================
/*
  Relaciones (tipo y campos relacionados):

  1) roles (1) --- (N) users
     roles.role_id -> users.role_id
     Tipo: 1:N

  2) users (1) --- (1) carts
     users.user_id -> carts.user_id
     Tipo: 1:1 (lógica: un carrito activo por usuario). Implementado con UNIQUE(carts.user_id)

  3) users (1) --- (N) orders
     users.user_id -> orders.user_id
     Tipo: 1:N

  4) users (1) --- (N) contact_messages
     users.user_id -> contact_messages.user_id
     Tipo: 1:N

  5) users (1) --- (N) audit_logs
     users.user_id -> audit_logs.user_id
     Tipo: 1:N

  6) categories (1) --- (N) products
     categories.category_id -> products.category_id
     Tipo: 1:N

  7) categories (1) --- (N) categories  (autorreferencia)
     categories.category_id -> categories.parent_id
     Tipo: 1:N (subcategorías)

  8) products (1) --- (N) product_images
     products.product_id -> product_images.product_id
     Tipo: 1:N

  9) products (1) --- (N) product_variants
     products.product_id -> product_variants.product_id
     Tipo: 1:N

 10) carts (1) --- (N) cart_items
     carts.cart_id -> cart_items.cart_id
     Tipo: 1:N

 11) product_variants (1) --- (N) cart_items
     product_variants.variant_id -> cart_items.variant_id
     Tipo: 1:N

 12) orders (1) --- (N) order_items
     orders.order_id -> order_items.order_id
     Tipo: 1:N

 13) product_variants (1) --- (N) order_items
     product_variants.variant_id -> order_items.variant_id
     Tipo: 1:N

 14) orders (1) --- (N) shipments
     orders.order_id -> shipments.order_id
     Tipo: 1:N

 15) orders (1) --- (1) invoices (lógica)
     orders.order_id -> invoices.order_id
     Tipo: 1:1 (factura por pedido) implementado sin forzar UNIQUE en orders, pero invoices.invoice_number es UNIQUE

 16) coupons (1) --- (N) orders
     coupons.coupon_id -> orders.coupon_id
     Tipo: 1:N

  Todas las FK usan ON DELETE RESTRICT para evitar borrados en cascada accidental.
*/

-- FIN DEL SCRIPT
