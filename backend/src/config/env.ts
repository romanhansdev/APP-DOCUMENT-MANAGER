import { z } from 'zod';

const envSchema = z.object({
  PORT: z.coerce.number().default(3000),
  NODE_ENV: z.string().default('development'),
  API_PREFIX: z.string().default('api'),
  DATABASE_URL: z.string().default(
    'postgresql://admin:admin123@localhost:5432/document_manager',
  ),
  JWT_ACCESS_SECRET: z.string().default('change-me-access'),
  JWT_REFRESH_SECRET: z.string().default('change-me-refresh'),
  JWT_ACCESS_TTL: z.string().default('15m'),
  JWT_REFRESH_TTL: z.string().default('30d'),
  CORS_ORIGINS: z.string().default('http://localhost:3000,http://localhost:5173'),
  JSON_BODY_LIMIT: z.string().default('1mb'),
});

export const env = envSchema.parse(process.env);
