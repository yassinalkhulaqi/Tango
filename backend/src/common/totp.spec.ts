import {
  base32Decode,
  base32Encode,
  generateRecoveryCodes,
  generateTotpSecret,
  hotp,
  normalizeRecoveryCode,
  otpauthUri,
  totp,
  verifyTotp,
} from './totp';

// RFC 4226 test key: ASCII "12345678901234567890".
const RFC_SECRET = base32Encode(Buffer.from('12345678901234567890'));

describe('base32', () => {
  it('round-trips arbitrary bytes', () => {
    const bytes = Buffer.from([0, 1, 2, 250, 251, 252, 253, 254, 255]);
    expect(base32Decode(base32Encode(bytes))).toEqual(bytes);
  });

  it('ignores separators and lowercase when decoding', () => {
    expect(base32Decode('gezd gnbv-gy3t')).toEqual(base32Decode('GEZDGNBVGY3T'));
  });
});

describe('hotp', () => {
  it('matches the RFC 4226 vectors', () => {
    const expected = [
      '755224',
      '287082',
      '359152',
      '969429',
      '338314',
      '254676',
      '287922',
      '162583',
      '399871',
      '520489',
    ];
    expected.forEach((code, counter) => {
      expect(hotp(RFC_SECRET, counter)).toBe(code);
    });
  });
});

describe('totp', () => {
  it('matches the RFC 6238 SHA1 vector', () => {
    // T = 59s, 8 digits.
    expect(totp(RFC_SECRET, 59_000, 30, 8)).toBe('94287082');
  });

  it('verifies the current code inside the drift window', () => {
    const at = 1_800_000_000_000;
    const code = totp(RFC_SECRET, at);
    expect(verifyTotp(RFC_SECRET, code, { at })).toBe(true);
    expect(verifyTotp(RFC_SECRET, code, { at: at + 30_000 })).toBe(true);
    expect(verifyTotp(RFC_SECRET, code, { at: at + 30_000, window: 0 })).toBe(false);
    expect(verifyTotp(RFC_SECRET, code, { at: at + 120_000 })).toBe(false);
  });

  it('rejects malformed codes', () => {
    const at = 1_800_000_000_000;
    expect(verifyTotp(RFC_SECRET, '123', { at })).toBe(false);
    expect(verifyTotp(RFC_SECRET, 'abcdef', { at })).toBe(false);
    expect(verifyTotp(RFC_SECRET, '', { at })).toBe(false);
  });

  it('accepts codes with spaces or non-digit separators', () => {
    const at = 1_800_000_000_000;
    const code = totp(RFC_SECRET, at);
    const spaced = `${code.slice(0, 3)} ${code.slice(3)}`;
    expect(verifyTotp(RFC_SECRET, spaced, { at })).toBe(true);
  });
});

describe('secrets and URIs', () => {
  it('generates unique base32 secrets', () => {
    const a = generateTotpSecret();
    const b = generateTotpSecret();
    expect(a).toMatch(/^[A-Z2-7]+$/);
    expect(a).not.toBe(b);
    expect(base32Decode(a)).toHaveLength(20);
  });

  it('builds an otpauth URI', () => {
    const uri = otpauthUri({
      issuer: 'CodeBro',
      account: 'learner@codebro.app',
      secret: 'ABC234',
    });
    expect(uri).toContain('otpauth://totp/CodeBro%3Alearner%40codebro.app');
    expect(uri).toContain('secret=ABC234');
    expect(uri).toContain('issuer=CodeBro');
    expect(uri).toContain('digits=6');
    expect(uri).toContain('period=30');
  });
});

describe('recovery codes', () => {
  it('generates unique grouped codes', () => {
    const codes = generateRecoveryCodes();
    expect(codes).toHaveLength(8);
    expect(new Set(codes).size).toBe(8);
    for (const code of codes) {
      expect(code).toMatch(/^[A-Z2-7]{4}-[A-Z2-7]{4}-[A-Z2-7]{4}$/);
    }
  });

  it('normalizes user input', () => {
    expect(normalizeRecoveryCode('a1b2-c3d4 e5f6')).toBe('A1B2C3D4E5F6');
  });
});
