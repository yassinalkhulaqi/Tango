import { Role } from '@prisma/client';

export interface JwtPayload {
  sub: string;
  email?: string;
  role?: Role;
  type: 'access' | 'refresh' | 'mfa' | 'step_up';
  jti?: string;
  sid?: string;
  iat?: number;
  exp?: number;
}

export interface AuthUser {
  id: string;
  email?: string;
  role: Role;
  sessionId?: string;
}
