import { base32Decode, base32Encode, hotp, totpCode, verifyTotp } from './totp';

describe('base32', () => {
  it('round-trips arbitrary bytes', () => {
    const bytes = Buffer.from('codebro-mfa-secret');
    expect(base32Decode(base32Encode(bytes))).toEqual(bytes);
  });

  it('matches RFC 4648 vectors', () => {
    expect(base32Encode(Buffer.from('foo'))).toBe('MZXW6');
    expect(base32Encode(Buffer.from('foobar'))).toBe('MZXW6YTBOI');
    expect(base32Decode('MZXW6YTBOI').toString()).toBe('foobar');
    expect(base32Decode('mzxw6ytboi======').toString()).toBe('foobar');
  });

  it('rejects invalid characters', () => {
    expect(() => base32Decode('MZXW!')).toThrow('Invalid base32 character');
  });
});

describe('TOTP (RFC 6238 SHA-1 vectors)', () => {
  // 20-byte ASCII secret from the RFC; 8-digit reference values. The 6-digit
  // codes are the last six digits of the 8-digit values.
  const secret = Buffer.from('12345678901234567890');
  const vectors: Array<[number, string]> = [
    [59, '94287082'],
    [1111111109, '07081804'],
    [1111111111, '14050471'],
    [1234567890, '89005924'],
    [2000000000, '69279037'],
    [20000000000, '65353130'],
  ];

  it.each(vectors)('t=%i seconds', (seconds, expected) => {
    const timeMs = seconds * 1000;
    expect(totpCode(secret, timeMs, 8)).toBe(expected);
    expect(totpCode(secret, timeMs, 6)).toBe(expected.slice(-6));
    expect(hotp(secret, Math.floor(seconds / 30), 8)).toBe(expected);
  });

  it('accepts the current code and one step of skew', () => {
    const now = 1234567890 * 1000;
    const current = totpCode(secret, now);
    const previous = totpCode(secret, now - 30_000);
    const next = totpCode(secret, now + 30_000);
    const twoStepsAway = totpCode(secret, now + 60_000);

    expect(verifyTotp(secret, current, { now })).toBe(true);
    expect(verifyTotp(secret, previous, { now })).toBe(true);
    expect(verifyTotp(secret, next, { now })).toBe(true);
    expect(verifyTotp(secret, twoStepsAway, { now })).toBe(false);
    expect(verifyTotp(secret, twoStepsAway, { now, window: 2 })).toBe(true);
  });

  it('rejects malformed and wrong-length codes', () => {
    const now = 1234567890 * 1000;
    expect(verifyTotp(secret, 'abcdef', { now })).toBe(false);
    expect(verifyTotp(secret, '12345', { now })).toBe(false);
    expect(verifyTotp(secret, '1234567', { now })).toBe(false);
    expect(verifyTotp(secret, '000000', { now })).toBe(false);
  });

  it('tolerates spaces in user input', () => {
    const now = 1234567890 * 1000;
    const code = totpCode(secret, now);
    expect(verifyTotp(secret, `${code.slice(0, 3)} ${code.slice(3)}`, { now })).toBe(true);
  });
});
