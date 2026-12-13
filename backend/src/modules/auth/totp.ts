import { createHmac, timingSafeEqual } from 'node:crypto';

const BASE32_ALPHABET = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

export const TOTP_DIGITS = 6;
export const TOTP_PERIOD_SECONDS = 30;

export function base32Encode(buffer: Buffer): string {
  let bits = 0;
  let value = 0;
  let output = '';
  for (const byte of buffer) {
    value = (value << 8) | byte;
    bits += 8;
    while (bits >= 5) {
      output += BASE32_ALPHABET[(value >>> (bits - 5)) & 31];
      bits -= 5;
    }
  }
  if (bits > 0) {
    output += BASE32_ALPHABET[(value << (5 - bits)) & 31];
  }
  return output;
}

export function base32Decode(input: string): Buffer {
  const normalized = input.toUpperCase().replace(/[\s=]/g, '');
  let bits = 0;
  let value = 0;
  const bytes: number[] = [];
  for (const char of normalized) {
    const index = BASE32_ALPHABET.indexOf(char);
    if (index === -1) throw new Error('Invalid base32 character');
    value = (value << 5) | index;
    bits += 5;
    if (bits >= 8) {
      bytes.push((value >>> (bits - 8)) & 0xff);
      bits -= 8;
    }
  }
  return Buffer.from(bytes);
}

export function hotp(
  secret: Buffer,
  counter: number,
  digits: number = TOTP_DIGITS,
): string {
  const message = Buffer.alloc(8);
  message.writeBigUInt64BE(BigInt(counter));
  const digest = createHmac('sha1', secret).update(message).digest();
  const offset = digest[digest.length - 1] & 0x0f;
  const binary =
    ((digest[offset] & 0x7f) << 24) |
    ((digest[offset + 1] & 0xff) << 16) |
    ((digest[offset + 2] & 0xff) << 8) |
    (digest[offset + 3] & 0xff);
  return String(binary % 10 ** digits).padStart(digits, '0');
}

export function totpCode(
  secret: Buffer,
  timeMs: number,
  digits: number = TOTP_DIGITS,
  periodSeconds: number = TOTP_PERIOD_SECONDS,
): string {
  const counter = Math.floor(timeMs / 1000 / periodSeconds);
  return hotp(secret, counter, digits);
}

export interface VerifyTotpOptions {
  now?: number;
  window?: number;
  digits?: number;
  periodSeconds?: number;
}

/**
 * Verifies a TOTP code allowing `window` steps of clock skew on each side
 * (default ±1 step = ±30 s). Comparison is constant-time per candidate.
 */
export function verifyTotp(
  secret: Buffer,
  code: string,
  options: VerifyTotpOptions = {},
): boolean {
  const normalized = code.replace(/\s+/g, '');
  const digits = options.digits ?? TOTP_DIGITS;
  if (!new RegExp(`^\\d{${digits}}$`).test(normalized)) return false;
  const now = options.now ?? Date.now();
  const window = options.window ?? 1;
  const periodMs = (options.periodSeconds ?? TOTP_PERIOD_SECONDS) * 1000;
  const expected = Buffer.from(normalized);
  let valid = false;
  for (let offset = -window; offset <= window; offset += 1) {
    const candidate = Buffer.from(
      totpCode(secret, now + offset * periodMs, digits, options.periodSeconds),
    );
    if (candidate.length === expected.length && timingSafeEqual(candidate, expected)) {
      valid = true;
    }
  }
  return valid;
}
