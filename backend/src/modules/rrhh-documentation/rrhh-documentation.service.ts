import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { randomUUID } from 'crypto';

import {
  CreateWorkerDocumentDto,
  ListWorkerDocumentationQueryDto,
  RequestTerminationDto,
  UploadTerminationFileDto,
} from './rrhh-documentation.dto';
import {
  AuditEvent,
  DocumentationFilter,
  DocumentType,
  WorkerDocumentationRecord,
  WorkerDocument,
  WorkerStatus,
} from './rrhh-documentation.types';

const DEMO_TENANT_ID = '11111111-1111-1111-1111-111111111111';
const DEMO_ADMIN_ID = '00000000-0000-0000-0000-000000000001';

@Injectable()
export class RrhhDocumentationService {
  private workers: WorkerDocumentationRecord[] = [
    {
      id: '10000000-0000-0000-0000-000000000001',
      tenantId: DEMO_TENANT_ID,
      rut: '12000137-1',
      fullName: 'Maria Jose Perez Soto',
      company: 'Constructora Pullmahue SpA',
      project: 'Pullmahue',
      jobTitle: 'Asistente administrativa',
      status: 'vigente',
      hiredAt: '2026-01-01',
      contracts: [
        {
          id: '20000000-0000-0000-0000-000000000001',
          type: 'contrato',
          contractType: 'Plazo indefinido',
          status: 'vigente',
          startDate: '2026-01-01',
        },
      ],
      documents: [],
      version: 1,
      updatedAt: new Date().toISOString(),
    },
    {
      id: '10000000-0000-0000-0000-000000000002',
      tenantId: DEMO_TENANT_ID,
      rut: '12000274-2',
      fullName: 'Carlos Andres Munoz Rojas',
      company: 'Constructora Pullmahue SpA',
      project: 'Pullmahue',
      jobTitle: 'Capataz',
      status: 'finiquito_en_proceso',
      hiredAt: '2026-01-02',
      contracts: [
        {
          id: '20000000-0000-0000-0000-000000000002',
          type: 'contrato',
          contractType: 'Obra o faena',
          status: 'finiquito_en_proceso',
          startDate: '2026-01-02',
          endDate: '2026-08-01',
        },
        {
          id: '20000000-0000-0000-0000-000000000003',
          type: 'anexo',
          contractType: 'Cambio de turno',
          status: 'vigente',
          startDate: '2026-02-01',
          endDate: '2026-04-30',
        },
      ],
      documents: [],
      termination: {
        status: 'requested',
        requestedAt: new Date().toISOString(),
        requestedBy: DEMO_ADMIN_ID,
        scheduledFor: '2026-08-01',
        reason: 'Termino de obra o faena',
      },
      version: 1,
      updatedAt: new Date().toISOString(),
    },
    {
      id: '10000000-0000-0000-0000-000000000003',
      tenantId: DEMO_TENANT_ID,
      rut: '12000411-3',
      fullName: 'Daniela Paz Contreras Silva',
      company: 'Constructora Pullmahue SpA',
      project: 'Pullmahue',
      jobTitle: 'Prevencionista de apoyo',
      status: 'finiquitado',
      hiredAt: '2026-01-03',
      terminatedAt: '2026-07-09',
      contracts: [
        {
          id: '20000000-0000-0000-0000-000000000004',
          type: 'contrato',
          contractType: 'Plazo fijo',
          status: 'finiquitado',
          startDate: '2026-01-03',
          endDate: '2026-07-09',
          storageKey:
            'tenants/demo/workers/12000411-3/02_contratos/contrato_plazo_fijo.pdf',
        },
      ],
      documents: [
        {
          id: '30000000-0000-0000-0000-000000000001',
          type: 'documento_personal',
          fileName: 'cedula_identidad_daniela_contreras.pdf',
          mimeType: 'application/pdf',
          sizeBytes: 204800,
          storageKey:
            'tenants/demo/workers/12000411-3/01_documentos_del_trabajador/cedula_identidad.pdf',
          uploadedAt: '2026-01-03T12:00:00.000Z',
          uploadedBy: DEMO_ADMIN_ID,
          description: 'Fotocopia de carnet por ambos lados',
        },
        {
          id: '30000000-0000-0000-0000-000000000002',
          type: 'certificado',
          fileName: 'certificado_afp_daniela_contreras.pdf',
          mimeType: 'application/pdf',
          sizeBytes: 102400,
          storageKey:
            'tenants/demo/workers/12000411-3/01_documentos_del_trabajador/certificados_afp.pdf',
          uploadedAt: '2026-01-03T12:10:00.000Z',
          uploadedBy: DEMO_ADMIN_ID,
          description: 'Certificado AFP vigente',
        },
        {
          id: '30000000-0000-0000-0000-000000000003',
          type: 'finiquito',
          fileName: 'finiquito_daniela_contreras.pdf',
          mimeType: 'application/pdf',
          sizeBytes: 409600,
          storageKey:
            'tenants/demo/workers/12000411-3/04_finiquito/finiquito_firmado.pdf',
          uploadedAt: '2026-07-09T16:30:00.000Z',
          uploadedBy: DEMO_ADMIN_ID,
          description: 'Finiquito firmado y cargado en carpeta del trabajador',
        },
      ],
      termination: {
        status: 'uploaded',
        requestedAt: '2026-07-01T10:00:00.000Z',
        requestedBy: DEMO_ADMIN_ID,
        scheduledFor: '2026-07-09',
        reason: 'Termino de contrato plazo fijo',
        uploadedAt: '2026-07-09T16:30:00.000Z',
        uploadedBy: DEMO_ADMIN_ID,
        documentId: '30000000-0000-0000-0000-000000000003',
      },
      version: 1,
      updatedAt: new Date().toISOString(),
    },
  ];

  private auditEvents: AuditEvent[] = [];

  list(query: ListWorkerDocumentationQueryDto) {
    const limit = query.limit ?? 100;
    return this.applyFilters(query).slice(0, limit);
  }

  summary(tenantId: string) {
    const workers = this.workers.filter((worker) => worker.tenantId === tenantId);

    return {
      tenantId,
      totalWorkers: workers.length,
      active: workers.filter((worker) => worker.status === 'vigente').length,
      terminated: workers.filter((worker) => worker.status === 'finiquitado')
        .length,
      terminationInProgress: workers.filter(
        (worker) =>
          worker.status === 'finiquito_en_proceso' ||
          worker.status === 'por_finiquitar',
      ).length,
      withAnnexes: workers.filter((worker) =>
        worker.contracts.some((contract) => contract.type === 'anexo'),
      ).length,
      documents: workers.reduce(
        (total, worker) => total + worker.documents.length,
        0,
      ),
    };
  }

  exportManifest(query: ListWorkerDocumentationQueryDto) {
    const workers = this.list(query);

    return {
      tenantId: query.tenantId,
      filter: query.filter ?? 'todos',
      generatedAt: new Date().toISOString(),
      totalWorkers: workers.length,
      folders: workers.map((worker) => ({
        workerId: worker.id,
        rut: worker.rut,
        folderName: this.folderName(`${worker.fullName}_${worker.rut}`),
        status: worker.status,
        termination: worker.termination
          ? {
              status: worker.termination.status,
              scheduledFor: worker.termination.scheduledFor,
              uploadedDocumentId: worker.termination.documentId ?? null,
            }
          : null,
        files: [
          {
            kind: 'datos_trabajador',
            id: worker.id,
            storageKey: null,
          },
          ...worker.contracts.map((contract) => ({
            kind: contract.type,
            id: contract.id,
            storageKey: contract.storageKey ?? null,
          })),
          ...worker.documents.map((document) => ({
            kind: document.type,
            id: document.id,
            storageKey: document.storageKey,
          })),
        ],
      })),
    };
  }

  addDocument(workerId: string, body: CreateWorkerDocumentDto) {
    const worker = this.findWorkerForTenant(workerId, body.tenantId);
    const document = this.buildDocument(body, body.uploadedBy, body.type);

    worker.documents.push(document);
    this.bump(worker);
    this.audit(body.tenantId, body.uploadedBy, 'rrhh.document.uploaded', worker);

    return document;
  }

  requestTermination(workerId: string, body: RequestTerminationDto) {
    const worker = this.findWorkerForTenant(workerId, body.tenantId);

    if (worker.status === 'finiquitado') {
      throw new BadRequestException('El trabajador ya esta finiquitado.');
    }
    if (worker.termination?.status === 'requested') {
      throw new BadRequestException('El trabajador ya tiene finiquito solicitado.');
    }

    worker.status = 'finiquito_en_proceso';
    worker.termination = {
      status: 'requested',
      requestedAt: new Date().toISOString(),
      requestedBy: body.requestedBy,
      scheduledFor: body.scheduledFor,
      reason: body.reason.trim(),
    };
    worker.contracts = worker.contracts.map((contract) =>
      contract.type === 'contrato'
        ? { ...contract, status: 'finiquito_en_proceso' as WorkerStatus }
        : contract,
    );

    this.bump(worker);
    this.audit(
      body.tenantId,
      body.requestedBy,
      'rrhh.termination.requested',
      worker,
    );

    return worker.termination;
  }

  uploadTerminationFile(workerId: string, body: UploadTerminationFileDto) {
    const worker = this.findWorkerForTenant(workerId, body.tenantId);

    if (!worker.termination) {
      throw new BadRequestException('Solicita el finiquito antes de cargarlo.');
    }

    const document = this.buildDocument(body, body.uploadedBy, 'finiquito');
    worker.documents.push(document);
    worker.status = 'finiquitado';
    worker.terminatedAt = new Date().toISOString().slice(0, 10);
    worker.termination = {
      ...worker.termination,
      status: 'uploaded',
      uploadedAt: document.uploadedAt,
      uploadedBy: body.uploadedBy,
      documentId: document.id,
    };
    worker.contracts = worker.contracts.map((contract) =>
      contract.type === 'contrato'
        ? { ...contract, status: 'finiquitado' as WorkerStatus }
        : contract,
    );

    this.bump(worker);
    this.audit(
      body.tenantId,
      body.uploadedBy,
      'rrhh.termination.file_uploaded',
      worker,
      { documentId: document.id },
    );

    return {
      worker,
      document,
    };
  }

  auditLog(tenantId: string) {
    return this.auditEvents.filter((event) => event.tenantId === tenantId);
  }

  private applyFilters(query: ListWorkerDocumentationQueryDto) {
    const normalizedQuery = query.query?.trim().toLowerCase();
    const rut = query.rut?.trim().toLowerCase();

    return this.workers.filter((worker) => {
      if (worker.tenantId !== query.tenantId) return false;
      if (query.status && worker.status !== query.status) return false;
      if (rut && !worker.rut.toLowerCase().includes(rut)) return false;
      if (!this.matchesFilter(worker, query.filter as DocumentationFilter)) {
        return false;
      }
      if (!normalizedQuery) return true;

      return [
        worker.fullName,
        worker.rut,
        worker.company,
        worker.project,
        worker.jobTitle,
      ]
        .filter(Boolean)
        .some((value) => value!.toLowerCase().includes(normalizedQuery));
    });
  }

  private matchesFilter(
    worker: WorkerDocumentationRecord,
    filter: DocumentationFilter = 'todos',
  ) {
    switch (filter) {
      case 'finiquitados':
        return worker.status === 'finiquitado';
      case 'finiquitos_en_proceso':
        return worker.status === 'finiquito_en_proceso';
      case 'por_finiquitar':
        return worker.status === 'por_finiquitar';
      case 'con_anexos':
        return worker.contracts.some((contract) => contract.type === 'anexo');
      case 'con_documentos':
        return worker.documents.length > 0;
      case 'todos':
      default:
        return true;
    }
  }

  private findWorkerForTenant(workerId: string, tenantId: string) {
    const worker = this.workers.find((item) => item.id === workerId);
    if (!worker) {
      throw new NotFoundException('Trabajador no encontrado.');
    }
    if (worker.tenantId !== tenantId) {
      throw new ForbiddenException('El trabajador no pertenece a este tenant.');
    }
    return worker;
  }

  private buildDocument(
    body: CreateWorkerDocumentDto,
    uploadedBy: string,
    type: string,
  ): WorkerDocument {
    return {
      id: randomUUID(),
      type: type as DocumentType,
      fileName: body.fileName.trim(),
      mimeType: body.mimeType,
      sizeBytes: body.sizeBytes,
      storageKey: body.storageKey,
      uploadedAt: new Date().toISOString(),
      uploadedBy,
      description: body.description?.trim() || undefined,
    };
  }

  private bump(worker: WorkerDocumentationRecord) {
    worker.version += 1;
    worker.updatedAt = new Date().toISOString();
  }

  private audit(
    tenantId: string,
    actorUserId: string,
    action: string,
    worker: WorkerDocumentationRecord,
    metadata: Record<string, unknown> = {},
  ) {
    this.auditEvents.push({
      id: randomUUID(),
      tenantId,
      actorUserId,
      action,
      entityName: 'employee',
      entityId: worker.id,
      metadata,
      createdAt: new Date().toISOString(),
    });
  }

  private folderName(value: string) {
    return value
      .toLowerCase()
      .normalize('NFD')
      .replace(/[\u0300-\u036f]/g, '')
      .replace(/[^a-z0-9]+/g, '_')
      .replace(/^_+|_+$/g, '');
  }
}
