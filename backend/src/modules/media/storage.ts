export interface SaveFileInput {
  userId: string;
  bytes: Buffer;
  extension: string;
  contentType: string;
}

export interface StoredFile {
  key: string;
  url: string;
  size: number;
  contentType: string;
}

/// Storage abstraction for user media. The local-disk implementation is the
/// development default; a cloud bucket only needs to implement this contract.
export interface FileStorage {
  save(input: SaveFileInput): Promise<StoredFile>;
  read(key: string): Promise<{ bytes: Buffer; contentType: string } | null>;
  delete(key: string): Promise<void>;
}

export const FILE_STORAGE = Symbol('FILE_STORAGE');
