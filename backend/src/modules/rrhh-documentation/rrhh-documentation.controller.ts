import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
} from '@nestjs/common';

import {
  CreateWorkerDocumentDto,
  ListWorkerDocumentationQueryDto,
  RequestTerminationDto,
  TenantQueryDto,
  UploadTerminationFileDto,
} from './rrhh-documentation.dto';
import { RrhhDocumentationService } from './rrhh-documentation.service';

@Controller('rrhh/documentation')
export class RrhhDocumentationController {
  constructor(
    private readonly rrhhDocumentationService: RrhhDocumentationService,
  ) {}

  @Get('workers')
  list(@Query() query: ListWorkerDocumentationQueryDto) {
    return this.rrhhDocumentationService.list(query);
  }

  @Get('summary')
  summary(@Query() query: TenantQueryDto) {
    return this.rrhhDocumentationService.summary(query.tenantId);
  }

  @Get('export-manifest')
  exportManifest(@Query() query: ListWorkerDocumentationQueryDto) {
    return this.rrhhDocumentationService.exportManifest(query);
  }

  @Get('audit')
  auditLog(@Query() query: TenantQueryDto) {
    return this.rrhhDocumentationService.auditLog(query.tenantId);
  }

  @Post('workers/:workerId/documents')
  addDocument(
    @Param('workerId', ParseUUIDPipe) workerId: string,
    @Body() body: CreateWorkerDocumentDto,
  ) {
    return this.rrhhDocumentationService.addDocument(workerId, body);
  }

  @Post('workers/:workerId/termination/request')
  requestTermination(
    @Param('workerId', ParseUUIDPipe) workerId: string,
    @Body() body: RequestTerminationDto,
  ) {
    return this.rrhhDocumentationService.requestTermination(workerId, body);
  }

  @Post('workers/:workerId/termination/file')
  uploadTerminationFile(
    @Param('workerId', ParseUUIDPipe) workerId: string,
    @Body() body: UploadTerminationFileDto,
  ) {
    return this.rrhhDocumentationService.uploadTerminationFile(workerId, body);
  }
}
