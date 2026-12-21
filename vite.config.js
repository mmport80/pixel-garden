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
      includeAssets: ['icons/apple-touch-icon.png'],
      workbox: { globPatterns: ['**/*.{js,css,html,png,json,m4a}'] },
      manifest: {
        name: 'Pixel Garden: Irish Edition',
        short_name: 'Pixel Garden',
        display: 'standalone',
        orientation: 'portrait',
        background_color: '#1c2418',
        theme_color: '#2f3b2a',
        icons: [
          { src: 'icons/icon-192.png', sizes: '192x192', type: 'image/png' },
          { src: 'icons/icon-512.png', sizes: '512x512', type: 'image/png' },
          { src: 'icons/icon-512.png', sizes: '512x512', type: 'image/png', purpose: 'maskable' },
        ],
      },
    }),
  ],
})
