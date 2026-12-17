import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { LocalDiskStorage } from './local-disk.storage';

describe('LocalDiskStorage', () => {
  let root: string;
  let storage: LocalDiskStorage;

  const config = (values: Record<string, string>) => ({
    get: (key: string) => values[key],
  });

  beforeEach(async () => {
    root = await mkdtemp(join(tmpdir(), 'codebro-uploads-'));
    storage = new LocalDiskStorage(
      config({ UPLOAD_DIR: root, PUBLIC_MEDIA_BASE_URL: '/api/v1/media' }) as never,
    );
  });

  afterEach(async () => {
    await rm(root, { recursive: true, force: true });
  });

  it('saves a generated key and reads it back', async () => {
    const stored = await storage.save({
      userId: 'user/../1',
      bytes: Buffer.from('image-bytes'),
      extension: 'png',
      contentType: 'image/png',
    });

    expect(stored.key).toMatch(/^user1-[0-9a-f]{24}\.png$/);
    expect(stored.url).toBe(`/api/v1/media/avatars/${stored.key}`);
    expect(stored.size).toBe(11);

    const read = await storage.read(stored.key);
    expect(read?.contentType).toBe('image/png');
    expect(read?.bytes.toString()).toBe('image-bytes');
  });

  it('refuses keys that could escape the avatar directory', async () => {
    for (const key of [
      '../../etc/passwd',
      '..%2Fsecret.png',
      'a/b.png',
      'user.png',
      'user.exe',
      'user.PNG',
    ]) {
      expect(await storage.read(key)).toBeNull();
    }
  });

  it('returns null for a well-formed but missing key', async () => {
    expect(await storage.read('user-1-deadbeefdeadbeefdeadbeef.png')).toBeNull();
  });

  it('deletes files and tolerates missing ones', async () => {
    const stored = await storage.save({
      userId: 'user-1',
      bytes: Buffer.from('x'),
      extension: 'jpg',
      contentType: 'image/jpeg',
    });
    await storage.delete(stored.key);
    expect(await storage.read(stored.key)).toBeNull();
    await expect(storage.delete(stored.key)).resolves.toBeUndefined();
    await expect(storage.delete('../escape.png')).resolves.toBeUndefined();
  });

  it('serves files written by an earlier process', async () => {
    const avatars = join(root, 'avatars');
    await (await import('node:fs/promises')).mkdir(avatars, { recursive: true });
    await writeFile(join(avatars, 'user-1-abcdefabcdefabcdefabcd.webp'), 'old');
    const read = await storage.read('user-1-abcdefabcdefabcdefabcd.webp');
    expect(read?.contentType).toBe('image/webp');
  });
});
