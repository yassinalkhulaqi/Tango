import {
  createCipheriv,
  createDecipheriv,
  hkdfSync,
  randomBytes,
} from 'node:crypto';

const VERSION = 'v1';
const ALGORITHM = 'aes-256-gcm';
const IV_BYTES = 12;
const KEY_BYTES = 32;

/**
 * Encrypts TOTP secrets at rest with AES-256-GCM. The key comes from
 * MFA_ENCRYPTION_KEY (base64, 32 bytes) when configured; otherwise it is
 * derived from the JWT access secret with HKDF so local/dev environments keep
 * working. Production deployments should set a dedicated key.
 */
export class MfaCrypto {
  constructor(private readonly key: Buffer) {
    if (key.length !== KEY_BYTES) {
      throw new Error(`MFA key must be ${KEY_BYTES} bytes`);
    }
  }

  static fromConfig(options: {
    mfaEncryptionKey?: string;
    jwtAccessSecret?: string;
  }): MfaCrypto {
    const raw = options.mfaEncryptionKey?.trim();
    if (raw) {
      const decoded = Buffer.from(raw, 'base64');
      if (decoded.length !== KEY_BYTES) {
        throw new Error('MFA_ENCRYPTION_KEY must be 32 bytes encoded as base64');
      }
      return new MfaCrypto(decoded);
    }
    if (!options.jwtAccessSecret) {
      throw new Error('MFA_ENCRYPTION_KEY or JWT_ACCESS_SECRET must be configured');
    }
    const derived = Buffer.from(
      hkdfSync(
        'sha256',
        options.jwtAccessSecret,
        'codebro-mfa',
        'totp-secret-encryption',
        KEY_BYTES,
      ),
    );
    return new MfaCrypto(derived);
  }

  encrypt(plaintext: string): string {
    const iv = randomBytes(IV_BYTES);
    const cipher = createCipheriv(ALGORITHM, this.key, iv);
    const ciphertext = Buffer.concat([
      cipher.update(plaintext, 'utf8'),
      cipher.final(),
    ]);
    const tag = cipher.getAuthTag();
    return [
      VERSION,
      iv.toString('base64url'),
      tag.toString('base64url'),
      ciphertext.toString('base64url'),
    ].join(':');
  }

  decrypt(payload: string): string {
    const [version, ivPart, tagPart, dataPart] = payload.split(':');
    if (version !== VERSION || !ivPart || !tagPart || dataPart === undefined) {
      throw new Error('Malformed encrypted MFA secret');
    }
    const decipher = createDecipheriv(
      ALGORITHM,
      this.key,
      Buffer.from(ivPart, 'base64url'),
    );
    decipher.setAuthTag(Buffer.from(tagPart, 'base64url'));
    return Buffer.concat([
      decipher.update(Buffer.from(dataPart, 'base64url')),
      decipher.final(),
    ]).toString('utf8');
  }
}
