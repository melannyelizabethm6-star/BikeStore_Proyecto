# Bike Store - Backend y Frontend

Este es el proyecto Bike Store, una tienda de bicicletas que hicimos para el SENA (ADSO).
El backend es una API hecha con Node.js, Express y MySQL. El frontend está hecho con **React** (con Vite y Tailwind) en la carpeta `../frontend`. Se compila a `frontend/dist` y el mismo servidor lo abre en `http://localhost:3000`.

La base de datos la hicimos siguiendo nuestro ER, MER y diccionario de datos (9 tablas y 8 relaciones, sin ciclos cerrados). Las contraseñas y la respuesta de la pregunta personal se guardan cifradas con bcrypt y para las sesiones usamos JWT.

Equipo: Melanny Elizabeth Martinez Delgado, Jose Luis Caicedo Vergara y Gaby Alejandra Gamboa.

## 1. Qué se necesita

- Node.js 18 o más nuevo (lo probamos con Node 22 y 24).
- MySQL 8 o más nuevo (lo probamos con MySQL 8 y 9.7). Puede ser con Workbench o por consola.
- Un navegador actualizado. Tailwind, React y los iconos (lucide-react) ya van dentro de la compilación; solo la letra Inter y las fotos de la portada se cargan de internet.
- VS Code con la extensión Ramcrack Request, que es la que usamos para probar la API.

## 2. Cómo están organizadas las carpetas

```
frontend/                     # la tienda web en React (se abre en http://localhost:3000)
├── index.html                # página base: pantalla de carga y <div id="root">
├── package.json              # React 18, Vite 6, Tailwind 3.4 y lucide-react
├── vite.config.js            # en desarrollo manda /api y /uploads al backend (puerto 3000)
├── tailwind.config.js        # colores de la marca y modo oscuro
├── public/img/productos/     # imágenes de ejemplo por categoría
├── dist/                     # tienda ya compilada (la sirve Express); se genera con npm run build
└── src/
    ├── main.jsx, App.jsx     # arranque y estructura (cabecera, vista, ventanas, pie)
    ├── store.jsx             # estado global: sesión, carrito, filtros, vistas y avisos
    ├── styles.css            # estilos propios (modo claro y oscuro)
    ├── lib/                  # api.js (fetch + token) y formato.js (pesos, fechas, validaciones)
    ├── components/           # cabecera, pie, producto, carrito, cuenta, pago y factura, legal
    ├── views/                # Inicio, Catálogo y Mis pedidos
    └── admin/                # tablero, informes, productos, categorías y usuarios
sql/                          # está afuera de backend/
└── bikestore_completo.sql    # crea la base de datos y la llena con todos los datos
backend/
├── server.js                 # arranca el servidor (revisa la BD, crea el admin y escucha en el 3000)
├── package.json
├── .env.example              # se copia como .env
├── src/
│   ├── app.js
│   ├── config/               # env.js y db.js
│   ├── routes/               # auth, catalogo, carrito, pedido y admin
│   ├── controllers/
│   ├── services/             # aquí están las reglas del negocio
│   ├── middlewares/          # token y roles, subida de imágenes y errores
│   ├── startup/seedAdmin.js  # crea el administrador la primera vez
│   └── utils/
├── uploads/productos/        # fotos que suba el admin como archivo (se ven en /uploads/...); en git va vacía
├── tests/api-smoke.js        # prueba automática de toda la API
└── docs/ramcrack.md          # guía más detallada de las pruebas con Ramcrack
```

## 3. Cómo ponerlo a funcionar

### Paso 1: crear la base de datos

Todo está en un solo archivo: `sql/bikestore_completo.sql`. Ese archivo crea la base de datos con sus 9 tablas y la deja llena con todo: las preguntas personales, los métodos de pago, las 4 categorías, 80 productos y 100 clientes con su carrito.

En Workbench: File, Open SQL Script, se escoge `bikestore_completo.sql` y se ejecuta todo con el rayo.

Por consola, parados en la carpeta principal del proyecto (`bike_store`):

```bash
mysql -u root -p --default-character-set=utf8mb4 < sql/bikestore_completo.sql
```

Si en PowerShell sale que `mysql` no se reconoce, toca poner la ruta completa del programa (cambie la versión por la suya):

```powershell
Get-Content -Raw -Encoding UTF8 sql\bikestore_completo.sql | & "C:\Program Files\MySQL\MySQL Server 9.7\bin\mysql.exe" -u root -p --default-character-set=utf8mb4
```

Ojo: este archivo borra la base `bikestore` y la vuelve a crear. También funciona si Workbench tiene activado el Safe Updates mode, porque el script lo apaga mientras corre y lo vuelve a prender al final.

Datos que quedan para probar:

- Clientes desde `cliente001@bikestore.test` hasta `cliente100@bikestore.test`. Todos tienen la contraseña `Cliente123*` y la respuesta `bikestore`. Uno de cada 10 está inactivo.
- 80 productos que existen de verdad, 20 por categoría: bicicletas (Specialized, Trek, Giant, Scott, Cannondale, GW, Brompton, Mongoose y GT), cascos (Giro, Bell, Specialized, Fox, POC, Kask, Lazer y Abus), accesorios (luces, GPS, bombas, herramientas, candados y más) y repuestos (llantas, cadenas, cassettes, frenos, desviadores y más).
- En las bicicletas el tipo va al inicio de la descripción, por ejemplo "Tipo: Montaña (MTB)", "Tipo: Ruta", "Tipo: Urbana" o "Tipo: BMX". Así se ve en el detalle del producto sin cambiar las categorías.
- Cada producto tiene su foto como **enlace https** de una tienda en línea (se guarda en `imagen_producto`). No hay fotos de los productos en `uploads/`. Se cambian desde Administración, Productos, Actualizar.
- El único administrador es el que se crea con el `.env` (paso 3).

### Paso 2: configurar el .env

Se copia el archivo `.env.example` con el nombre `.env`:

```bash
cp .env.example .env        # en Windows: copy .env.example .env
```

Luego se abre el `.env` y en `DB_PASSWORD=` se pone la contraseña de su MySQL. Lo demás se puede dejar igual.

### Paso 3: instalar y arrancar

```bash
npm i
npm run dev
```

Si todo está bien sale el mensaje `Bike Store API lista en http://localhost:3000`. Para comprobarlo abra `http://localhost:3000/api/health` y debe salir `{"ok":true,...}`.

El administrador se crea solo cuando el servidor arranca por primera vez. Por defecto es `admin@bikestore.com` con la contraseña `Admin123*`, pero se puede cambiar en el `.env`.

Si sale un error de conexión, revise el usuario y la contraseña del `.env` y que sí haya ejecutado `sql/bikestore_completo.sql`.

### Paso 4: abrir la tienda

Con el servidor prendido abra `http://localhost:3000` en el navegador. La tienda compilada ya viene en `frontend/dist`, así que no hace falta nada más.

Si cambia algo del frontend (carpeta `frontend/src`), vuelva a compilarlo:

```bash
cd ../frontend
npm i            # solo la primera vez
npm run build    # deja la tienda nueva en frontend/dist
```

Para trabajar en el frontend viendo los cambios al instante, con el backend prendido ejecute `npm run dev` dentro de `frontend` y abra `http://localhost:5173`. Si falta `frontend/dist`, `http://localhost:3000` muestra un aviso para compilar.

Ya no se usa Live Server: React necesita compilarse.

### Paso 5 (opcional): abrir la tienda desde otro dispositivo

Sirve para ver la página en el celular o en otro computador que esté conectado a la misma red Wi-Fi.

1. Arranque el servidor con `npm run dev`. Además de `localhost`, sale una línea así:
   `En la red local: http://172.30.4.196:3000`
2. Esa es la IP del computador. También se puede ver con el comando `ipconfig` en la línea "Dirección IPv4" del adaptador Wi-Fi.
3. En el otro dispositivo abra el navegador y escriba esa dirección con `:3000` al final, por ejemplo `http://172.30.4.196:3000`.

Cosas a tener en cuenta:

- Los dos dispositivos tienen que estar en la misma red Wi-Fi.
- La IP puede cambiar si se conecta a otra red o reinicia el router. Por eso conviene mirarla cada vez que arranca el servidor.
- La primera vez que Node arranca, Windows pregunta si lo deja pasar por el firewall. Hay que darle Permitir. Si no se hizo y el otro dispositivo no carga la página, ejecute esto en PowerShell como administrador:
  `New-NetFirewallRule -DisplayName "Bike Store 3000" -Direction Inbound -Protocol TCP -LocalPort 3000 -Action Allow`
- En algunas redes, como las del SENA o de universidades, el Wi-Fi no deja que los dispositivos se vean entre sí. En ese caso funciona con la zona Wi-Fi (hotspot) del celular.
- Use siempre la dirección con `:3000`.

### 3.1 Qué hace cada parte del frontend

| Pantalla | Quién la usa | Qué rutas de la API usa |
|---|---|---|
| Inicio y catálogo (filtrar por categoría, buscar, ordenar por precio, rango de precio y ver detalle) | todos | `GET /catalogo`, `/catalogo/categorias`, `/catalogo/:id` |
| Carrito | todos | El visitante lo guarda en el navegador. Cuando entra como Cliente se pasa al servidor con `POST /carrito/items`. El Cliente usa `GET/POST/PUT/DELETE /carrito...` |
| Ingresar, crear cuenta y recuperar contraseña | todos | `/auth/login`, `/auth/registro`, `/auth/preguntas`, `/auth/recuperar/*`, `/auth/perfil` |
| Pago (simulado) | Cliente | `GET /pedidos/resumen`, `POST /pedidos/pagar` |
| Mis pedidos, detalle, factura y PDF | Cliente | `GET /pedidos`, `/pedidos/:n`, `/pedidos/:n/factura`, `/factura/pdf` |
| Administración: tablero, informes (Excel y PDF), productos con imagen, categorías y usuarios | Administrador | `/admin/*` |

Cosas para tener en cuenta del frontend:

- En el navegador solo se guarda el token de la sesión, el tema claro u oscuro y el carrito del visitante. Todo lo demás está en MySQL.
- El carrito del Cliente está en el servidor, entonces no se pierde al cerrar sesión. Cuando vuelve a entrar, desde cualquier navegador, le aparecen los mismos productos.
- Se puede pagar con tarjeta de crédito o débito o con Nequi. El número de la tarjeta se separa de 4 en 4 y en el vencimiento la `/` se pone sola.
- El filtro por rango de precio lo hace el navegador con la lista que devuelve `GET /catalogo`, porque el backend no tiene ese filtro.
- No mostramos especificaciones técnicas ni reseñas porque no están en nuestro modelo de datos.
- Los administradores no pueden comprar. El backend pide rol Cliente en `/carrito` y `/pedidos`.
- Si el token se vence o la cuenta queda inactiva, la sesión se cierra sola y sale un aviso.

## 4. Pruebas del backend con Ramcrack Request

### 4.1 Preparar Ramcrack

1. En VS Code vaya a Extensions, busque Ramcrack Request e instálela. Después abra su panel desde la barra del lado izquierdo.
2. Cree una colección que se llame `BikeStore`.
3. Cree las variables `base_url` con el valor `http://localhost:3000/api` y `token` vacía por ahora.
4. En cada petición escriba la URL así: `{{base_url}}/...`. En las que piden sesión vaya a la pestaña Auth, escoja Bearer Token y ponga `{{token}}`.
5. Para no copiar el token a mano, en la petición de login use la opción de guardar en variable (Save response to variable) con `json.token` y la variable `token`. Si su versión no tiene esa opción, copie el token de la respuesta y péguelo en la variable.
6. Para mandar datos use la pestaña Body y escoja JSON. Para subir una imagen use Body con Form/Multipart (está explicado en el punto 4.4).

Consejo: es más cómodo tener dos variables, `token_admin` y `token_cliente`, para cambiar de rol rápido.

### 4.2 Lista de rutas (todas empiezan por /api)

| Método | Ruta | Quién | HU / RF |
|---|---|---|---|
| GET | `/health` | público | - |
| GET | `/auth/preguntas` | público | HU 01 |
| POST | `/auth/registro` | público | HU 01 |
| POST | `/auth/login` | público | HU 02 |
| GET | `/auth/perfil` | con sesión | HU 02 |
| POST | `/auth/recuperar/pregunta` | público | HU 03 |
| POST | `/auth/recuperar/verificar` | público | HU 03 |
| POST | `/auth/recuperar/restablecer` | público | HU 03 |
| GET | `/catalogo` (`?categoria=&buscar=&orden=precio_asc\|precio_desc`) | público | HU 04 |
| GET | `/catalogo/categorias` y `/catalogo/:id` | público | HU 04 |
| GET | `/carrito` | Cliente | HU 05 |
| POST | `/carrito/items` | Cliente | HU 05 |
| PUT | `/carrito/items/:id_producto` | Cliente | HU 05 |
| DELETE | `/carrito/items/:id_producto` | Cliente | HU 05 |
| GET | `/pedidos/metodos-pago` y `/pedidos/resumen` | Cliente | HU 06 |
| POST | `/pedidos/pagar` | Cliente | HU 06 |
| GET | `/pedidos` y `/pedidos/:numero` | Cliente | HU 06 |
| GET | `/pedidos/:numero/factura` y `/factura/pdf` | Cliente | factura |
| GET/POST/PUT | `/admin/productos` y `/admin/productos/:id` | Admin | HU 07, 09 |
| PATCH | `/admin/productos/:id/inactivar` y `/activar` | Admin | HU 10, 20 |
| GET/PUT | `/admin/categorias` y `/admin/categorias/:id` (el listado trae `precio_minimo` de cada categoría) | Admin | HU 19 |
| POST | `/admin/categorias` → 403: las categorías son fijas, no se crean nuevas | Admin | HU 19 |
| PATCH | `/admin/categorias/:id/inactivar` y `/activar` | Admin | HU 19 |
| GET | `/admin/usuarios` (`?buscar=&rol=&estado=`) y `/:id` | Admin | HU 15 |
| PATCH | `/admin/usuarios/:id/rol` y `/estado` | Admin | HU 16, 17, 18 |
| GET | `/admin/tablero` | Admin | HU 11 |
| GET | `/admin/alertas` | Admin | HU 22 |
| GET | `/admin/informes/ventas`, `/productos-mas-vendidos` y `/pedidos` | Admin | HU 12, 13 |
| GET | `/admin/informes/exportar?tipo=...&formato=excel\|pdf` | Admin | HU 14 |

El tablero y los informes se pueden filtrar así: `?fecha_inicio=2026-01-01&fecha_fin=2026-12-31&id_categoria=1`.

- El tablero del panel muestra un **gráfico lineal de ventas por día** que se actualiza solo cuando hay una compra nueva (el navegador consulta `/admin/tablero` cada 10 s y redibuja solo si cambiaron los pedidos o las ventas). No se creó ninguna tabla: todo sale de `pedido`, `contiene` y `pago_simulado`.
- Los archivos exportados (`bikestore-<tipo>-<fecha>.xlsx|pdf`) traen encabezado de la tienda, filtros usados, resumen, columnas con nombres claros, valores en pesos y fechas dd/mm/aaaa y fila de total. El PDF de ventas incluye el gráfico lineal.

### 4.3 Orden en que hicimos las pruebas (puede copiar los bodies)

**A. Registro y login**

1. `GET {{base_url}}/auth/preguntas` para ver las 5 preguntas personales.
2. `POST {{base_url}}/auth/registro` con este body:

```json
{ "nombre_usuario": "Ana Pérez", "correo_usuario": "ana@correo.com", "password_usuario": "Cliente123*", "id_pregunta": 1, "respuesta_usuario": "Rocky" }
```

   Debe responder 201. También pruebe los errores: correo repetido da 409, contraseña "abc" da 400, contraseña de más de 64 caracteres da 400 y campos vacíos da 400. La contraseña debe tener **entre 8 y 64 caracteres** (máx. 72 bytes, el límite de bcrypt) con mayúscula, minúscula, número y carácter especial; el formulario no deja escribir más de 64. El nombre solo admite letras (con tildes, ü y ñ) y espacios, hasta 100 caracteres: "Ana Pérez 2" o "Ana_Pérez" dan 400. La respuesta a la pregunta personal va de 3 a 64 caracteres (sin contar espacios a los lados): con 65 da 400.

3. `POST {{base_url}}/auth/login` con `{ "correo_usuario": "ana@correo.com", "password_usuario": "Cliente123*" }`. Guarde `json.token` en `token_cliente`. En la respuesta sale `redireccion: "/catalogo"`.
4. Haga login con el admin: `{ "correo_usuario": "admin@bikestore.com", "password_usuario": "Admin123*" }` y guarde el token en `token_admin`. Aquí sale `redireccion: "/admin/tablero"`.

**B. Catálogo (no necesita token)**

- `GET {{base_url}}/catalogo`, después con `?orden=precio_desc`, `?categoria=2` y `?buscar=casco`, y también `GET /catalogo/1`.
- El producto 5 sale como `"disponibilidad": "Agotado"` porque tiene stock 0.

**C. Carrito (con token_cliente)**

- `POST /carrito/items` con `{ "id_producto": 3, "cantidad": 2 }` debe dar 201 y `total_carrito` 370000.
- Si agrega el producto 5 da 409 porque está agotado. Si pide más cantidad de la que hay también da 409.
- Luego pruebe `PUT /carrito/items/3` con `{ "cantidad": 1 }`, `DELETE /carrito/items/3` y `GET /carrito`.

**D. Pago y factura (con token_cliente)**

- `GET /pedidos/metodos-pago` muestra los campos que pide cada método.
- `GET /pedidos/resumen` muestra lo que va a pagar.
- Si se paga dos veces al mismo tiempo (doble clic o dos pestañas), solo se crea un pedido; el otro intento da 409 "Este carrito ya fue pagado". Tampoco se puede cambiar el carrito mientras se paga.
- En el catálogo, `buscar` toma `%` y `_` como texto normal, y al ordenar por precio los empates van por nombre.
- `POST /pedidos/pagar`:
  - Hay dos métodos: Tarjeta de crédito o débito (id 1) y Nequi (id 2).
  - Con tarjeta: `{ "id_metodo_pago": 1, "direccion_envio": "Calle 1 # 2-3", "numero_tarjeta": "4111111111111111", "nombre_titular": "Ana Pérez", "fecha_vencimiento": "12/30", "codigo_seguridad": "123" }`. Como en las tarjetas reales: el número tiene de 12 a 19 dígitos (máximo 19 según ISO/IEC 7812; el mínimo en uso es 12, de Maestro), American Express (empieza por 34 o 37) tiene 15 dígitos y código de 4, y las demás tarjetas tienen código de 3. El vencimiento va en MM/AA (mes 01 a 12) y no puede estar vencido.
  - Con Nequi: `{ "id_metodo_pago": 2, "direccion_envio": "Calle 1 # 2-3", "numero_celular": "3001234567" }`. El celular debe tener 10 dígitos y empezar por 3.
  - Para simular un pago rechazado: si el número de la tarjeta o del celular termina en `0000`, el pago se rechaza con 402, no se crea el pedido y el carrito queda igual.
  - Si sale bien da 201, devuelve el `numero_pedido`, el estado queda en `Pagado` y se descuenta el stock.
- Después pruebe `GET /pedidos`, `GET /pedidos/1`, `GET /pedidos/1/factura` y `GET /pedidos/1/factura/pdf`. Para el PDF en Ramcrack use Send and Download o abra la respuesta como archivo.
- Los datos de la tarjeta o de Nequi no se guardan, solo se revisan.

**E. Recuperar contraseña (3 intentos y se bloquea 15 minutos)**

1. `POST /auth/recuperar/pregunta` con `{ "correo_usuario": "ana@correo.com" }`.
2. `POST /auth/recuperar/verificar` con `{ "correo_usuario": "ana@correo.com", "respuesta_usuario": "mala" }`. La primera vez da 401 y dice que quedan 2, la segunda dice que queda 1 y la tercera da 429 porque se bloquea.
3. Para no esperar los 15 minutos se puede desbloquear en MySQL: `UPDATE usuario SET bloqueado_hasta = NULL, intentos_fallidos = 0 WHERE correo_usuario = 'ana@correo.com';`
4. `verificar` con `"respuesta_usuario": "rocky"` da 200 y devuelve `token_recuperacion`. No importa si se escribe con mayúsculas o con espacios.
5. `POST /auth/recuperar/restablecer` con `{ "token_recuperacion": "<token>", "password_nueva": "Nueva456#" }`.

**F. Administrador (con token_admin)**

- Categorías: son fijas (Bicicletas, Cascos, Accesorios y Repuestos). `POST /admin/categorias` responde 403 "No está permitido crear categorías". Se pueden renombrar con `PUT /admin/categorias/:id`. `PATCH /admin/categorias/1/inactivar` da 409 si la categoría todavía tiene productos activos.
- Usuarios: `GET /admin/usuarios?buscar=ana`, `PATCH /admin/usuarios/2/rol` con `{ "rol_usuario": "Administrador" }` y `PATCH /admin/usuarios/2/estado` con `{ "estado_usuario": "Inactivo" }`. El admin no se puede desactivar a sí mismo y siempre tiene que quedar por lo menos un admin.
- Si una cuenta está inactiva, al hacer login da 403 con el mensaje "Su cuenta se encuentra inactiva...".
- `GET /admin/tablero`, `GET /admin/alertas`, `GET /admin/informes/ventas?fecha_inicio=2026-01-01&fecha_fin=2026-12-31`, `/informes/productos-mas-vendidos` y `/informes/pedidos`.
- Para exportar: `GET /admin/informes/exportar?tipo=ventas&formato=excel` (o `formato=pdf`).
- Si usa el `token_cliente` en cualquier ruta `/admin/...` da 403, y si no manda token da 401.

### 4.4 Subir imágenes de productos (HU 07 y HU 09)

En Ramcrack: método POST, URL `{{base_url}}/admin/productos`, Auth Bearer con `{{token_admin}}` y en Body escoja Form (multipart) con estos campos:

| Campo | Tipo | Ejemplo |
|---|---|---|
| nombre_producto | texto | Guantes Pro |
| descripcion_producto | texto | Guantes de ciclismo |
| precio_producto | texto | 55000 |
| cantidad_stock | texto | 10 |
| id_categoria | texto | 3 |
| imagen_producto | archivo | un `.jpg` o `.png` (opción 1) |
| imagen_enlace | texto | `https://.../foto.jpg` (opción 2) |

- La foto se manda de **una** de dos formas: archivo en `imagen_producto` (JPG o PNG de máximo 5 MB, se cambia con `MAX_IMAGE_MB`) o enlace en `imagen_enlace` (debe empezar por `https://`, máximo 255 caracteres). Si manda las dos da 400 "Use solo una opción".
- En la respuesta sale `imagen_url`: el enlace tal cual, o para un archivo algo como `/uploads/productos/1700000000-123.png`. La puede abrir en el navegador con `http://localhost:3000/uploads/productos/...`.
- Para editar: `PUT {{base_url}}/admin/productos/7` con los campos que quiera cambiar. Si manda una foto nueva (archivo o enlace) y la anterior era un archivo subido, ese archivo se borra. Los enlaces nunca se borran de internet.
- Errores que se deben probar: precio 0 da 400, precio mayor a 99.999.999,99 o con más de 2 decimales da 400, cantidad negativa da 400, cantidad mayor a 9.999 da 400, nombre repetido da 409, una imagen GIF da 400, crear sin imagen ni enlace da 400, un enlace `http://` (sin s) da 400, un enlace de más de 255 caracteres da 400 y mandar archivo y enlace a la vez da 400.
- Para inactivar y activar: `PATCH /admin/productos/7/inactivar` y `/activar`. No se puede activar si su categoría está inactiva. Un producto inactivo ya no sale en el catálogo.

### 4.5 Validar respuestas en Ramcrack (pestaña Tests)

En cada petición se puede revisar el código de estado (por ejemplo `201`), el tiempo de respuesta y los campos del JSON (por ejemplo `ok == true`). Estos son los códigos que usa la API:

| Código | Qué significa |
|---|---|
| 400 | datos inválidos o incompletos |
| 401 | no hay sesión o las credenciales están mal |
| 402 | pago rechazado |
| 403 | no tiene permiso o la cuenta está inactiva |
| 404 | no existe |
| 409 | no cumple una regla del negocio |
| 429 | recuperación bloqueada por intentos |

## 5. Prueba automática

Con el servidor prendido, en otra terminal dentro de `backend/`:

```bash
npm run test:api
```

Hace 152 revisiones de todos los RF y HU (registro, login, recuperación, catálogo, carrito, pagos, imágenes, roles, informes y exportación) y al final dice `Resultado: N correctas, 0 con falla`. Se puede correr las veces que quiera porque usa correos nuevos cada vez. **Al terminar borra lo que creó** (cliente `cliente<número>@correo.com`, sus pedidos, la categoría temporal `Cat<número>` (la prueba la crea directo en la base, porque la API ya no deja crear categorías) y el producto `Prod<número>`) y devuelve el stock que descontaron esos pedidos, para que no aparezcan categorías raras en la tienda. Si quiere conservar esos datos: `CONSERVAR_DATOS_PRUEBA=1 npm run test:api`. Para borrar restos viejos: `node tests/limpiar-pruebas.js`.

Las reglas del negocio están separadas en `src/services/`, entonces cada una se puede probar por aparte: validaciones, bloqueo de 3 intentos, stock, total del carrito y roles.

## 6. Decisiones que tomamos frente al diccionario de datos

1. `carrito.id_usuario` es un índice normal y no UNIQUE (lo confirmamos el 27/11/2026). Un usuario puede tener varios carritos con el tiempo, uno por cada compra, pero solo uno activo (sin pedido). Ese carrito se queda guardado aunque el cliente cierre sesión. Esto también quedó corregido en el diccionario (campo `carrito.id_usuario` y RN-05).
2. La factura no tiene tabla propia porque el ER no la tiene. Se arma a partir del pedido (`FAC-000001`) y se puede ver en JSON y en PDF.
3. Solo hay dos métodos de pago: tarjeta de crédito o débito y Nequi. Quitamos PSE (confirmado el 27/11/2026). Los datos de pago se revisan pero no se guardan, y el rechazo se simula con un número terminado en `0000`. Está en el diccionario (dominio de `nombre_metodo` y RN-09).
4. Las existencias de un producto van de 0 a 9.999 unidades (entero). El precio va de 0,01 a 99.999.999,99 COP con máximo 2 decimales (lo que cabe en `DECIMAL(10,2)`); el formulario y la API muestran "El precio máximo permitido es $99.999.999,99". También hay un **precio mínimo por categoría**, según los precios más bajos encontrados en tiendas de Colombia (dic. 2026): Bicicletas $150.000, Cascos $30.000, Accesorios $5.000 y Repuestos $5.000 (`src/utils/precioMinimo.js`). Si no se cumple: 400 "El precio mínimo para Bicicletas es $150.000". El formulario muestra el mínimo al elegir la categoría. La base de datos no cambia (sigue `CHECK > 0`). Un producto tiene pocas existencias cuando le quedan 5 o menos (`STOCK_BAJO_UMBRAL`, confirmado el 27/11/2026, RN-14). Además siempre tiene que haber un administrador activo y no se puede inactivar una categoría que tenga productos activos.
5. **Caracteres permitidos en los textos** (iguales en el formulario y en la API, `src/utils/validators.js`). Así no entran emojis, `< >`, código ni caracteres invisibles:
   - Correo: letras, números y `. _ % + -` antes de la `@`, y un dominio que termine en `.letras` (por ejemplo `ana.perez@correo.com`).
   - Nombre del cliente y titular de la tarjeta: solo letras y espacios.
   - Nombre del producto: letras, números, espacios y `. , - / ( ) + ' & ° #`.
   - Descripción del producto: letras, números, espacios, saltos de línea y signos de puntuación comunes (`. , ; : - / ( ) + ° % ¿ ? ¡ ! " ' & #`).
   - Nombre de la categoría: solo letras y espacios.
   - Dirección de envío: letras, números, espacios y `# - . , / °`.
   - Precio y cantidad: solo cifras (no se aceptan `0x10`, `1e3` ni `Infinity`). Al actualizar un producto, un campo enviado vacío da 400 en vez de quedar en 0.
   - Los datos del pago (tarjeta, titular, fecha, código, celular) deben llegar como texto o número.
6. `subtotal`, `disponibilidad`, las alertas y los informes se calculan cuando se piden y no se guardan. `total_carrito` sí se guarda.

## 7. Problemas comunes

| Qué pasa | Cómo se arregla |
|---|---|
| `Access denied for user 'root'` | Revise `DB_USER` y `DB_PASSWORD` en el `.env` |
| `Unknown database 'bikestore'` o no existen las tablas | Ejecute `sql/bikestore_completo.sql` |
| Las tildes salen raras en las preguntas o métodos de pago | Ejecute los SQL con `--default-character-set=utf8mb4` o desde Workbench |
| `EADDRINUSE :3000` | Otro programa está usando el puerto. Cambie `PORT` en el `.env` |
| 401 en las rutas que piden sesión | Falta poner Auth Bearer con el token del login (el token dura 8 horas) |
| 403 en `/admin` | Está usando el token de un Cliente |
| La imagen no sube | El archivo va en `imagen_producto` (JPG o PNG, Body Form/Multipart) o el enlace en `imagen_enlace` empezando por `https://` |
