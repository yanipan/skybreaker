#!/usr/bin/env node
// Cutscene voices: one MP3 per story beat, read straight from CutsceneData.gd
// (caption AND speaker) so the audio never drifts from the captions.
//
//   node scripts/tools/narration_tts.mjs --dry-run [--lang he] [--only intro] [--cast cast.json]
//   INWORLD_API_KEY=... node scripts/tools/narration_tts.mjs [--force] [--only intro] [--lang he|all] [--cast cast.json]
//
// Every beat is spoken by its speaker's voice (CAST below; NARRATOR for a beat
// without a speaker). --cast file.json overrides any of them, e.g.
// {"VEX": "Brick", "NULL ARCHON": "Hades"}.
// --dry-run prints beat, speaker, voice and text and calls nothing (no key needed).
// --lang <code>: speak the translated caption from i18n/tr/<code>.json into
// assets/audio/narration/<code>/ (Lang.narration_path picks it up; a missing
// translation is skipped, the game then plays the English line). --lang all = every
// language that has a translation file.
// --only <text>: only beats whose image_file contains <text> (e.g. act5, intro_03).
// --force: overwrite files that exist (default: keep them).
// Output: assets/audio/narration/<image_file>.mp3 (Cutscene.gd plays the file
// that matches the beat's image_file; a missing file just means no voice).
// The key comes from the environment (INWORLD_API_KEY) only; it is never printed or written.
// Cost: 23 short lines, about $0.02 per full run on inworld-tts-1.5-max.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { execFileSync } from 'node:child_process';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const DATA = path.join(ROOT, 'scripts', 'CutsceneData.gd');
const OUT = path.join(ROOT, 'assets', 'audio', 'narration');
const args = process.argv.slice(2);
const opt = (n, d) => { const i = args.indexOf(n); return i >= 0 && i + 1 < args.length ? args[i + 1] : d; };
const ONLY = opt('--only', '');
const FORCE = args.includes('--force');
const DRY = args.includes('--dry-run');
const LANG = opt('--lang', '');
const CAST_FILE = opt('--cast', '');

// Voice per speaker (Inworld voice ids). NARRATOR = a beat with no speaker.
const CAST = {
  NARRATOR: 'Carter', KAI: 'Mia', ORBI: 'Pixie', PEPPER: 'Riley', VEX: 'Brick',
  ZIBBO: 'Hamish', SKYBREAKER: 'Russell', 'NULL ARCHON': 'Hades',
};
if (CAST_FILE) {
  const extra = JSON.parse(fs.readFileSync(path.resolve(CAST_FILE), 'utf8'));
  for (const [who, voice] of Object.entries(extra)) CAST[who.toUpperCase()] = String(voice);
}

const KEY = process.env.INWORLD_API_KEY;
if (!DRY && !KEY) { console.error('INWORLD_API_KEY missing (or use --dry-run)'); process.exit(2); }

// _beat("file", "caption", seconds, "SPEAKER"): captions may hold \n and escaped quotes.
const src = fs.readFileSync(DATA, 'utf8');
const beats = [];
const re = /_beat\("([^"]+)",\s*"((?:[^"\\]|\\.)*)"(?:,\s*([0-9.]+))?(?:,\s*"([^"]*)")?\)/g;
let m;
while ((m = re.exec(src)) !== null) {
  const key = m[2].replace(/\\n/g, '\n').replace(/\\"/g, '"');
  const text = key.replace(/\s+/g, ' ').trim();
  const speaker = (m[4] || '').trim() || 'NARRATOR';
  beats.push({ file: m[1], text, key, speaker, seconds: m[3] ? Number(m[3]) : 5.0 });
}
const unknown = [...new Set(beats.map(b => b.speaker))].filter(s => !CAST[s]);
if (unknown.length) { console.error(`no voice for speaker(s): ${unknown.join(', ')} (add them to CAST or --cast)`); process.exit(3); }
console.log(`${beats.length} beats${DRY ? ', dry run (no API calls)' : ''}`);

async function synth(text, voice) {
  const body = {
    text, voiceId: voice, modelId: 'inworld-tts-1.5-max',
    audioConfig: { audioEncoding: 'MP3', sampleRateHertz: 22050 },
    temperature: 0.7, applyTextNormalization: 'ON',
  };
  for (let attempt = 1; attempt <= 3; attempt++) {
    const res = await fetch('https://api.inworld.ai/tts/v1/voice', {
      method: 'POST',
      headers: { Authorization: `Basic ${KEY}`, 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    });
    if (res.ok) {
      const data = await res.json();
      if (data.audioContent) return Buffer.from(data.audioContent, 'base64');
    }
    console.error(`  attempt ${attempt}: HTTP ${res.status} ${(await res.text()).slice(0, 120)}`);
    await new Promise(r => setTimeout(r, 1000 * attempt));
  }
  throw new Error('synthesis failed');
}

async function run(lang) {
  let tr = null, out_dir = OUT;
  if (lang) {
    tr = JSON.parse(fs.readFileSync(path.join(ROOT, 'i18n', 'tr', `${lang}.json`), 'utf8'));
    out_dir = path.join(OUT, lang);
    if (!DRY) fs.mkdirSync(out_dir, { recursive: true });
  } else if (!DRY) {
    fs.mkdirSync(OUT, { recursive: true });
  }
  let made = 0, listed = 0;
  for (const b of beats) {
    if (ONLY && !b.file.includes(ONLY)) continue;
    const voice = CAST[b.speaker];
    let text = b.text;
    if (tr) {
      const t = tr[b.key];
      if (!t) { console.log(`skip  ${lang} ${b.file} (no translation)`); continue; }
      text = t.replace(/\s+/g, ' ').trim();
    }
    const out = path.join(out_dir, `${b.file}.mp3`);
    if (DRY) {
      listed++;
      const state = fs.existsSync(out) ? (FORCE ? 'redo' : 'keep') : 'new ';
      console.log(`beat ${b.file} | speaker ${b.speaker} | voice ${voice} | ${state} | ${lang || 'en'} | ${text}`);
      continue;
    }
    if (fs.existsSync(out) && !FORCE) { console.log(`keep  ${lang || 'en'} ${b.file}`); continue; }
    const buf = await synth(text, voice);
    fs.writeFileSync(out, buf);
    if (lang) {
      // Translated lines: 48 kbps mono keeps 19 languages near 9 MB (speech only).
      try {
        execFileSync('ffmpeg', ['-v', 'error', '-y', '-i', out, '-ac', '1', '-b:a', '48k', out + '.tmp.mp3']);
        fs.renameSync(out + '.tmp.mp3', out);
      } catch (e) { console.error(`  ffmpeg squeeze skipped: ${e.message.slice(0, 80)}`); }
    }
    made++;
    console.log(`wrote ${lang || 'en'} ${b.file} (${b.speaker}, ${voice}, ${buf.length} B): ${text}`);
    await new Promise(r => setTimeout(r, 300));
  }
  if (DRY) console.log(`dry run ${lang || 'en'}: ${listed} beats listed, nothing written`);
  else console.log(`done ${lang || 'en'}, ${made} new files in ${path.relative(ROOT, out_dir)}`);
}

if (LANG === 'all') {
  const dir = path.join(ROOT, 'i18n', 'tr');
  for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.json')).sort()) await run(f.replace('.json', ''));
} else {
  await run(LANG);
}
