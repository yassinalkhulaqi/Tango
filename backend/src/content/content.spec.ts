import * as fs from 'node:fs';
import * as path from 'node:path';
import {
  CONTENT_SCHEMA_VERSION,
  validateLessonContent,
} from './content-schema';
import {
  contentFilePath,
  loadAllLessonContent,
  loadLessonContent,
} from './content-loader';

const CONTENT_DIR = path.join(process.cwd(), 'content', 'lessons');

describe('lesson content files', () => {
  it('ships at least the first Flutter module lessons', () => {
    const files = fs.existsSync(CONTENT_DIR)
      ? fs.readdirSync(CONTENT_DIR).filter((f) => f.endsWith('.json'))
      : [];
    expect(files.length).toBeGreaterThanOrEqual(3);
  });

  it('every shipped file validates and matches its file name', () => {
    const all = loadAllLessonContent();
    for (const file of fs.readdirSync(CONTENT_DIR)) {
      if (!file.endsWith('.json')) continue;
      const lessonId = file.slice(0, -'.json'.length);
      const raw = JSON.parse(
        fs.readFileSync(path.join(CONTENT_DIR, file), 'utf8'),
      );
      const errors = validateLessonContent(raw, lessonId);
      expect(errors).toEqual([]);
      expect(all.has(lessonId)).toBe(true);
      expect(all.get(lessonId)?.lessonId).toBe(lessonId);
    }
  });

  it('loads a known lesson and returns null for a missing one', () => {
    const first = fs
      .readdirSync(CONTENT_DIR)
      .find((f) => f.endsWith('.json'))!;
    const id = first.slice(0, -'.json'.length);
    expect(loadLessonContent(id)?.schemaVersion).toBe(CONTENT_SCHEMA_VERSION);
    expect(loadLessonContent('does-not-exist-lesson')).toBeNull();
  });

  it('rejects path-traversal lesson ids', () => {
    expect(() => contentFilePath('../../etc/passwd')).toThrow(/unsafe/);
  });
});

describe('validateLessonContent', () => {
  const valid = () => ({
    schemaVersion: 1,
    lessonId: 'lesson-1',
    objective: 'Do the thing.',
    sections: [
      {
        id: 's1',
        type: 'theory',
        title: 'Intro',
        blocks: [{ type: 'paragraph', text: 'Hello.' }],
      },
    ],
  });

  it('accepts a minimal valid document', () => {
    expect(validateLessonContent(valid())).toEqual([]);
  });

  it('requires the current schema version', () => {
    const doc = valid();
    (doc as { schemaVersion: number }).schemaVersion = 99;
    expect(validateLessonContent(doc).join(' ')).toContain('schemaVersion');
  });

  it('requires an objective and non-empty sections', () => {
    const doc = valid() as Record<string, unknown>;
    delete doc.objective;
    doc.sections = [];
    const errors = validateLessonContent(doc);
    expect(errors.some((e) => e.startsWith('objective'))).toBe(true);
    expect(errors.some((e) => e.startsWith('sections'))).toBe(true);
  });

  it('rejects duplicate section ids and bad section types', () => {
    const doc = valid();
    doc.sections.push({ ...doc.sections[0] });
    doc.sections[1].type = 'nope' as never;
    const errors = validateLessonContent(doc);
    expect(errors.some((e) => e.includes('duplicate section id'))).toBe(true);
    expect(errors.some((e) => e.includes('type'))).toBe(true);
  });

  it('validates block shapes', () => {
    const doc = valid();
    doc.sections[0].blocks = [
      { type: 'paragraph' },
      { type: 'list', items: ['ok', ''] },
      { type: 'code', language: 'dart' },
      { type: 'callout', variant: 'nope', text: 'x' },
      { type: 'unknown' },
    ] as never;
    const errors = validateLessonContent(doc).join('\n');
    expect(errors).toContain('blocks[0].text');
    expect(errors).toContain('blocks[1].items');
    expect(errors).toContain('blocks[2].code');
    expect(errors).toContain('blocks[3].variant');
    expect(errors).toContain('blocks[4].type');
  });

  it('checks the expected lesson id', () => {
    const errors = validateLessonContent(valid(), 'other-id');
    expect(errors.some((e) => e.includes('must match'))).toBe(true);
  });
});
