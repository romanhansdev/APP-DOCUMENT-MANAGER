import { Controller, Get } from '@nestjs/common';

@Controller('files')
export class FilesController {
  @Get('health')
  health() {
    return {
      storage: 'pending',
      strategy: 'minio-or-s3',
    };
  }
}

