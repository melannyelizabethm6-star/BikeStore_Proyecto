/** Misma configuración de Tailwind que tenía la versión con CDN */
export default {
  darkMode: 'class',
  content: ['./index.html', './src/**/*.{js,jsx}'],
  theme: {
    extend: {
      colors: { brand: { orange: '#5E9E1E', orangeHover: '#4d7c0f', teal: '#8CC63F', tealHover: '#7AB32E', darkBg: '#121316', cardDark: '#1c1e22', lightBg: '#E8E5DC', cardLight: '#FFFFFF' } },
      fontFamily: { sans: ['Inter', 'sans-serif'] }
    }
  },
  plugins: []
};
