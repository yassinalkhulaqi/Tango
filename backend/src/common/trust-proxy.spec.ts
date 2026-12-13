import { trustProxyValue } from './trust-proxy';

describe('trustProxyValue', () => {
  it('defaults to disabled', () => {
    expect(trustProxyValue()).toBe(false);
    expect(trustProxyValue('  ')).toBe(false);
    expect(trustProxyValue('false')).toBe(false);
  });

  it('accepts booleans and hop counts', () => {
    expect(trustProxyValue('true')).toBe(true);
    expect(trustProxyValue('0')).toBe(0);
    expect(trustProxyValue('2')).toBe(2);
  });

  it('passes named presets through', () => {
    expect(trustProxyValue('loopback')).toBe('loopback');
    expect(trustProxyValue('10.0.0.0/8')).toBe('10.0.0.0/8');
  });

  it('rejects negative or fractional hop counts', () => {
    expect(trustProxyValue('-1')).toBe('-1');
    expect(trustProxyValue('1.5')).toBe('1.5');
  });
});
