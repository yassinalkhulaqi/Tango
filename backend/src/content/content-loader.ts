import * as fs from 'node:fs';
import * as path from 'node:path';
import {
  LessonContentFile,
  validateLessonContent,
} from './content-schema';

/**
 * Shipped lesson content lives in `backend/content/lessons/<lessonId>.json`.
 * `process.cwd()` is the backend root in both ts-node (seed) and Jest.
 */
export const DEFAULT_CONTENT_DIR = path.join(
  process.cwd(),
  'content',
  'lessons',
);

const SAFE_ID = /^[a-zA-Z0-9][a-zA-Z0-9_-]*$/;

export function contentFilePath(
  lessonId: string,
  dir: string = DEFAULT_CONTENT_DIR,
): string {
  if (!SAFE_ID.test(lessonId)) {
    throw new Error(`Refusing to read content for unsafe lesson id: ${lessonId}`);
  }
  return path.join(dir, `${lessonId}.json`);
}

/**
 * Loads and validates one lesson's content. Returns null when no content file
 * exists (the seed then falls back to generated placeholder content). Throws
 * when a file exists but is invalid, so bad content fails loudly.
 */
export function loadLessonContent(
  lessonId: string,
  dir: string = DEFAULT_CONTENT_DIR,
): LessonContentFile | null {
  const file = contentFilePath(lessonId, dir);
  if (!fs.existsSync(file)) return null;
  const raw = JSON.parse(fs.readFileSync(file, 'utf8')) as unknown;
  const errors = validateLessonContent(raw, lessonId);
  if (errors.length > 0) {
    throw new Error(
      `Invalid lesson content in ${path.relative(process.cwd(), file)}:\n- ${errors.join('\n- ')}`,
    );
  }
  return raw as LessonContentFile;
}

/** Loads every content file; keyed by lessonId. Invalid files throw. */
export function loadAllLessonContent(
  dir: string = DEFAULT_CONTENT_DIR,
): Map<string, LessonContentFile> {
  const result = new Map<string, LessonContentFile>();
  if (!fs.existsSync(dir)) return result;
  for (const entry of fs.readdirSync(dir)) {
    if (!entry.endsWith('.json')) continue;
    const lessonId = entry.slice(0, -'.json'.length);
    const content = loadLessonContent(lessonId, dir);
    if (content) result.set(lessonId, content);
  }
  return result;
}
