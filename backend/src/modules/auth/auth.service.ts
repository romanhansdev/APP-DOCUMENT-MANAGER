import { GoneException, Injectable } from '@nestjs/common';

export interface LoginRequest {
  email: string;
  password: string;
  deviceId: string;
}

/**
 * El login de prueba (que entregaba un token a cualquier correo) se retiró.
 * El inicio de sesión real está en /api/cumplimiento/auth/login (usuarios de la empresa),
 * /api/cumplimiento/trabajador/login (trabajadores) y /api/cumplimiento/fiscalizador/login.
 */
@Injectable()
export class AuthService {
  login(body: LoginRequest): never {
    void body;
    throw new GoneException('Usa POST /api/cumplimiento/auth/login');
  }

  refresh(refreshToken: string): never {
    void refreshToken;
    throw new GoneException('Usa POST /api/cumplimiento/auth/login');
  }
}
