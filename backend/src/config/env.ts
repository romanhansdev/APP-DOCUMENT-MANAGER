import { z } from 'zod';

// Carga backend/.env si existe (Node 22+). Las variables ya definidas en el entorno tienen prioridad.
try {
  process.loadEnvFile?.();
} catch {
  // Sin archivo .env: se usan solo las variables del entorno.
}

const envSchema = z.object({
  PORT: z.coerce.number().default(3000),
  NODE_ENV: z.string().default('development'),
  API_PREFIX: z.string().default('api'),
  // Sin valores por defecto con credenciales: se definen en backend/.env (ver .env.example).
  DATABASE_URL: z.string().min(1, 'Falta DATABASE_URL (ver backend/.env.example)'),
  APP_SECRET: z.string().min(32, 'APP_SECRET debe tener al menos 32 caracteres'),
  ASISTENCIA_MODO: z.enum(['apagado', 'demo', 'autorizado']).default('apagado'),
  JWT_ACCESS_SECRET: z.string().optional(),
  JWT_REFRESH_SECRET: z.string().optional(),
  JWT_ACCESS_TTL: z.string().default('15m'),
  JWT_REFRESH_TTL: z.string().default('30d'),
  CORS_ORIGINS: z.string().default('http://localhost:3000,http://localhost:5173'),
  JSON_BODY_LIMIT: z.string().default('1mb'),
});

export const env = envSchema.parse(process.env);
