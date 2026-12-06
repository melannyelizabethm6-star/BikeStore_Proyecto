/* ===== Bike Store – punto de entrada de React ===== */
import { createRoot } from 'react-dom/client';
import { AppProvider } from './store';
import App from './App';
// Primero los estilos propios y después Tailwind (mismo orden que tenía la versión con CDN)
import './styles.css';
import './tailwind.css';

createRoot(document.getElementById('root')).render(
  <AppProvider>
    <App />
  </AppProvider>
);
