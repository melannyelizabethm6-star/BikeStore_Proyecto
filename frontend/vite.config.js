import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// En desarrollo (npm run dev, puerto 5173) las llamadas a /api y /uploads van al backend Express (puerto 3000).
// Para producción se compila a la carpeta dist, que es la que sirve el backend en http://localhost:3000.
export default defineConfig({
  plugins: [react()],
  server: {
    port: 5173,
    proxy: { '/api': 'http://localhost:3000', '/uploads': 'http://localhost:3000' }
  },
  build: { outDir: 'dist', emptyOutDir: true }
});
