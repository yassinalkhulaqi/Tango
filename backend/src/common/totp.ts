import { createHmac, randomBytes, timingSafeEqual } from 'node:crypto';

const BASE32_ALPHABET = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
const DEFAULT_STEP_SECONDS = 30;
const DEFAULT_DIGITS = 6;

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
  if (bits > 0) output += BASE32_ALPHABET[(value << (5 - bits)) & 31];
  return output;
}

export function base32Decode(input: string): Buffer {
  const cleaned = input.toUpperCase().replace(/[^A-Z2-7]/g, '');
  let bits = 0;
  let value = 0;
  const bytes: number[] = [];
  for (const char of cleaned) {
    const index = BASE32_ALPHABET.indexOf(char);
    if (index < 0) continue;
    value = (value << 5) | index;
    bits += 5;
    if (bits >= 8) {
      bytes.push((value >>> (bits - 8)) & 0xff);
      bits -= 8;
    }
  }
  return Buffer.from(bytes);
}

export function generateTotpSecret(bytes = 20): string {
  return base32Encode(randomBytes(bytes));
}

export function hotp(secret: string, counter: number, digits = DEFAULT_DIGITS): string {
  const key = base32Decode(secret);
  const message = Buffer.alloc(8);
  message.writeUInt32BE(Math.floor(counter / 2 ** 32), 0);
  message.writeUInt32BE(counter >>> 0, 4);
  const digest = createHmac('sha1', key).update(message).digest();
  const offset = digest[digest.length - 1] & 0x0f;
  const binary =
    ((digest[offset] & 0x7f) << 24) |
    ((digest[offset + 1] & 0xff) << 16) |
    ((digest[offset + 2] & 0xff) << 8) |
    (digest[offset + 3] & 0xff);
  return (binary % 10 ** digits).toString().padStart(digits, '0');
}

export function totp(
  secret: string,
  at: number = Date.now(),
  step = DEFAULT_STEP_SECONDS,
  digits = DEFAULT_DIGITS,
): string {
  return hotp(secret, Math.floor(at / 1000 / step), digits);
}

export interface VerifyTotpOptions {
  window?: number;
  at?: number;
  step?: number;
  digits?: number;
}

export function verifyTotp(
  secret: string,
  code: string,
  options: VerifyTotpOptions = {},
): boolean {
  const digits = options.digits ?? DEFAULT_DIGITS;
  const step = options.step ?? DEFAULT_STEP_SECONDS;
  const at = options.at ?? Date.now();
  const window = options.window ?? 1;
  const normalized = (code ?? '').replace(/\D/g, '');
  if (normalized.length !== digits) return false;

  const counter = Math.floor(at / 1000 / step);
  for (let offset = -window; offset <= window; offset++) {
    const candidate = hotp(secret, counter + offset, digits);
    const expected = Buffer.from(candidate);
    const actual = Buffer.from(normalized);
    if (expected.length === actual.length && timingSafeEqual(expected, actual)) {
      return true;
    }
  }
  return false;
}

export function otpauthUri(options: {
  issuer: string;
  account: string;
  secret: string;
  digits?: number;
  step?: number;
}): string {
  const issuer = options.issuer;
  const account = options.account;
  const label = encodeURIComponent(`${issuer}:${account}`);
  const params = new URLSearchParams({
    secret: options.secret,
    issuer,
    algorithm: 'SHA1',
    digits: `${options.digits ?? DEFAULT_DIGITS}`,
    period: `${options.step ?? DEFAULT_STEP_SECONDS}`,
  });
  return `otpauth://totp/${label}?${params.toString()}`;
}

export function generateRecoveryCodes(count = 8): string[] {
  return Array.from({ length: count }, () => {
    const raw = base32Encode(randomBytes(10)).slice(0, 12);
    return raw.match(/.{1,4}/g)!.join('-');
  });
}

export function normalizeRecoveryCode(code: string): string {
  return (code ?? '').replace(/[^A-Za-z0-9]/g, '').toUpperCase();
}
