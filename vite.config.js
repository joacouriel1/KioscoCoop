import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

// https://vite.dev/config/
export default defineConfig({
  // Base necesaria para GitHub Pages: https://joacouriel1.github.io/KioscoCoop/
  base: '/KioscoCoop/',
  plugins: [vue()],
})
