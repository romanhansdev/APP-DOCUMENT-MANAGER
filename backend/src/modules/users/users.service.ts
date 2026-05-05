import { Injectable } from '@nestjs/common';

@Injectable()
export class UsersService {
  findOne(userId: string) {
    return {
      id: userId,
      fullName: 'Usuario Demo',
      email: 'demo@documentmanager.cl',
      tenantRoles: [
        {
          tenantId: '11111111-1111-1111-1111-111111111111',
          role: 'admin',
        },
      ],
    };
  }
}

