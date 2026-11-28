#!/usr/bin/env node
// Cutscene voices: one MP3 per story beat, read straight from CutsceneData.gd
// (caption AND speaker) so the audio never drifts from the captions.
//
//   node scripts/tools/narration_tts.mjs --dry-run [--lang he] [--only intro] [--cast cast.json]
//   INWORLD_API_KEY=... node scripts/tools/narration_tts.mjs [--force] [--only intro] [--lang he|all] [--cast cast.json]
//
// Every beat is spoken by its speaker's voice (CAST below; NARRATOR for a beat
// without a speaker).
// Casts: --lang <code> loads scripts/tools/narration_cast/<code>.json when it exists
// (voices that natively speak that language; 28/11). A cast value is a voice id or
// a list [primary, alternate, ...]; alternates are used only by the retry below.
// A cast with "_skip": "reason" is not generated (the game plays English); --cast forces it.
// --cast file.json overrides any of them on top, e.g. {"VEX": "Brick", "NULL ARCHON": "Hades"}.
// --dry-run prints beat, speaker, voice and text and calls nothing (no key needed).
// --lang <code>: speak the translated caption from i18n/tr/<code>.json into
// assets/audio/narration/<code>/ (Lang.narration_path picks it up; a missing
// translation or file is skipped, the game then plays the English line). --lang all =
// every language that has a translation file.
// Translated lines are checked against the English file of the same beat (28/11):
// duration <= 1.6 x English and <= 10 s, not silent, no internal silence > 1.2 s,
// mean volume within 4 dB of English (after a gain match). A failing file is retried
// (lower temperature, slightly faster speaking rate, then the alternate voice), at most
// 4 attempts; a file that still fails is DELETED (with its .import) so the game falls
// back to the English voice for that beat. --no-check turns this off.
// --report file.json: write every attempt and measurement.
// --out-dir DIR: write translated lines to DIR/<lang>/ instead (compare before installing).
// --speaker KAI,ORBI: only beats of these speakers. --attempts N: max tries per file (1-4).
// Provider per cast entry: "Mia" = Inworld (INWORLD_API_KEY), "google:Leda" = Google Chirp3-HD (GOOGLE_TTS_SA).
// --only <text>: only beats whose image_file contains <text> (e.g. act5, intro_03).
// --force: overwrite files that exist (default: keep them).
// Output: assets/audio/narration/<image_file>.mp3 (Cutscene.gd plays the file
// that matches the beat's image_file; a missing file just means no voice).
// The key comes from the environment (INWORLD_API_KEY) only; it is never printed or written.
// Cost: 23 short lines, about $0.02 per full run on inworld-tts-1.5-max.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { execFileSync, spawnSync } from 'node:child_process';
import crypto from 'node:crypto';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const DATA = path.join(ROOT, 'scripts', 'CutsceneData.gd');
const OUT = path.join(ROOT, 'assets', 'audio', 'narration');
const CAST_DIR = path.join(ROOT, 'scripts', 'tools', 'narration_cast');
const args = process.argv.slice(2);
const opt = (n, d) => { const i = args.indexOf(n); return i >= 0 && i + 1 < args.length ? args[i + 1] : d; };
const ONLY = opt('--only', '');
const FORCE = args.includes('--force');
const DRY = args.includes('--dry-run');
const CHECK = !args.includes('--no-check');
const LANG = opt('--lang', '');
const CAST_FILE = opt('--cast', '');
const REPORT = opt('--report', '');
const SPEAKERS = opt('--speaker', '').split(',').map(x => x.trim().toUpperCase()).filter(Boolean);
const ATTEMPTS = Number(opt('--attempts', '4'));
const OUT_DIR = opt('--out-dir', ''); // translated lines go to <out-dir>/<lang>/ (trial runs)

// Acceptance limits for a translated line (vs the English file of the same beat).
const MAX_RATIO = 1.6, MAX_SECS = 10.0, MAX_GAP = 1.2, MAX_DB = 4.0, MAX_ATTEMPTS = Math.max(1, Math.min(4, ATTEMPTS));

// Voice per speaker (Inworld voice ids, English-native). NARRATOR = a beat with no speaker.
const BASE_CAST = {
  NARRATOR: 'Carter', KAI: 'Mia', ORBI: 'Pixie', PEPPER: 'Riley', VEX: 'Brick',
  ZIBBO: 'Hamish', SKYBREAKER: 'Russell', 'NULL ARCHON': 'Hades',
};
const asList = v => (Array.isArray(v) ? v : [v]).map(String);
function castFor(lang) {
  const cast = {}, source = {};
  let skip = '', gloc = GOOGLE_LOCALE[lang] || '';
  for (const [w, v] of Object.entries(BASE_CAST)) { cast[w] = asList(v); source[w] = 'default'; }
  const files = [];
  if (lang && fs.existsSync(path.join(CAST_DIR, `${lang}.json`))) files.push([path.join(CAST_DIR, `${lang}.json`), `cast ${lang}`]);
  if (CAST_FILE) files.push([path.resolve(CAST_FILE), '--cast']);
  for (const [f, tag] of files) {
    for (const [who, v] of Object.entries(JSON.parse(fs.readFileSync(f, 'utf8')))) {
      if (who === '_skip') { if (tag !== '--cast') skip = String(v); continue; }
      if (who === '_google_locale') { gloc = String(v); continue; }
      if (who.startsWith('_')) continue;
      cast[who.toUpperCase()] = asList(v); source[who.toUpperCase()] = tag;
    }
  }
  return { cast, source, skip, gloc };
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
console.log(`${beats.length} beats${DRY ? ', dry run (no API calls)' : ''}`);

// Google Cloud TTS (Chirp3-HD), used by cast entries "google:<Voice>" (28/11).
// Credentials: env GOOGLE_TTS_SA = path of a service account JSON (never printed or copied).
// Voice name = <locale>-Chirp3-HD-<Voice>; locale from GOOGLE_LOCALE or the cast's "_google_locale".
const GOOGLE_LOCALE = { ar: 'ar-XA', de: 'de-DE', es: 'es-US', fr: 'fr-FR', he: 'he-IL', hi: 'hi-IN', id: 'id-ID',
  it: 'it-IT', ja: 'ja-JP', ko: 'ko-KR', nl: 'nl-NL', pl: 'pl-PL', pt_BR: 'pt-BR', ru: 'ru-RU', th: 'th-TH',
  tr: 'tr-TR', vi: 'vi-VN', zh_CN: 'cmn-CN', zh_TW: 'cmn-CN' };
let googleToken = null, googleChars = 0;
async function googleAuth() {
  if (googleToken && googleToken.exp > Date.now() + 60000) return googleToken.value;
  const saPath = process.env.GOOGLE_TTS_SA;
  if (!saPath || !fs.existsSync(saPath)) throw new Error('GOOGLE_TTS_SA (service account JSON path) missing');
  const sa = JSON.parse(fs.readFileSync(saPath, 'utf8'));
  const now = Math.floor(Date.now() / 1000);
  const enc = o => Buffer.from(JSON.stringify(o)).toString('base64url');
  const head = `${enc({ alg: 'RS256', typ: 'JWT' })}.${enc({ iss: sa.client_email, scope: 'https://www.googleapis.com/auth/cloud-platform', aud: 'https://oauth2.googleapis.com/token', exp: now + 3600, iat: now })}`;
  const sign = crypto.createSign('RSA-SHA256'); sign.update(head);
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: `grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Ajwt-bearer&assertion=${head}.${sign.sign(sa.private_key, 'base64url')}`,
  });
  const j = await res.json();
  if (!j.access_token) throw new Error(`google token HTTP ${res.status}`);
  googleToken = { value: j.access_token, exp: Date.now() + 3300 * 1000 };
  return googleToken.value;
}
async function synthGoogle(text, voice, locale, rate = 1.0) {
  const body = { input: { text }, voice: { languageCode: locale, name: `${locale}-Chirp3-HD-${voice}` },
    audioConfig: { audioEncoding: 'MP3', sampleRateHertz: 22050, speakingRate: rate } };
  for (let attempt = 1; attempt <= 3; attempt++) {
    const res = await fetch('https://texttospeech.googleapis.com/v1/text:synthesize', {
      method: 'POST', headers: { Authorization: `Bearer ${await googleAuth()}`, 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    });
    if (res.ok) { googleChars += text.length; return Buffer.from((await res.json()).audioContent, 'base64'); }
    console.error(`  google try ${attempt}: HTTP ${res.status} ${(await res.text()).slice(0, 160)}`);
    await new Promise(r => setTimeout(r, 1000 * attempt));
  }
  throw new Error('google synthesis failed');
}

async function synth(text, voice, temperature = 0.7, rate = 1.0, locale = '') {
  if (voice.startsWith('google:')) {
    // "google:Zephyr@1.12" = that voice at a base speaking rate of 1.12.
    const [name, base] = voice.slice(7).split('@');
    return synthGoogle(text, name, locale, +(rate * Number(base || 1)).toFixed(2));
  }
  const audioConfig = { audioEncoding: 'MP3', sampleRateHertz: 22050 };
  if (rate !== 1.0) audioConfig.speakingRate = rate;
  const body = { text, voiceId: voice, modelId: 'inworld-tts-1.5-max', audioConfig, temperature, applyTextNormalization: 'ON' };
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
    console.error(`  http try ${attempt}: HTTP ${res.status} ${(await res.text()).slice(0, 120)}`);
    await new Promise(r => setTimeout(r, 1000 * attempt));
  }
  throw new Error('synthesis failed');
}

// Duration, mean volume, longest internal silence (-40 dB, 0.3 s), speech seconds.
function measure(file) {
  const dur = Number(execFileSync('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', file]).toString().trim()) || 0;
  const r = spawnSync('ffmpeg', ['-hide_banner', '-nostats', '-i', file, '-af', 'silencedetect=noise=-40dB:d=0.3,volumedetect', '-f', 'null', '-']);
  const e = r.stderr.toString();
  const mv = /mean_volume: (-?[\d.]+) dB/.exec(e);
  const starts = [...e.matchAll(/silence_start: (-?[\d.]+)/g)].map(x => Math.max(0, Number(x[1])));
  const ends = [...e.matchAll(/silence_end: ([\d.]+)/g)].map(x => Number(x[1]));
  let gap = 0, quiet = 0;
  starts.forEach((s, i) => {
    const en = i < ends.length ? ends[i] : dur;
    quiet += en - s;
    if (s > 0.05 && en < dur - 0.05) gap = Math.max(gap, en - s);
  });
  return { dur: +dur.toFixed(2), mean: mv ? Number(mv[1]) : -99, gap: +gap.toFixed(2), speech: +(dur - quiet).toFixed(2) };
}

// Translated lines: trim lead/tail silence, match the English mean volume (+-8 dB, limiter),
// 48 kbps mono (keeps 19 languages near 9 MB).
function finish(raw, out, gainDb) {
  const g = Math.max(-8, Math.min(8, gainDb || 0)).toFixed(1);
  const af = 'silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.08,areverse,' +
    'silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.25,areverse,' +
    `volume=${g}dB,alimiter=limit=0.95`;
  execFileSync('ffmpeg', ['-v', 'error', '-y', '-i', raw, '-af', af, '-ac', '1', '-b:a', '48k', out]);
}

function judge(mz, en) {
  const why = [];
  if (mz.speech < 0.3 || mz.mean < -50) why.push('silent');
  if (mz.dur > MAX_SECS) why.push(`>${MAX_SECS}s`);
  if (en && mz.dur > MAX_RATIO * en.dur) why.push(`>${MAX_RATIO}x en`);
  if (mz.gap > MAX_GAP) why.push(`gap ${mz.gap}s`);
  if (en && Math.abs(mz.mean - en.mean) > MAX_DB) why.push(`vol ${(mz.mean - en.mean).toFixed(1)}dB`);
  return why;
}

// Attempt plan: [voice index, temperature, speaking rate when the last try was too long].
const PLAN = [[0, 0.7, 1.0], [0, 0.5, 1.1], [1, 0.5, 1.1], [2, 0.5, 1.2]];
const report = [];

function removeFile(out) {
  for (const f of [out, out + '.import']) if (fs.existsSync(f)) fs.unlinkSync(f);
}

async function run(lang) {
  let tr = null, out_dir = OUT;
  const { cast, source, skip, gloc } = castFor(lang);
  if (skip && !CAST_FILE) { console.log(`skip ${lang}: ${skip}`); return; }
  const unknown = [...new Set(beats.map(b => b.speaker))].filter(s => !cast[s]);
  if (unknown.length) { console.error(`no voice for speaker(s): ${unknown.join(', ')} (add them to the cast)`); process.exit(3); }
  if (lang) {
    tr = JSON.parse(fs.readFileSync(path.join(ROOT, 'i18n', 'tr', `${lang}.json`), 'utf8'));
    out_dir = OUT_DIR ? path.join(path.resolve(OUT_DIR), lang) : path.join(OUT, lang);
    if (!DRY) fs.mkdirSync(out_dir, { recursive: true });
  } else if (!DRY) {
    fs.mkdirSync(OUT, { recursive: true });
  }
  let made = 0, listed = 0;
  const failed = [];
  for (const b of beats) {
    if (ONLY && !b.file.includes(ONLY)) continue;
    if (SPEAKERS.length && !SPEAKERS.includes(b.speaker)) continue;
    const voices = cast[b.speaker];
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
      const alt = voices.length > 1 ? ` (alt ${voices.slice(1).join(', ')})` : '';
      console.log(`beat ${b.file} | speaker ${b.speaker} | voice ${voices[0]} | ${state} | ${lang || 'en'} | ${text} | ${source[b.speaker]}${alt}`);
      continue;
    }
    if (fs.existsSync(out) && !FORCE) { console.log(`keep  ${lang || 'en'} ${b.file}`); continue; }
    if (!lang) {
      const buf = await synth(text, voices[0]);
      fs.writeFileSync(out, buf);
      made++;
      console.log(`wrote en ${b.file} (${b.speaker}, ${voices[0]}, ${buf.length} B): ${text}`);
      await new Promise(r => setTimeout(r, 300));
      continue;
    }
    const enFile = path.join(OUT, `${b.file}.mp3`);
    const en = fs.existsSync(enFile) ? measure(enFile) : null;
    const raw = out + '.raw.mp3';
    const tries = [];
    let ok = false, tooLong = false;
    for (let a = 0; a < (CHECK ? MAX_ATTEMPTS : 1); a++) {
      const [vi, temp, fastRate] = PLAN[a];
      const voice = voices[Math.min(vi, voices.length - 1)];
      const rate = tooLong ? fastRate : 1.0;
      try {
        fs.writeFileSync(raw, await synth(text, voice, temp, rate, gloc));
      } catch (e) { tries.push({ voice, temp, rate, error: e.message }); continue; }
      let mz = measure(raw);
      finish(raw, out, en ? en.mean - mz.mean : 0);
      mz = measure(out);
      const why = CHECK ? judge(mz, en) : [];
      tries.push({ voice, temp, rate, ...mz, why });
      console.log(`  ${lang} ${b.file} try ${a + 1}: ${voice} t${temp} r${rate} ${mz.dur}s (en ${en ? en.dur : '?'}s) vol ${mz.mean} gap ${mz.gap} ${why.length ? 'FAIL ' + why.join(', ') : 'ok'}`);
      tooLong = why.some(w => w.startsWith('>'));
      await new Promise(r => setTimeout(r, 300));
      if (!why.length) { ok = true; break; }
    }
    if (fs.existsSync(raw)) fs.unlinkSync(raw);
    if (ok) {
      made++;
      const last = tries[tries.length - 1];
      console.log(`wrote ${lang} ${b.file} (${b.speaker}, ${last.voice}, ${last.dur}s): ${text}`);
    } else {
      removeFile(out);
      failed.push(b.file);
      console.log(`FELL BACK ${lang} ${b.file}: deleted, the game plays the English voice`);
    }
    report.push({ lang, beat: b.file, speaker: b.speaker, text, en: en && en.dur, en_mean: en && en.mean, ok, tries });
  }
  if (DRY) console.log(`dry run ${lang || 'en'}: ${listed} beats listed, nothing written`);
  else console.log(`done ${lang || 'en'}, ${made} new files in ${path.relative(ROOT, out_dir)}${failed.length ? `, fell back: ${failed.join(' ')}` : ''}`);
}

if (LANG === 'all') {
  const dir = path.join(ROOT, 'i18n', 'tr');
  for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.json')).sort()) await run(f.replace('.json', ''));
} else {
  await run(LANG);
}
if (googleChars) console.log(`google characters this run: ${googleChars}`);
if (REPORT && !DRY) fs.writeFileSync(path.resolve(REPORT), JSON.stringify(report, null, 1));
