(process.env as Record<string, string>).NODE_ENV = "test";
process.env.DATABASE_URL ??= "postgres://postgres@localhost:5432/dm_test?host=/tmp";
process.env.APP_SECRET ??= "secreto-de-pruebas-con-mas-de-32-caracteres";
process.env.STORAGE_DIR ??= "/tmp/dm-test-storage";
process.env.MAIL_TRANSPORT = "memory";
process.env.ASISTENCIA_MODO ??= "apagado";
