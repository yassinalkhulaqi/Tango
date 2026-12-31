/* eslint-disable no-console */
/**
 * CI content gate: validates every versioned lesson content file under
 * `content/lessons/`. Exits non-zero on the first invalid file.
 *
 * Run: npm run content:validate
 */
import * as fs from 'node:fs';
import * as path from 'node:path';
import { validateLessonContent } from '../src/content/content-schema';

const dir = path.join(process.cwd(), 'content', 'lessons');

function main(): void {
  if (!fs.existsSync(dir)) {
    console.log('No content/lessons directory; nothing to validate.');
    return;
  }
  const files = fs
    .readdirSync(dir)
    .filter((file) => file.endsWith('.json'))
    .sort();

  let failed = 0;
  for (const file of files) {
    const lessonId = file.slice(0, -'.json'.length);
    const full = path.join(dir, file);
    let raw: unknown;
    try {
      raw = JSON.parse(fs.readFileSync(full, 'utf8'));
    } catch (error) {
      failed += 1;
      console.error(`✗ ${file}: invalid JSON — ${(error as Error).message}`);
      continue;
    }
    const errors = validateLessonContent(raw, lessonId);
    if (errors.length > 0) {
      failed += 1;
      console.error(`✗ ${file}:`);
      for (const error of errors) console.error(`    - ${error}`);
    } else {
      console.log(`✓ ${file}`);
    }
  }

  if (failed > 0) {
    console.error(`\n${failed} content file(s) failed validation.`);
    process.exit(1);
  }
  console.log(`\nAll ${files.length} lesson content file(s) valid.`);
}

main();
