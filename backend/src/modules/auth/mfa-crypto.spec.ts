import { randomBytes } from 'node:crypto';
import { MfaCrypto } from './mfa-crypto';

const key = randomBytes(32).toString('base64');

describe('MfaCrypto', () => {
  it('round-trips a secret with authenticated encryption', () => {
    const crypto = MfaCrypto.fromConfig({ mfaEncryptionKey: key });
    const secret = 'JBSWY3DPEHPK3PXP';

    const encrypted = crypto.encrypt(secret);
    expect(encrypted).toMatch(/^v1:/);
    expect(encrypted).not.toContain(secret);
    expect(crypto.decrypt(encrypted)).toBe(secret);
  });

  it('produces a different ciphertext each time (random IV)', () => {
    const crypto = MfaCrypto.fromConfig({ mfaEncryptionKey: key });
    expect(crypto.encrypt('same')).not.toBe(crypto.encrypt('same'));
  });

  it('rejects tampering (GCM tag mismatch)', () => {
    const crypto = MfaCrypto.fromConfig({ mfaEncryptionKey: key });
    const parts = crypto.encrypt('secret').split(':');
    parts[3] = Buffer.from('tampered').toString('base64url');
    expect(() => crypto.decrypt(parts.join(':'))).toThrow();
  });

  it('rejects malformed payloads', () => {
    const crypto = MfaCrypto.fromConfig({ mfaEncryptionKey: key });
    expect(() => crypto.decrypt('nope')).toThrow('Malformed encrypted MFA secret');
    expect(() => crypto.decrypt('v2:a:b:c')).toThrow('Malformed encrypted MFA secret');
  });

  it('derives a key from the JWT secret when no dedicated key is set', () => {
    const crypto = MfaCrypto.fromConfig({ jwtAccessSecret: 'access-secret' });
    expect(crypto.decrypt(crypto.encrypt('abc'))).toBe('abc');
  });

  it('rejects keys of the wrong size', () => {
    expect(() =>
      MfaCrypto.fromConfig({ mfaEncryptionKey: Buffer.from('short').toString('base64') }),
    ).toThrow('32 bytes');
    expect(() => MfaCrypto.fromConfig({})).toThrow('must be configured');
  });
});
