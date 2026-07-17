import {
  IsIn,
  IsISO8601,
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsString,
  IsUUID,
  Length,
  Matches,
  Max,
  Min,
} from 'class-validator';
import { Transform } from 'class-transformer';

import {
  ALLOWED_DOCUMENT_MIME_TYPES,
  DOCUMENT_TYPES,
  DOCUMENTATION_FILTERS,
  MAX_DOCUMENT_SIZE_BYTES,
  WORKER_STATUSES,
} from './rrhh-documentation.types';

const safeTextRegex = /^[\p{L}\p{N}\s.,:;_\-()/#@+]+$/u;
const storageKeyRegex = /^[a-zA-Z0-9][a-zA-Z0-9/_\-.]{1,240}$/;
const fileNameRegex = /^[^<>:"|?*\u0000-\u001F/\\]{1,160}$/;

export class ListWorkerDocumentationQueryDto {
  @IsUUID()
  tenantId!: string;

  @IsOptional()
  @IsIn(DOCUMENTATION_FILTERS)
  filter?: string;

  @IsOptional()
  @IsIn(WORKER_STATUSES)
  status?: string;

  @IsOptional()
  @IsString()
  @Length(3, 16)
  @Matches(/^[0-9.kK-]+$/)
  rut?: string;

  @IsOptional()
  @IsString()
  @Length(1, 80)
  @Matches(safeTextRegex)
  query?: string;

  @IsOptional()
  @Transform(({ value }) => Number(value))
  @IsInt()
  @Min(1)
  @Max(250)
  limit?: number = 100;
}

export class TenantQueryDto {
  @IsUUID()
  tenantId!: string;
}

export class CreateWorkerDocumentDto {
  @IsUUID()
  tenantId!: string;

  @IsUUID()
  uploadedBy!: string;

  @IsIn(DOCUMENT_TYPES)
  type!: string;

  @IsString()
  @Length(1, 160)
  @Matches(fileNameRegex)
  fileName!: string;

  @IsIn(ALLOWED_DOCUMENT_MIME_TYPES)
  mimeType!: string;

  @IsInt()
  @Min(1)
  @Max(MAX_DOCUMENT_SIZE_BYTES)
  sizeBytes!: number;

  @IsString()
  @Length(2, 240)
  @Matches(storageKeyRegex)
  storageKey!: string;

  @IsOptional()
  @IsString()
  @Length(0, 240)
  @Matches(safeTextRegex)
  description?: string;
}

export class RequestTerminationDto {
  @IsUUID()
  tenantId!: string;

  @IsUUID()
  requestedBy!: string;

  @IsString()
  @IsNotEmpty()
  @Length(5, 240)
  @Matches(safeTextRegex)
  reason!: string;

  @IsISO8601({ strict: true })
  scheduledFor!: string;
}

export class UploadTerminationFileDto extends CreateWorkerDocumentDto {
  @IsUUID()
  uploadedBy!: string;
}
