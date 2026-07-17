import { test } from 'node:test';
import { strict as assert } from 'node:assert';
import { BadRequestException, ForbiddenException } from '@nestjs/common';

import { RrhhDocumentationService } from './rrhh-documentation.service';

const tenantId = '11111111-1111-1111-1111-111111111111';
const userId = '00000000-0000-0000-0000-000000000001';
const wrongTenantId = '22222222-2222-2222-2222-222222222222';
const workerWithTermination = '10000000-0000-0000-0000-000000000002';
const activeWorker = '10000000-0000-0000-0000-000000000001';

test('filters workers with annexes', () => {
  const service = new RrhhDocumentationService();

  const workers = service.list({
    tenantId,
    filter: 'con_anexos',
    limit: 100,
  });

  assert.equal(workers.length, 1);
  assert.equal(workers[0].id, workerWithTermination);
});

test('builds export manifests scoped by filter', () => {
  const service = new RrhhDocumentationService();

  const manifest = service.exportManifest({
    tenantId,
    filter: 'finiquitos_en_proceso',
    limit: 100,
  });

  assert.equal(manifest.totalWorkers, 1);
  assert.equal(manifest.folders[0].status, 'finiquito_en_proceso');
});

test('rejects document upload from another tenant', () => {
  const service = new RrhhDocumentationService();

  assert.throws(
    () =>
      service.addDocument(activeWorker, {
        tenantId: wrongTenantId,
        uploadedBy: userId,
        type: 'certificado',
        fileName: 'certificado.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 1024,
        storageKey: 'tenants/demo/certificado.pdf',
      }),
    ForbiddenException,
  );
});

test('requires termination request before uploading termination file', () => {
  const service = new RrhhDocumentationService();

  assert.throws(
    () =>
      service.uploadTerminationFile(activeWorker, {
        tenantId,
        uploadedBy: userId,
        type: 'finiquito',
        fileName: 'finiquito.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 1024,
        storageKey: 'tenants/demo/finiquito.pdf',
      }),
    BadRequestException,
  );
});

test('uploads termination file and marks worker as terminated', () => {
  const service = new RrhhDocumentationService();

  const result = service.uploadTerminationFile(workerWithTermination, {
    tenantId,
    uploadedBy: userId,
    type: 'finiquito',
    fileName: 'finiquito.pdf',
    mimeType: 'application/pdf',
    sizeBytes: 1024,
    storageKey: 'tenants/demo/finiquito.pdf',
  });

  assert.equal(result.worker.status, 'finiquitado');
  assert.equal(result.document.type, 'finiquito');
  assert.equal(result.worker.termination?.status, 'uploaded');
});
