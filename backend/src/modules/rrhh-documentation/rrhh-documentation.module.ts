import { Module } from '@nestjs/common';

import { RrhhDocumentationController } from './rrhh-documentation.controller';
import { RrhhDocumentationService } from './rrhh-documentation.service';

@Module({
  controllers: [RrhhDocumentationController],
  providers: [RrhhDocumentationService],
  exports: [RrhhDocumentationService],
})
export class RrhhDocumentationModule {}
