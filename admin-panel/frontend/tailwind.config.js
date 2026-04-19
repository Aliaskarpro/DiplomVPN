export default {
    content: ['./index.html', './src/**/*.{ts,tsx}'],
    theme: {
        extend: {
            colors: {
                background: '#f7f7f2',
                foreground: '#1f2937',
                card: '#ffffff',
                accent: '#006d77',
                accentSoft: '#83c5be',
                warning: '#e29578',
                border: '#d9d9cf'
            },
            boxShadow: {
                panel: '0 12px 40px rgba(0, 0, 0, 0.08)'
            },
            fontFamily: {
                sans: ['"Space Grotesk"', '"Segoe UI"', 'sans-serif'],
                display: ['"Sora"', '"Segoe UI"', 'sans-serif']
            }
        }
    },
    plugins: []
};
