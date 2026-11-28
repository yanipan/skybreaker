#!/usr/bin/env node
// Boss dialogue, using the Google Chirp3-HD path from narration_tts.mjs.
// GOOGLE_TTS_SA is the path to a service-account JSON; it is never printed.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';
import crypto from 'node:crypto';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const DRIVERS = ['ZUZU', 'BOLO', 'MIMI', 'LUMI', 'DUSTY', 'ARCHON', 'TUBA', 'SKYBREAKER'];
const args = process.argv.slice(2);
const options = { lang: 'en', only: '', cast: path.join(ROOT, 'scripts/tools/boss_lines_cast.json'), force: false, dry: false, list: false };
try {
  for (let i = 0; i < args.length; i++) {
    const flag = args[i];
    if (flag === '--list-voices') options.list = true;
    else if (flag === '--force') options.force = true;
    else if (flag === '--dry-run') options.dry = true;
    else if (['--lang', '--only', '--cast'].includes(flag) && args[i + 1] && !args[i + 1].startsWith('--')) options[flag.slice(2)] = args[++i];
    else throw new Error(`Invalid or incomplete argument: ${flag}`);
  }
  if (!/^[a-z]{2}(?:_[A-Z]{2})?$/.test(options.lang)) throw new Error('Invalid language code');
  if (options.only && !/^(ZUZU|BOLO|MIMI|LUMI|DUSTY|ARCHON|TUBA|SKYBREAKER)(?::[1-8])?$/.test(options.only)) throw new Error('Invalid --only; use DRIVER or DRIVER:1..8');
} catch (e) { console.error(e.message); process.exit(1); }

let cast, lines, locale;
try {
  cast = JSON.parse(fs.readFileSync(path.resolve(options.cast), 'utf8'));
  lines = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs/art/bosses/lines', `${options.lang}.json`), 'utf8'));
  locale = cast._google_locale?.[options.lang];
  if (typeof locale !== 'string' || !locale) throw new Error(`No Google locale for ${options.lang}`);
  for (const driver of DRIVERS) {
    if (!Array.isArray(lines[driver]) || lines[driver].length !== 8 || lines[driver].some(x => typeof x !== 'string' || !x.trim())) throw new Error(`${driver} must have exactly eight nonempty strings`);
    const c = { ...cast[driver], ...cast._overrides?.[options.lang]?.[driver] };
    if (!c || typeof c.voice !== 'string' || !/^[A-Za-z]+$/.test(c.voice) || (c.speakingRate !== undefined && (typeof c.speakingRate !== 'number' || !Number.isFinite(c.speakingRate) || c.speakingRate <= 0))) throw new Error(`Invalid cast for ${driver}`);
  }
} catch (e) { console.error(`Input error: ${e.message}`); process.exit(1); }

// Copied from narration_tts.mjs: service-account JWT and Google synthesis request.
let googleToken = null;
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
async function synthGoogle(text, voice, rate) {
  const body = { input: { text }, voice: { languageCode: locale, name: `${locale}-Chirp3-HD-${voice}` },
    audioConfig: { audioEncoding: 'MP3', sampleRateHertz: 22050, speakingRate: rate } };
  const res = await fetch('https://texttospeech.googleapis.com/v1/text:synthesize', {
    method: 'POST', headers: { Authorization: `Bearer ${await googleAuth()}`, 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });
  if (!res.ok) {
    let status; try { status = (await res.json()).error?.status; } catch {}
    if (status === 'RESOURCE_EXHAUSTED') throw new Error('Google quota exhausted');
    throw new Error(`Google synthesis HTTP ${res.status}`);
  }
  const data = await res.json();
  if (!data.audioContent) throw new Error('Google synthesis returned no audio');
  return Buffer.from(data.audioContent, 'base64');
}

if (options.list) {
  try {
    const res = await fetch(`https://texttospeech.googleapis.com/v1/voices?languageCode=${encodeURIComponent(locale)}`, { headers: { Authorization: `Bearer ${await googleAuth()}` } });
    if (!res.ok) throw new Error(`Google voices HTTP ${res.status}`);
    const data = await res.json();
    for (const v of data.voices.filter(v => v.name.startsWith(`${locale}-Chirp3-HD-`))) console.log(`${v.name.split('-').at(-1)} ${v.ssmlGender}`);
    process.exit(0);
  } catch (e) { console.error(/^Google voices HTTP \d+$|^google token HTTP \d+$/.test(e.message) ? e.message : 'Voice list failed'); process.exit(1); }
}

const has = cmd => spawnSync(cmd, ['-version'], { stdio: 'ignore' }).status === 0;
const ffprobe = has('ffprobe'), ffmpeg = has('ffmpeg');
function measure(input) {
  let dur = null, mean = null, gap = 0, speech = null;
  if (ffprobe) {
    const p = spawnSync('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', input], { encoding: 'utf8' });
    const n = Number(p.stdout?.trim());
    if (p.status === 0 && Number.isFinite(n) && n > 0) dur = n;
  }
  if (ffmpeg) {
    const p = spawnSync('ffmpeg', ['-hide_banner', '-nostats', '-i', input, '-af', 'silencedetect=noise=-40dB:d=0.3,volumedetect', '-f', 'null', '-'], { encoding: 'utf8' });
    if (p.status !== 0) throw new Error('ffmpeg could not measure audio');
    const e = p.stderr, m = /mean_volume: (-?[\d.]+) dB/.exec(e);
    mean = m ? Number(m[1]) : -99;
    if (dur !== null) {
      const starts = [...e.matchAll(/silence_start: (-?[\d.]+)/g)].map(x => Math.max(0, Number(x[1])));
      const ends = [...e.matchAll(/silence_end: ([\d.]+)/g)].map(x => Number(x[1]));
      let quiet = 0;
      starts.forEach((s, i) => { const end = i < ends.length ? ends[i] : dur; quiet += end - s; if (s > 0.05 && end < dur - 0.05) gap = Math.max(gap, end - s); });
      speech = dur - quiet;
    }
  }
  return { dur, mean, gap, speech };
}
// The narration finish filter trims silence, limits peaks and matches English loudness.
function finish(buf, gain) {
  const g = Math.max(-8, Math.min(8, gain || 0)).toFixed(1);
  const af = 'silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.08,areverse,' +
    'silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.25,areverse,' + `volume=${g}dB,alimiter=limit=0.95`;
  const p = spawnSync('ffmpeg', ['-v', 'error', '-i', 'pipe:0', '-af', af, '-ac', '1', '-b:a', '48k', '-f', 'mp3', 'pipe:1'], { input: buf, maxBuffer: 16 * 1024 * 1024 });
  if (p.status !== 0 || !p.stdout?.length) throw new Error('ffmpeg could not finish audio');
  return p.stdout;
}

const outDir = path.join(ROOT, 'assets/audio/boss_lines', options.lang);
if (!options.dry && (!ffmpeg || !ffprobe)) { console.error('ffmpeg and ffprobe are required'); process.exit(1); }
const [onlyDriver, onlyNumber] = options.only.split(':');
let count = 0, chars = 0, failed = 0;
for (const driver of DRIVERS) {
  if (onlyDriver && onlyDriver !== driver) continue;
  const character = { ...cast[driver], ...cast._overrides?.[options.lang]?.[driver] };
  for (let i = 0; i < 8; i++) {
    if (onlyNumber && Number(onlyNumber) !== i + 1) continue;
    const text = lines[driver][i].replace(/\s+/g, ' ').trim();
    const out = path.join(outDir, `${driver.toLowerCase()}_${i + 1}.mp3`);
    const relative = path.relative(ROOT, out);
    count++; chars += text.length;
    if (options.dry) { console.log(`${relative} | ${text.length} chars | ${locale}-Chirp3-HD-${character.voice} | ${fs.existsSync(out) && !options.force ? 'keep' : 'generate'}`); continue; }
    if (fs.existsSync(out) && !options.force) { console.log(`keep ${relative}`); continue; }
    const enFile = path.join(ROOT, 'assets/audio/boss_lines/en', `${driver.toLowerCase()}_${i + 1}.mp3`);
    const en = options.lang !== 'en' && fs.existsSync(enFile) ? measure(enFile) : null;
    let ok = false, eligibleForFast = false;
    for (let attempt = 1; attempt <= 8; attempt++) {
      if (attempt === 5 && !eligibleForFast) break;
      try {
        const fast = attempt > 4;
        const rate = fast ? 1.25 : (character.speakingRate || 1);
        let buf = await synthGoogle(text, character.voice, rate);
        const raw = measureBuffer(buf);
        buf = finish(buf, en && raw.mean !== null ? en.mean - raw.mean : 0);
        const m = measureBuffer(buf);
        const why = [];
        if (m.dur === null || m.dur < 0.5) why.push('under 0.5s or unmeasurable');
        if (m.speech !== null && m.speech < 0.3 || m.mean !== null && m.mean < -50) why.push('silent');
        if (m.dur !== null && m.dur > 10) why.push('over 10s');
        const long = en?.dur && m.dur !== null && m.dur > 1.6 * en.dur;
        if (long && (!fast || attempt < 8 || m.dur > 2 * en.dur)) why.push('over 1.6x English');
        if (m.gap > (fast && attempt === 8 ? 1.5 : 1.2)) why.push('internal silence over limit');
        if (en?.mean !== null && en?.mean !== undefined && m.mean !== null && Math.abs(m.mean - en.mean) > 4) why.push('volume differs from English by over 4dB');
        if (!fast && why.some(x => x === 'over 1.6x English' || x === 'internal silence over limit')) eligibleForFast = true;
        if (why.length) throw new Error(why.join(', '));
        fs.mkdirSync(outDir, { recursive: true });
        fs.writeFileSync(out, buf);
        console.log(`${relative} | ${buf.length} bytes | ${m.dur.toFixed(2)}s${long ? ' | accepted over 1.6x' : ''}`);
        ok = true; break;
      } catch (e) {
        const message = /^(Google synthesis HTTP \d+|google token HTTP \d+|GOOGLE_TTS_SA \(service account JSON path\) missing|Google synthesis returned no audio|Google quota exhausted|ffmpeg could not (?:finish|measure) audio|under 0\.5s or unmeasurable|silent|over 10s|over 1\.6x English|internal silence over limit|volume differs from English by over 4dB)(, .*)?$/.test(e.message) ? e.message : 'authentication, network, or file operation failed';
        console.error(`${relative} attempt ${attempt}/8 failed: ${message}`);
        if (message === 'Google quota exhausted' || /^(?:Google synthesis|google token) HTTP (?:401|403|429)$/.test(message)) process.exit(2);
        if (/^(?:Google synthesis|google token) HTTP 400$/.test(message)) break;
        if (attempt < 8) await new Promise(r => setTimeout(r, 1000));
      }
    }
    if (!ok) failed++;
  }
}
if (options.dry) console.log(`dry run: ${count} files, ${chars} total characters; no API calls`);
else if (failed) console.error(`${failed} file(s) failed after up to 4 attempts`);
if (failed) process.exitCode = 1;

// ffprobe and ffmpeg accept stdin; avoids temporary files and preserves forced outputs on failure.
function measureBuffer(buf) {
  let dur = null, mean = null, gap = 0, speech = null;
  if (ffprobe) {
    const p = spawnSync('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', 'pipe:0'], { input: buf, encoding: 'utf8' });
    const n = Number(p.stdout?.trim());
    if (p.status === 0 && Number.isFinite(n) && n > 0) dur = n;
  }
  if (ffmpeg) {
    const p = spawnSync('ffmpeg', ['-hide_banner', '-nostats', '-i', 'pipe:0', '-af', 'silencedetect=noise=-40dB:d=0.3,volumedetect', '-f', 'null', '-'], { input: buf, encoding: 'utf8' });
    if (p.status !== 0) throw new Error('ffmpeg could not measure audio');
    const e = p.stderr, m = /mean_volume: (-?[\d.]+) dB/.exec(e);
    mean = m ? Number(m[1]) : -99;
    const time = [...e.matchAll(/time=(\d+):(\d+):([\d.]+)/g)].at(-1);
    if (dur === null && time) dur = Number(time[1]) * 3600 + Number(time[2]) * 60 + Number(time[3]);
    if (dur !== null) {
      const starts = [...e.matchAll(/silence_start: (-?[\d.]+)/g)].map(x => Math.max(0, Number(x[1])));
      const ends = [...e.matchAll(/silence_end: ([\d.]+)/g)].map(x => Number(x[1]));
      let quiet = 0;
      starts.forEach((s, i) => { const end = i < ends.length ? ends[i] : dur; quiet += end - s; if (s > 0.05 && end < dur - 0.05) gap = Math.max(gap, end - s); });
      speech = dur - quiet;
    }
  }
  return { dur, mean, gap, speech };
}
