import { Injectable } from '@nestjs/common';

import {
  SyncConflictPayload,
  SyncEnvelope,
} from '../../common/base-sync.types';

export interface PushSyncRequest {
  tenantId: string;
  deviceId: string;
  userId: string;
  changes: SyncEnvelope[];
}

export interface PullSyncQuery {
  tenantId: string;
  deviceId: string;
  cursor?: string;
  limit?: string;
}

@Injectable()
export class SyncService {
  bootstrap(tenantId: string) {
    return {
      tenantId,
      serverTime: new Date().toISOString(),
      entities: [
        'tenants',
        'users',
        'roles',
        'projects',
        'project_units',
        'documents',
        'photos',
      ],
      initialCursor: '0',
    };
  }

  push(body: PushSyncRequest) {
    const accepted = body.changes.map((change, index) => ({
      entityName: change.entityName,
      entityId: change.entityId,
      status: 'accepted',
      sequence: index + 1,
    }));

    return {
      tenantId: body.tenantId,
      deviceId: body.deviceId,
      accepted,
      conflicts: [] as SyncConflictPayload[],
      nextCursor: String(accepted.length),
    };
  }

  pull(query: PullSyncQuery) {
    return {
      tenantId: query.tenantId,
      deviceId: query.deviceId,
      cursor: query.cursor ?? '0',
      nextCursor: query.cursor ?? '0',
      changes: [],
      conflicts: [],
      serverTime: new Date().toISOString(),
    };
  }
}

