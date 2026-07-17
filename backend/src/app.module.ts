import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';

import { DatabaseModule } from './database/database.module';
import { AuthModule } from './modules/auth/auth.module';
import { AvanceModule } from './modules/avance/avance.module';
import { FilesModule } from './modules/files/files.module';
import { HealthModule } from './modules/health/health.module';
import { RrhhDocumentationModule } from './modules/rrhh-documentation/rrhh-documentation.module';
import { SyncModule } from './modules/sync/sync.module';
import { TenantsModule } from './modules/tenants/tenants.module';
import { UsersModule } from './modules/users/users.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    DatabaseModule,
    HealthModule,
    AuthModule,
    AvanceModule,
    TenantsModule,
    UsersModule,
    FilesModule,
    RrhhDocumentationModule,
    SyncModule,
  ],
})
export class AppModule {}
