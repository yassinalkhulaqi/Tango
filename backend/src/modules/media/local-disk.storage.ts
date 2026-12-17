import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { randomBytes } from 'node:crypto';
import { mkdir, readFile, unlink, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { FileStorage, SaveFileInput, StoredFile } from './storage';

/// Keys are generated here and only ever looked up after matching
/// SAFE_KEY: no user-provided path segment reaches the filesystem.
export const SAFE_KEY = /^[a-z0-9-]+\.(png|jpg|webp)$/;

const CONTENT_TYPES: Record<string, string> = {
  png: 'image/png',
  jpg: 'image/jpeg',
  webp: 'image/webp',
};

@Injectable()
export class LocalDiskStorage implements FileStorage {
  private readonly root: string;
  private readonly publicBaseUrl: string;

  constructor(config: ConfigService) {
    this.root = resolve(config.get<string>('UPLOAD_DIR') ?? 'uploads');
    this.publicBaseUrl =
      config.get<string>('PUBLIC_MEDIA_BASE_URL') ?? '/api/v1/media';
  }

  private directory(): string {
    return join(this.root, 'avatars');
  }

  private pathFor(key: string): string | null {
    if (!SAFE_KEY.test(key)) return null;
    const directory = this.directory();
    const path = join(directory, key);
    // Defence in depth: the resolved path must stay inside the avatar dir.
    if (!resolve(path).startsWith(resolve(directory) + '/')) return null;
    return path;
  }

  async save(input: SaveFileInput): Promise<StoredFile> {
    const safeUser = input.userId.replace(/[^a-zA-Z0-9]/g, '').slice(0, 32);
    const key = `${safeUser}-${randomBytes(12).toString('hex')}.${input.extension}`;
    const path = this.pathFor(key);
    if (!path) throw new Error('Generated storage key failed validation');
    await mkdir(this.directory(), { recursive: true });
    await writeFile(path, input.bytes);
    return {
      key,
      url: `${this.publicBaseUrl}/avatars/${key}`,
      size: input.bytes.length,
      contentType: input.contentType,
    };
  }

  async read(key: string): Promise<{ bytes: Buffer; contentType: string } | null> {
    const path = this.pathFor(key);
    if (!path) return null;
    try {
      const bytes = await readFile(path);
      const extension = key.split('.').pop() ?? '';
      return { bytes, contentType: CONTENT_TYPES[extension] ?? 'application/octet-stream' };
    } catch {
      return null;
    }
  }

  async delete(key: string): Promise<void> {
    const path = this.pathFor(key);
    if (!path) return;
    try {
      await unlink(path);
    } catch {
      // Already gone: deletion is best effort.
    }
  }
}
