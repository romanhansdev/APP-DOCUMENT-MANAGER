import { Module, OnModuleDestroy } from '@nestjs/common';

import { closePool } from './db';
import {
  AsistenciaController,
  CharlasController,
  DocumentosController,
  EmpresaController,
  EppController,
  SesionesController,
} from './http/controllers';
import { ContextoInterceptor } from './http/contexto';
import { SyncController } from './http/registros.controller';
import { AvanceController } from './http/avance.controller';

/**
 * Cumplimiento DT (Dictamen 789/15): firma del trabajador con su clave, consentimiento,
 * EPP, charlas, documentos sellados con SHA-256, auditoría encadenada y portal fiscalizador.
 * Datos en el esquema `dm` de PostgreSQL con RLS (ver database/cumplimiento/).
 */
@Module({
  controllers: [
    SesionesController,
    EmpresaController,
    EppController,
    CharlasController,
    DocumentosController,
    AsistenciaController,
    SyncController,
    AvanceController,
  ],
  providers: [ContextoInterceptor],
})
export class CumplimientoModule implements OnModuleDestroy {
  async onModuleDestroy() {
    await closePool();
  }
}
