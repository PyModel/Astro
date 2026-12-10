import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const CLI = path.join(ROOT, 'bin', 'astro-agent-skills.mjs');

function runCli(args, env = {}, cwd = ROOT) {
  try {
    const stdout = execFileSync(process.execPath, [CLI, ...args], {
      cwd,
      env: { ...process.env, ...env },
      encoding: 'utf8',
    });
    return { status: 0, stdout, stderr: '' };
  } catch (err) {
    return {
      status: err.status ?? 1,
      stdout: err.stdout?.toString() ?? '',
      stderr: err.stderr?.toString() ?? '',
    };
  }
}

test('list and --help report bundled skills', () => {
  const listRes = runCli(['list']);
  assert.equal(listRes.status, 0);
  assert.match(listRes.stdout, /astro-framework \(v4\.0\.0\)/);
  assert.match(listRes.stdout, /learning-astro/);

  const helpRes = runCli(['--help']);
  assert.equal(helpRes.status, 0);
  assert.match(helpRes.stdout, /npx skills add PyModel\/Astro/);
});

test('install --global runs twice idempotently with relative symlinks in throwaway HOME', () => {
  const tmpHome = fs.mkdtempSync(path.join(os.tmpdir(), 'astro-skills-home-'));
  try {
    const agentSubdirs = [
      '.claude/skills',
      '.gemini/antigravity/skills',
      '.gemini/antigravity-cli/skills',
      '.cursor/skills',
    ];
    for (const rel of agentSubdirs) {
      fs.mkdirSync(path.join(tmpHome, rel), { recursive: true });
    }

    for (let run = 1; run <= 2; run++) {
      const res = runCli(['install', '--all', '--global'], { HOME: tmpHome });
      assert.equal(res.status, 0, `run ${run} failed: ${res.stderr}`);
    }

    for (const rel of agentSubdirs) {
      const link = path.join(tmpHome, rel, 'astro-framework');
      assert.equal(fs.lstatSync(link).isSymbolicLink(), true, `${link} must be a symlink`);
      const target = fs.readlinkSync(link);
      assert.equal(path.isAbsolute(target), false, `expected relative symlink, got ${target}`);
      assert.match(target, /\.agents\/skills\/astro-framework$/);
      const skillMd = fs.readFileSync(path.join(link, 'SKILL.md'), 'utf8');
      assert.match(skillMd, /version: "4\.0\.0"/);
    }

    const checkRes = runCli(['check'], { HOME: tmpHome });
    assert.equal(checkRes.status, 0, checkRes.stderr);
    assert.match(checkRes.stdout, /ok \[antigravity\]:/);
  } finally {
    fs.rmSync(tmpHome, { recursive: true, force: true });
  }
});

test('install refuses to overwrite an existing real directory in an agent skills folder', () => {
  const tmpHome = fs.mkdtempSync(path.join(os.tmpdir(), 'astro-skills-guard-'));
  try {
    const realDir = path.join(tmpHome, '.claude', 'skills', 'astro-framework');
    fs.mkdirSync(realDir, { recursive: true });
    const sentinel = path.join(realDir, 'sentinel.txt');
    fs.writeFileSync(sentinel, 'do-not-delete', 'utf8');

    const res = runCli(['install', '--all', '--global', '--agent', 'claude-code'], { HOME: tmpHome });
    assert.notEqual(res.status, 0, 'must refuse overwriting a real directory');
    assert.match(res.stderr, /astro-framework/);
    assert.equal(fs.readFileSync(sentinel, 'utf8'), 'do-not-delete');
  } finally {
    fs.rmSync(tmpHome, { recursive: true, force: true });
  }
});

test('install --project writes canonical .agents/skills and project agent links', () => {
  const tmpProj = fs.mkdtempSync(path.join(os.tmpdir(), 'astro-skills-proj-'));
  try {
    const res = runCli(['install', '--skill', 'astro-framework', '--project'], {}, tmpProj);
    assert.equal(res.status, 0, res.stderr);
    const claudeLink = path.join(tmpProj, '.claude', 'skills', 'astro-framework');
    assert.equal(fs.lstatSync(claudeLink).isSymbolicLink(), true);
    assert.equal(fs.existsSync(path.join(claudeLink, 'SKILL.md')), true);
  } finally {
    fs.rmSync(tmpProj, { recursive: true, force: true });
  }
});
