import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');
const timingsPath = path.join(rootDir, 'src', 'generated', 'timings.json');
const outDir = path.join(rootDir, 'out', 'stills');
const remotionCli = path.join(
  rootDir,
  'node_modules',
  '@remotion',
  'cli',
  'remotion-cli.js',
);

fs.mkdirSync(outDir, { recursive: true });

const timings = JSON.parse(fs.readFileSync(timingsPath, 'utf-8'));
const byId = Object.fromEntries(timings.scenes.map((s) => [s.id, s]));

const atRatio = (scene, ratio) =>
  scene.startFrame +
  Math.min(scene.durationInFrames - 2, Math.max(0, Math.round(scene.durationInFrames * ratio)));

const targets = [
  { name: '01_hook.png', frame: atRatio(byId['01_hook'], 0.65) },
  { name: '02_class_roster.png', frame: atRatio(byId['02_class_roster'], 0.85) },
  { name: '02b_transition.png', frame: byId['02_class_roster'].startFrame + 10 },
  { name: '03_create_exam.png', frame: atRatio(byId['03_create_exam'], 0.82) },
  { name: '04_answer_key.png', frame: atRatio(byId['04_answer_key'], 0.62) },
  { name: '05a_scan_locked.png', frame: atRatio(byId['05_scan_review'], 0.34) },
  { name: '05b_review_paper.png', frame: atRatio(byId['05_scan_review'], 0.88) },
  { name: '06_dashboard_export.png', frame: atRatio(byId['06_dashboard_export'], 0.86) },
  { name: '07_outro.png', frame: atRatio(byId['07_outro'], 0.72) },
];

const extraArgs = process.argv.slice(2);

for (const target of targets) {
  const outPath = path.join(outDir, target.name);
  console.log(`Rendering still ${target.name} at frame ${target.frame}...`);
  execFileSync(
    process.execPath,
    [
      remotionCli,
      'still',
      'src/index.ts',
      'PhotoGradeQuickStart',
      outPath,
      `--frame=${target.frame}`,
      ...extraArgs,
    ],
    { cwd: rootDir, stdio: 'inherit' },
  );
}

console.log(`Rendered ${targets.length} stills to ${outDir}`);
