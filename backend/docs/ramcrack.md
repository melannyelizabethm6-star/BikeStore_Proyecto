# Guía rápida Ramcrack Request – Bike Store

1. **Instalar:** VS Code → Extensions → "Ramcrack Request".
2. **Colección** `BikeStore`; **variables**: `base_url=http://localhost:3000/api`, `token_admin`, `token_cliente`.
3. **Login** (`POST {{base_url}}/auth/login`): en la respuesta, guarde `json.token` en la variable de token. Si su versión no automatiza, cópielo a mano.
4. **Rutas protegidas:** Auth → Bearer → `{{token_cliente}}` o `{{token_admin}}`.
5. **JSON:** Body → JSON. **Imagen:** Body → Form/Multipart, campo archivo `imagen_producto`.
6. **Tests:** status esperado, tiempo < 1000 ms, `ok == true`.
7. **Orden sugerido:** health → registro → login (cliente y admin) → catálogo → carrito → pagar → factura → admin (categorías, productos con imagen, usuarios) → tablero/informes/exportar → recuperación de contraseña.

Detalle completo, bodies y códigos esperados: ver `README.md` sección 4.
