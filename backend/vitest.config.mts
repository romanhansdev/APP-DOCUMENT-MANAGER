import path from 'node:path';
import { defineConfig } from 'vitest/config';

// Tests de integración del módulo de cumplimiento: necesitan PostgreSQL (ver test-cumplimiento/README.md).
export default defineConfig({
  resolve: { alias: { '@/server': path.resolve(import.meta.dirname, 'src/cumplimiento') } },
  test: {
    include: ['test-cumplimiento/**/*.test.ts'],
    globalSetup: ['./test-cumplimiento/global-setup.ts'],
    setupFiles: ['./test-cumplimiento/env.ts'],
    fileParallelism: false,
    testTimeout: 30000,
    hookTimeout: 60000,
  },
});
