import { Body, Controller, Get, Post, Query } from '@nestjs/common';

import { PullSyncQuery, PushSyncRequest, SyncService } from './sync.service';

@Controller('sync')
export class SyncController {
  constructor(private readonly syncService: SyncService) {}

  @Get('bootstrap')
  bootstrap(@Query('tenantId') tenantId: string) {
    return this.syncService.bootstrap(tenantId);
  }

  @Post('push')
  push(@Body() body: PushSyncRequest) {
    return this.syncService.push(body);
  }

  @Get('pull')
  pull(@Query() query: PullSyncQuery) {
    return this.syncService.pull(query);
  }
}

