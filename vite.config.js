import { defineConfig } from 'vite'
import elm from 'vite-plugin-elm'
import { VitePWA } from 'vite-plugin-pwa'

export default defineConfig({
  // GitHub Pages serves the game from /pixel-garden/; local dev and the phone test use /
  base: process.env.BASE_PATH || '/',
  plugins: [
    elm(),
    VitePWA({
      registerType: 'autoUpdate',
      workbox: { globPatterns: ['**/*.{js,css,html,png,json,m4a}'] },
      manifest: {
        name: 'Pixel Garden: Irish Edition',
        short_name: 'Pixel Garden',
        display: 'standalone',
        orientation: 'portrait',
        background_color: '#1c2418',
        theme_color: '#2f3b2a',
        icons: [],
      },
    }),
  ],
})
