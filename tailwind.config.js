/** @type {import('tailwindcss').Config} */
export default {
  darkMode: 'class',
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        // 60-30-10 Rule Implementation
        // 60% Background (Deep Dark)
        background: '#0F172A', // Slate 900
        surface: '#1E293B',    // Slate 800 - 30% Secondary
        'surface-hover': '#334155',
        
        // 10% Accent/Primary
        primary: '#3B82F6', // Blue 500
        'primary-hover': '#2563EB',
        accent: '#10B981',  // Emerald 500
        
        // Text
        textPrimary: '#F8FAFC', // Slate 50
        textSecondary: '#94A3B8', // Slate 400
      },
      fontFamily: {
        sans: ['Inter', 'sans-serif'], // Premium modern font
      },
      boxShadow: {
        'glass': '0 4px 30px rgba(0, 0, 0, 0.1)',
        'premium': '0 20px 40px -15px rgba(0,0,0,0.5)',
      },
      backdropBlur: {
        'glass': '10px',
      },
      animation: {
        'pulse-slow': 'pulse 3s cubic-bezier(0.4, 0, 0.6, 1) infinite',
        'float': 'float 3s ease-in-out infinite',
      },
      keyframes: {
        float: {
          '0%, 100%': { transform: 'translateY(0)' },
          '50%': { transform: 'translateY(-10px)' },
        }
      }
    },
  },
  plugins: [],
}
