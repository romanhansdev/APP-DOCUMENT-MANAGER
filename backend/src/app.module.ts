import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';

import { CumplimientoModule } from './cumplimiento/cumplimiento.module';
import { DatabaseModule } from './database/database.module';
import { AuthModule } from './modules/auth/auth.module';
import { HealthModule } from './modules/health/health.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    DatabaseModule,
    HealthModule,
    AuthModule,
    CumplimientoModule,
  ],
})
export class AppModule {}
