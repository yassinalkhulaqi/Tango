import { sniffImage } from './image';

const png = Buffer.concat([
  Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
  Buffer.alloc(16),
]);
const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10]);
const webp = Buffer.concat([
  Buffer.from('RIFF', 'ascii'),
  Buffer.from([0x24, 0x00, 0x00, 0x00]),
  Buffer.from('WEBP', 'ascii'),
  Buffer.alloc(8),
]);

describe('sniffImage', () => {
  it('recognizes PNG, JPEG and WebP by magic bytes', () => {
    expect(sniffImage(png)).toEqual({ extension: 'png', contentType: 'image/png' });
    expect(sniffImage(jpeg)).toEqual({ extension: 'jpg', contentType: 'image/jpeg' });
    expect(sniffImage(webp)).toEqual({ extension: 'webp', contentType: 'image/webp' });
  });

  it('rejects non-images even when they claim to be one', () => {
    expect(sniffImage(Buffer.from('<?php echo 1; ?>'))).toBeNull();
    expect(sniffImage(Buffer.from('GIF89a'))).toBeNull();
    expect(sniffImage(Buffer.alloc(0))).toBeNull();
  });

  it('rejects truncated signatures', () => {
    expect(sniffImage(Buffer.from([0x89, 0x50]))).toBeNull();
    expect(sniffImage(Buffer.from([0xff, 0xd8]))).toBeNull();
  });
});
