import { defineConfig } from 'astro/config';

export default defineConfig({
  site: 'https://dinxlabs.pages.dev',
  output: 'static',
  build: {
    format: 'directory'
  }
});
