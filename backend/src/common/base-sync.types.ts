export type SyncOperationType = 'create' | 'update' | 'delete';

export interface SyncEnvelope<TPayload = Record<string, unknown>> {
  entityName: string;
  entityId: string;
  tenantId: string;
  operation: SyncOperationType;
  version: number;
  clientUpdatedAt: string;
  deviceId: string;
  payload: TPayload;
}

export interface SyncConflictPayload {
  entityName: string;
  entityId: string;
  tenantId: string;
  serverVersion: number;
  clientVersion: number;
  serverPayload: Record<string, unknown>;
  clientPayload: Record<string, unknown>;
  strategy: 'server_wins' | 'client_wins' | 'manual_review';
}

