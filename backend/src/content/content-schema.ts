/**
 * Versioned lesson-content schema (CodeBro / Tango).
 *
 * Lesson teaching content lives in JSON files under `content/lessons/` and is
 * loaded by the seed into `Lesson.content`. Keeping the schema explicit and
 * validated means a typo in a lesson cannot silently ship an empty/broken
 * lesson, and the Flutter client has a stable block contract to render.
 *
 * The schema is intentionally JSON-friendly (no functions, no Markdown
 * dialect) so the same files can later be edited by a CMS or translated.
 */

export const CONTENT_SCHEMA_VERSION = 1 as const;

export type ContentBlockType =
  | 'heading'
  | 'paragraph'
  | 'list'
  | 'code'
  | 'callout'
  | 'divider';

export type CalloutVariant = 'tip' | 'note' | 'warning' | 'mistake';

export interface HeadingBlock {
  type: 'heading';
  text: string;
  level?: 2 | 3;
}

export interface ParagraphBlock {
  type: 'paragraph';
  text: string;
}

export interface ListBlock {
  type: 'list';
  ordered?: boolean;
  items: string[];
}

export interface CodeBlock {
  type: 'code';
  language: string;
  code: string;
  caption?: string;
  /** True when the snippet is self-contained and safe to run in a sandbox. */
  runnable?: boolean;
}

export interface CalloutBlock {
  type: 'callout';
  variant: CalloutVariant;
  title?: string;
  text: string;
}

export interface DividerBlock {
  type: 'divider';
}

export type ContentBlock =
  | HeadingBlock
  | ParagraphBlock
  | ListBlock
  | CodeBlock
  | CalloutBlock
  | DividerBlock;

export type LessonSectionType = 'theory' | 'code' | 'exercise' | 'summary';

export interface LessonSectionContent {
  id: string;
  type: LessonSectionType;
  title: string;
  blocks: ContentBlock[];
}

export interface LessonContentFile {
  schemaVersion: typeof CONTENT_SCHEMA_VERSION;
  /** Must match the lesson's stable id (and the file name). */
  lessonId: string;
  /** One-sentence learning objective shown at the top of the lesson. */
  objective: string;
  /** Estimated minutes; optional, falls back to the seeded value. */
  estimatedMinutes?: number;
  sections: LessonSectionContent[];
  /** Bullet summary shown on the completion screen. */
  summary?: string[];
}

const BLOCK_TYPES: readonly ContentBlockType[] = [
  'heading',
  'paragraph',
  'list',
  'code',
  'callout',
  'divider',
];

const SECTION_TYPES: readonly LessonSectionType[] = [
  'theory',
  'code',
  'exercise',
  'summary',
];

const CALLOUT_VARIANTS: readonly CalloutVariant[] = [
  'tip',
  'note',
  'warning',
  'mistake',
];

const isRecord = (value: unknown): value is Record<string, unknown> =>
  typeof value === 'object' && value !== null && !Array.isArray(value);

const nonEmptyString = (value: unknown): value is string =>
  typeof value === 'string' && value.trim().length > 0;

/**
 * Validates one parsed content file. Returns a list of human-readable errors;
 * an empty array means the content is valid. `expectedLessonId` checks that
 * the file's lessonId matches its file name / seed id.
 */
export function validateLessonContent(
  raw: unknown,
  expectedLessonId?: string,
): string[] {
  const errors: string[] = [];
  const at = (path: string, message: string) =>
    errors.push(`${path}: ${message}`);

  if (!isRecord(raw)) {
    return ['content must be a JSON object'];
  }

  if (raw.schemaVersion !== CONTENT_SCHEMA_VERSION) {
    at(
      'schemaVersion',
      `must be ${CONTENT_SCHEMA_VERSION} (got ${JSON.stringify(raw.schemaVersion)})`,
    );
  }

  if (!nonEmptyString(raw.lessonId)) {
    at('lessonId', 'must be a non-empty string');
  } else if (expectedLessonId && raw.lessonId !== expectedLessonId) {
    at(
      'lessonId',
      `must match the file/lesson id "${expectedLessonId}" (got "${raw.lessonId}")`,
    );
  }

  if (!nonEmptyString(raw.objective)) {
    at('objective', 'must be a non-empty string');
  }

  if (
    raw.estimatedMinutes !== undefined &&
    (typeof raw.estimatedMinutes !== 'number' ||
      raw.estimatedMinutes <= 0 ||
      raw.estimatedMinutes > 240)
  ) {
    at('estimatedMinutes', 'must be a number between 1 and 240 when present');
  }

  if (!Array.isArray(raw.sections) || raw.sections.length === 0) {
    at('sections', 'must be a non-empty array');
    return errors;
  }

  const sectionIds = new Set<string>();
  raw.sections.forEach((sectionRaw, sIndex) => {
    const path = `sections[${sIndex}]`;
    if (!isRecord(sectionRaw)) {
      at(path, 'must be an object');
      return;
    }
    if (!nonEmptyString(sectionRaw.id)) {
      at(`${path}.id`, 'must be a non-empty string');
    } else if (sectionIds.has(sectionRaw.id)) {
      at(`${path}.id`, `duplicate section id "${sectionRaw.id}"`);
    } else {
      sectionIds.add(sectionRaw.id);
    }
    if (
      !nonEmptyString(sectionRaw.type) ||
      !SECTION_TYPES.includes(sectionRaw.type as LessonSectionType)
    ) {
      at(`${path}.type`, `must be one of ${SECTION_TYPES.join(', ')}`);
    }
    if (!nonEmptyString(sectionRaw.title)) {
      at(`${path}.title`, 'must be a non-empty string');
    }
    if (!Array.isArray(sectionRaw.blocks) || sectionRaw.blocks.length === 0) {
      at(`${path}.blocks`, 'must be a non-empty array');
      return;
    }

    sectionRaw.blocks.forEach((blockRaw, bIndex) => {
      const bPath = `${path}.blocks[${bIndex}]`;
      if (!isRecord(blockRaw)) {
        at(bPath, 'must be an object');
        return;
      }
      const type = blockRaw.type;
      if (!nonEmptyString(type) || !BLOCK_TYPES.includes(type as ContentBlockType)) {
        at(
          `${bPath}.type`,
          `must be one of ${BLOCK_TYPES.join(', ')} (got ${JSON.stringify(type)})`,
        );
        return;
      }
      switch (type) {
        case 'heading':
          if (!nonEmptyString(blockRaw.text)) at(`${bPath}.text`, 'required');
          if (
            blockRaw.level !== undefined &&
            blockRaw.level !== 2 &&
            blockRaw.level !== 3
          ) {
            at(`${bPath}.level`, 'must be 2 or 3 when present');
          }
          break;
        case 'paragraph':
          if (!nonEmptyString(blockRaw.text)) at(`${bPath}.text`, 'required');
          break;
        case 'list':
          if (
            !Array.isArray(blockRaw.items) ||
            blockRaw.items.length === 0 ||
            !blockRaw.items.every(nonEmptyString)
          ) {
            at(`${bPath}.items`, 'must be a non-empty array of strings');
          }
          if (
            blockRaw.ordered !== undefined &&
            typeof blockRaw.ordered !== 'boolean'
          ) {
            at(`${bPath}.ordered`, 'must be a boolean when present');
          }
          break;
        case 'code':
          if (!nonEmptyString(blockRaw.language)) {
            at(`${bPath}.language`, 'required (e.g. "dart", "bash", "yaml")');
          }
          if (!nonEmptyString(blockRaw.code)) {
            at(`${bPath}.code`, 'must be a non-empty string');
          }
          if (
            blockRaw.runnable !== undefined &&
            typeof blockRaw.runnable !== 'boolean'
          ) {
            at(`${bPath}.runnable`, 'must be a boolean when present');
          }
          break;
        case 'callout':
          if (
            !nonEmptyString(blockRaw.variant) ||
            !CALLOUT_VARIANTS.includes(blockRaw.variant as CalloutVariant)
          ) {
            at(
              `${bPath}.variant`,
              `must be one of ${CALLOUT_VARIANTS.join(', ')}`,
            );
          }
          if (!nonEmptyString(blockRaw.text)) {
            at(`${bPath}.text`, 'required');
          }
          break;
        case 'divider':
          break;
      }
    });
  });

  if (raw.summary !== undefined) {
    if (
      !Array.isArray(raw.summary) ||
      !raw.summary.every(nonEmptyString)
    ) {
      at('summary', 'must be an array of non-empty strings when present');
    }
  }

  return errors;
}

/** Type guard after validation. */
export function isLessonContentFile(value: unknown): value is LessonContentFile {
  return validateLessonContent(value).length === 0;
}
