import { Injectable } from '@nestjs/common';

export interface LoginRequest {
  email: string;
  password: string;
  deviceId: string;
}

@Injectable()
export class AuthService {
  login(body: LoginRequest) {
    return {
      message: 'Login pendiente de implementación real.',
      accessToken: 'stub-access-token',
      refreshToken: 'stub-refresh-token',
      user: {
        id: '00000000-0000-0000-0000-000000000001',
        email: body.email,
      },
      deviceId: body.deviceId,
    };
  }

  refresh(refreshToken: string) {
    return {
      message: 'Refresh pendiente de implementación real.',
      refreshToken,
      accessToken: 'stub-access-token-refreshed',
    };
  }
}

