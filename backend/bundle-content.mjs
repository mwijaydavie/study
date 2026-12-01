import { copyFile, mkdir } from 'node:fs/promises';

const content = new URL('./content/', import.meta.url);
await mkdir(content, { recursive: true });
// Only the curated, already bundled practice data, never original handouts.
await copyFile(new URL('../src/data/worked-practice.json', import.meta.url), new URL('worked-practice.json', content));
