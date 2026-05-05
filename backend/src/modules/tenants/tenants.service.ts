import { Injectable } from '@nestjs/common';

@Injectable()
export class TenantsService {
  findAll() {
    return [
      {
        id: '11111111-1111-1111-1111-111111111111',
        name: 'Pullmahue',
        slug: 'pullmahue',
        status: 'active',
      },
    ];
  }

  findModules(tenantId: string) {
    return {
      tenantId,
      modules: [
        'rrhh',
        'prevencion',
        'bodega',
        'calidad',
        'documentos',
      ],
    };
  }
}

