export const WORKER_STATUSES = [
  'vigente',
  'finiquito_en_proceso',
  'por_finiquitar',
  'finiquitado',
  'vencido',
] as const;

export type WorkerStatus = (typeof WORKER_STATUSES)[number];

export const DOCUMENT_TYPES = [
  'antecedente',
  'documento_personal',
  'documento_laboral',
  'certificado',
  'contrato',
  'anexo',
  'finiquito',
  'otro',
] as const;

export type DocumentType = (typeof DOCUMENT_TYPES)[number];

export const DOCUMENTATION_FILTERS = [
  'todos',
  'finiquitados',
  'finiquitos_en_proceso',
  'por_finiquitar',
  'con_anexos',
  'con_documentos',
] as const;

export type DocumentationFilter = (typeof DOCUMENTATION_FILTERS)[number];

export const ALLOWED_DOCUMENT_MIME_TYPES = [
  'application/pdf',
  'image/jpeg',
  'image/png',
] as const;

export const MAX_DOCUMENT_SIZE_BYTES = 25 * 1024 * 1024;

export interface WorkerContract {
  id: string;
  type: 'contrato' | 'anexo';
  contractType: string;
  status: WorkerStatus;
  startDate: string;
  endDate?: string;
  storageKey?: string;
}

export interface WorkerDocument {
  id: string;
  type: DocumentType;
  fileName: string;
  mimeType: string;
  sizeBytes: number;
  storageKey: string;
  uploadedAt: string;
  uploadedBy: string;
  description?: string;
}

export interface TerminationRecord {
  status: 'requested' | 'uploaded' | 'cancelled';
  requestedAt: string;
  requestedBy: string;
  scheduledFor: string;
  reason: string;
  uploadedAt?: string;
  uploadedBy?: string;
  documentId?: string;
}

export interface WorkerDocumentationRecord {
  id: string;
  tenantId: string;
  rut: string;
  fullName: string;
  company: string;
  project?: string;
  jobTitle?: string;
  status: WorkerStatus;
  hiredAt: string;
  terminatedAt?: string;
  contracts: WorkerContract[];
  documents: WorkerDocument[];
  termination?: TerminationRecord;
  version: number;
  updatedAt: string;
}

export interface AuditEvent {
  id: string;
  tenantId: string;
  action: string;
  entityName: string;
  entityId: string;
  actorUserId: string;
  metadata: Record<string, unknown>;
  createdAt: string;
}
