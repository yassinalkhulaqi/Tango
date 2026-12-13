import { LogLevel } from '@nestjs/common';

const ORDER: LogLevel[] = ['error', 'warn', 'log', 'debug', 'verbose'];

export function resolveLoggerLevels(raw?: string): LogLevel[] {
  const normalized = (raw ?? 'info').trim().toLowerCase();
  switch (normalized) {
    case 'error':
      return ['error'];
    case 'warn':
    case 'warning':
      return ['error', 'warn'];
    case 'info':
    case 'log':
      return ['error', 'warn', 'log'];
    case 'debug':
      return ['error', 'warn', 'log', 'debug'];
    case 'verbose':
    case 'trace':
      return ORDER;
    default:
      return ['error', 'warn', 'log'];
  }
}
