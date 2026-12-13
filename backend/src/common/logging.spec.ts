import { resolveLoggerLevels } from './logging';

describe('resolveLoggerLevels', () => {
  it('defaults to info level', () => {
    expect(resolveLoggerLevels()).toEqual(['error', 'warn', 'log']);
    expect(resolveLoggerLevels('unknown')).toEqual(['error', 'warn', 'log']);
  });

  it('narrows to error only', () => {
    expect(resolveLoggerLevels('error')).toEqual(['error']);
  });

  it('maps warn and info aliases', () => {
    expect(resolveLoggerLevels('WARN')).toEqual(['error', 'warn']);
    expect(resolveLoggerLevels('log')).toEqual(['error', 'warn', 'log']);
  });

  it('widens to debug and verbose', () => {
    expect(resolveLoggerLevels('debug')).toEqual(['error', 'warn', 'log', 'debug']);
    expect(resolveLoggerLevels('trace')).toEqual([
      'error',
      'warn',
      'log',
      'debug',
      'verbose',
    ]);
  });
});
