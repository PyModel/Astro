#!/usr/bin/env node
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const PKG_ROOT = path.resolve(__dirname, '..');
const SKILLS_SRC = path.join(PKG_ROOT, 'skills');
const PKG_JSON = JSON.parse(fs.readFileSync(path.join(PKG_ROOT, 'package.json'), 'utf8'));

const KNOWN_AGENTS = {
  'claude-code': '.claude/skills',
  antigravity: '.gemini/antigravity/skills',
  'antigravity-cli': '.gemini/antigravity-cli/skills',
  codex: '.codex/skills',
  cursor: '.cursor/skills',
  opencode: '.config/opencode/skills',
  cline: '.cline/skills',
  windsurf: '.windsurf/skills',
  copilot: '.copilot/skills',
  pi: '.pi/agent/skills',
  omp: '.omp/agent/skills',
};

const DEFAULT_FALLBACK_AGENTS = ['claude-code', 'antigravity', 'antigravity-cli', 'codex', 'cursor'];
const PROJECT_AGENTS = { 'claude-code': '.claude/skills', cursor: '.cursor/skills' };

function getHome() {
  return process.env.HOME || os.homedir();
}

function listBundledSkills() {
  if (!fs.existsSync(SKILLS_SRC)) return [];
  return fs
    .readdirSync(SKILLS_SRC, { withFileTypes: true })
    .filter((d) => d.isDirectory() && fs.existsSync(path.join(SKILLS_SRC, d.name, 'SKILL.md')))
    .map((d) => {
      const skillMd = fs.readFileSync(path.join(SKILLS_SRC, d.name, 'SKILL.md'), 'utf8');
      const fm = skillMd.match(/^---\r?\n([\s\S]*?)\r?\n---/)?.[1] ?? '';
      const version = fm.match(/^\s*version:\s*["']?([^"'\n]+)["']?/m)?.[1]?.trim() ?? 'unknown';
      const description = fm.match(/^description:\s*["']?(.+?)["']?\s*$/m)?.[1]?.trim() ?? '';
      return { name: d.name, version, description, srcDir: path.join(SKILLS_SRC, d.name) };
    })
    .sort((a, b) => a.name.localeCompare(b.name));
}

function printHelp() {
  console.log(`astro-agent-skills v${PKG_JSON.version} — Astro 7 & React 19 Agent Skills Installer

Usage:
  npx -y @pythoughts/astro-agent-skills [command] [options]

Commands:
  install (default)   Install skills to canonical .agents/skills and link agent dirs
  setup-docs [args]   Run astro-framework/scripts/setup-astro-docs.sh in a project
  list                List bundled skills and versions
  check               Check canonical and agent skill symlinks

Install options:
  --all                       Install all bundled skills (default)
  -s, --skill <name[,name]>   Install specific skill(s) (astro-framework, learning-astro)
  -g, --global                User-level install under ~/.agents/skills (default)
  -p, --project               Project-level install under ./.agents/skills
  -a, --agent <list>          Target specific agent(s) (${Object.keys(KNOWN_AGENTS).join(', ')})
  --symlink-source            Symlink canonical store to repo checkout (refused from _npx)
  --force                     Replace symlinks pointing elsewhere (never deletes real dirs)
  --dry-run                   Show planned actions without writing
  -h, --help                  Show help
  -v, --version               Show version

Tip: Also compatible with skills.sh:
  npx skills add PyModel/Astro --all -g`);
}

function safeRealpath(p) {
  try {
    return fs.realpathSync(p);
  } catch {
    return path.resolve(p);
  }
}

function lstatOrNull(p) {
  try {
    return fs.lstatSync(p);
  } catch {
    return null;
  }
}

function detectGlobalAgentDirs(home, explicitAgents) {
  const dirs = new Map();
  if (explicitAgents.length > 0) {
    for (const a of explicitAgents) {
      const rel = KNOWN_AGENTS[a];
      if (!rel) {
        console.error(`ERROR: Unknown agent "${a}". Valid: ${Object.keys(KNOWN_AGENTS).join(', ')}`);
        process.exit(1);
      }
      dirs.set(a, path.join(home, rel));
    }
    return dirs;
  }

  for (const [agent, rel] of Object.entries(KNOWN_AGENTS)) {
    const full = path.join(home, rel);
    const parent = path.dirname(full);
    if (fs.existsSync(full) || fs.existsSync(parent)) {
      dirs.set(agent, full);
    }
  }

  if (dirs.size === 0) {
    for (const agent of DEFAULT_FALLBACK_AGENTS) {
      dirs.set(agent, path.join(home, KNOWN_AGENTS[agent]));
    }
  }
  return dirs;
}

function copySkillDir(srcDir, destDir) {
  fs.cpSync(srcDir, destDir, {
    recursive: true,
    force: true,
    filter: (src) => {
      const base = path.basename(src);
      return base !== '.git' && base !== 'evals' && base !== '.DS_Store';
    },
  });
}

function installCanonical(skill, canonicalBase, opts) {
  const dest = path.join(canonicalBase, skill.name);
  if (opts.symlinkSource) {
    if (PKG_ROOT.includes(`${path.sep}_npx${path.sep}`) || PKG_ROOT.includes('/_npx/')) {
      console.error(`ERROR: --symlink-source cannot be used from an ephemeral _npx cache (${PKG_ROOT}). Omit --symlink-source to copy into ${canonicalBase}.`);
      process.exit(1);
    }
    const st = lstatOrNull(dest);
    if (st && !st.isSymbolicLink() && st.isDirectory()) {
      console.error(`ERROR: Refusing to replace existing real directory: ${dest}`);
      process.exit(1);
    }
    if (opts.dryRun) {
      console.log(`[dry-run] symlink canonical ${dest} -> ${skill.srcDir}`);
      return dest;
    }
    fs.mkdirSync(canonicalBase, { recursive: true });
    if (st) fs.unlinkSync(dest);
    fs.symlinkSync(skill.srcDir, dest);
    return dest;
  }

  const st = lstatOrNull(dest);
  if (st?.isSymbolicLink()) {
    const target = safeRealpath(dest);
    if (target === safeRealpath(skill.srcDir)) {
      return dest; // Already linked directly to this exact source checkout
    }
    if (!opts.force) {
      console.error(`ERROR: Canonical path ${dest} is a symlink to ${target}. Pass --force to replace it.`);
      process.exit(1);
    }
    if (!opts.dryRun) fs.unlinkSync(dest);
  }
  if (opts.dryRun) {
    console.log(`[dry-run] copy ${skill.srcDir} -> ${dest}`);
    return dest;
  }
  fs.mkdirSync(canonicalBase, { recursive: true });
  copySkillDir(skill.srcDir, dest);
  return dest;
}

function linkIntoAgentDir(skillName, canonicalDest, agentSkillsDir, opts) {
  if (safeRealpath(agentSkillsDir) === safeRealpath(path.dirname(canonicalDest))) {
    return { status: 'skipped-canonical' };
  }
  const linkPath = path.join(agentSkillsDir, skillName);
  const relTarget = path.relative(agentSkillsDir, canonicalDest);
  const st = lstatOrNull(linkPath);

  if (st && !st.isSymbolicLink()) {
    console.error(`ERROR: Refusing to overwrite existing real path (not a symlink): ${linkPath}`);
    process.exit(1);
  }

  if (st?.isSymbolicLink()) {
    const resolvedExisting = path.resolve(agentSkillsDir, fs.readlinkSync(linkPath));
    const expectedCanonical = path.resolve(canonicalDest);
    if (resolvedExisting !== expectedCanonical && safeRealpath(linkPath) !== safeRealpath(canonicalDest)) {
      if (!opts.force) {
        console.error(`ERROR: Existing symlink ${linkPath} points to ${fs.readlinkSync(linkPath)} (not ${relTarget}). Pass --force to replace.`);
        process.exit(1);
      }
    }
    if (opts.dryRun) {
      console.log(`[dry-run] relink ${linkPath} -> ${relTarget}`);
      return { status: 'linked', linkPath, relTarget };
    }
    fs.unlinkSync(linkPath);
  } else if (opts.dryRun) {
    console.log(`[dry-run] link ${linkPath} -> ${relTarget}`);
    return { status: 'linked', linkPath, relTarget };
  }

  fs.mkdirSync(agentSkillsDir, { recursive: true });
  fs.symlinkSync(relTarget, linkPath);

  if (!fs.existsSync(path.join(linkPath, 'SKILL.md'))) {
    console.error(`ERROR: Broken skill link (SKILL.md not readable): ${linkPath} -> ${relTarget}`);
    process.exit(1);
  }
  return { status: 'linked', linkPath, relTarget };
}

function parseInstallArgs(args) {
  const opts = {
    skills: [],
    global: true,
    agents: [],
    symlinkSource: false,
    force: false,
    dryRun: false,
  };
  for (let i = 0; i < args.length; i++) {
    const a = args[i];
    if (a === '--all' || a === '-y' || a === '--yes') continue;
    if (a === '-g' || a === '--global') opts.global = true;
    else if (a === '-p' || a === '--project') opts.global = false;
    else if (a === '--symlink-source') opts.symlinkSource = true;
    else if (a === '--force') opts.force = true;
    else if (a === '--dry-run') opts.dryRun = true;
    else if (a === '-s' || a === '--skill') {
      const val = args[++i];
      if (!val) { console.error('ERROR: Missing value for --skill'); process.exit(1); }
      opts.skills.push(...val.split(',').map((s) => s.trim()).filter(Boolean));
    } else if (a === '-a' || a === '--agent') {
      const val = args[++i];
      if (!val) { console.error('ERROR: Missing value for --agent'); process.exit(1); }
      opts.agents.push(...val.split(',').map((s) => s.trim()).filter(Boolean));
    } else if (a === '-h' || a === '--help') {
      printHelp();
      process.exit(0);
    } else {
      console.error(`ERROR: Unknown option "${a}". Run with --help for usage.`);
      process.exit(1);
    }
  }
  return opts;
}

function runInstall(args) {
  const opts = parseInstallArgs(args);
  const bundled = listBundledSkills();
  const selected =
    opts.skills.length === 0 || opts.skills.includes('*')
      ? bundled
      : opts.skills.map((name) => {
          const found = bundled.find((s) => s.name === name);
          if (!found) {
            console.error(`ERROR: Unknown skill "${name}". Available: ${bundled.map((s) => s.name).join(', ')}`);
            process.exit(1);
          }
          return found;
        });

  const baseRoot = opts.global ? getHome() : process.cwd();
  const canonicalBase = path.join(baseRoot, '.agents', 'skills');
  const agentDirs = opts.global
    ? detectGlobalAgentDirs(baseRoot, opts.agents)
    : new Map(
        (opts.agents.length ? opts.agents : Object.keys(PROJECT_AGENTS)).map((a) => {
          const rel = PROJECT_AGENTS[a] ?? KNOWN_AGENTS[a];
          if (!rel) { console.error(`ERROR: Unknown agent "${a}"`); process.exit(1); }
          return [a, path.join(baseRoot, rel)];
        }),
      );

  for (const skill of selected) {
    const canonicalDest = installCanonical(skill, canonicalBase, opts);
    console.log(`Installed ${skill.name} (v${skill.version}) -> ${canonicalDest}`);
    for (const [agent, dir] of agentDirs) {
      const res = linkIntoAgentDir(skill.name, canonicalDest, dir, opts);
      if (res.status === 'linked') {
        console.log(`  linked [${agent}]: ${res.linkPath} -> ${res.relTarget}`);
      }
    }
  }
  console.log('\nDone. Reload skills in open agent sessions (/reload-skills, /reload, or restart).');
}

function runCheck() {
  const home = getHome();
  const bundled = listBundledSkills();
  let broken = 0;

  for (const skill of bundled) {
    const canonical = path.join(home, '.agents', 'skills', skill.name);
    if (!fs.existsSync(path.join(canonical, 'SKILL.md'))) {
      console.log(`not linked: ${canonical} (run: npx -y @pythoughts/astro-agent-skills install --all -g)`);
      continue;
    }
    for (const [agent, rel] of Object.entries(KNOWN_AGENTS)) {
      const dir = path.join(home, rel);
      if (!fs.existsSync(dir)) continue;
      const linkPath = path.join(dir, skill.name);
      const st = lstatOrNull(linkPath);
      if (!st) {
        console.log(`not linked: ${linkPath} (fix: ln -sn ${path.relative(dir, canonical)} ${linkPath})`);
      } else if (!fs.existsSync(path.join(linkPath, 'SKILL.md'))) {
        console.error(`BROKEN: ${linkPath}`);
        broken++;
      } else {
        console.log(`ok [${agent}]: ${linkPath}`);
      }
    }
  }
  if (broken > 0) process.exit(1);
}

function runSetupDocs(args) {
  const script = path.join(SKILLS_SRC, 'astro-framework', 'scripts', 'setup-astro-docs.sh');
  const res = spawnSync('bash', [script, ...args], { stdio: 'inherit' });
  process.exit(res.status ?? 1);
}

const argv = process.argv.slice(2);
const cmd = argv[0];

if (cmd === '-h' || cmd === '--help') {
  printHelp();
} else if (cmd === '-v' || cmd === '--version') {
  console.log(PKG_JSON.version);
} else if (cmd === 'list') {
  for (const s of listBundledSkills()) {
    console.log(`${s.name} (v${s.version})\n  ${s.description}`);
  }
} else if (cmd === 'check') {
  runCheck();
} else if (cmd === 'setup-docs') {
  runSetupDocs(argv.slice(1));
} else if (cmd === 'install') {
  runInstall(argv.slice(1));
} else {
  runInstall(argv);
}
