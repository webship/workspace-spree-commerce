import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-spree-commerce.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. An app
 * of this plugin has the builder's .ddev/config.spree-commerce.yaml.
 */
function project(kind: 'spree-commerce' | 'drupal') {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'spree-commerce-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'php'}\n`);
  if (kind === 'spree-commerce') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.spree-commerce.yaml'), 'web_environment:\n  - SPREE_URL=http://spree:3000\n');
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.22' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'spree-commerce');
  fs.mkdirSync(plugin, { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing/site.feature'), path.join(plugin, 'site.feature'));
  return { root, dir, scripts };
}

/**
 * Run bash with the plugin's functions sourced, and `ddev` and `docker` replaced by recorders of their command lines.
 * `docker exec -i` (a Ruby script the back end runs, read from stdin) records the script it was given (DOCKER_STDIN).
 */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() { echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ; return 0 ; }',
    'docker() {',
    '  echo "docker $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  if [ "$1" = exec ] && [ "$2" = -i ] ; then cat >> "${DOCKER_STDIN:-/dev/null}" ; fi ;',
    '  return 0 ;',
    '}',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the default account: an admin of the store at an example address, with a password the shop accepts', () => {
  const r = bash('distribution_name=spree-commerce ; set_${distribution_name}_users ; for u in "${users[@]}" ; do m="user_${u}_mail" ; p="user_${u}_password" ; g="user_${u}_role" ; echo "${u}|${!m}|${!p}|${!g}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  const rows = r.stdout.trim().split('\n').map((l) => l.split('|'));
  assert.deepStrictEqual(rows.map((x) => x[0]), ['administrator']);
  assert.deepStrictEqual(rows.map((x) => x[3]), ['admin']);
  for (const [name, mail, password] of rows) {
    assert.strictEqual(mail, `${name}@example.com`);
    assert.match(password, /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{8,}$/, 'upper and lower case, a number and a symbol');
  }
});

test('writing the accounts sends the password in the script the back end reads from stdin, never on a command line', () => {
  const p = project('spree-commerce');
  const log = path.join(p.root, 'ddev.log');
  const stdin = path.join(p.root, 'stdin.rb');
  const r = bash('distribution_name=spree-commerce ; set_${distribution_name}_users ; add_${distribution_name}_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log, DOCKER_STDIN: stdin });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.match(fs.readFileSync(log, 'utf8'), /^docker exec -i -w \/rails ddev-site1-spree bin\/rails runner -$/m);
  assert.doesNotMatch(fs.readFileSync(log, 'utf8'), /dD\.123123ddd/, 'no password on a command line');
  const script = fs.readFileSync(stdin, 'utf8');
  assert.match(script, /^password = "dD\.123123ddd"$/m);
  assert.match(script, /"administrator@example\.com"/);
  assert.match(script, /Spree::Role\.find_or_create_by!\(name: 'admin'\)/);
  assert.doesNotMatch(r.stdout, /dD\.123123ddd/, 'the password is not printed');
});

test('the builder refuses a bad name before it changes anything', () => {
  const p = project('spree-commerce');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', DDEV_LOG: path.join(p.root, 'ddev.log') };
  const fn = 'trim_project_name() { : ; } ; drop_database() { echo dropped ; } ; ddev_nodejs_version() { echo 24 ; } ; ddev_up() { : ; } ;';
  const name = bash(`${fn} spree_commerce_build`, { ...env, PROJECT_NAME: 'My_Site' });
  assert.notStrictEqual(name.status, 0);
  assert.match(name.stdout, /must be small letters, digits and dashes/);
  assert.doesNotMatch(name.stdout, /dropped/, 'nothing was dropped');
});

test('the project files: the back end, the storefront and the database, nginx in front, the claim, the keys once', () => {
  const p = project('spree-commerce');
  const r = bash(`PROJECT_NAME=site1 ; spree_commerce_write_ddev_config "${p.dir}"`);
  assert.strictEqual(r.status, 0, r.stderr);
  const compose = fs.readFileSync(path.join(p.dir, '.ddev', 'docker-compose.spree-commerce.yaml'), 'utf8');
  assert.match(compose, /image: ghcr\.io\/spree\/spree:6\.1\.1/);
  assert.match(compose, /image: postgres:18-alpine/);
  assert.match(compose, /image: node:26-alpine/);
  assert.match(compose, /container_name: ddev-\$\{DDEV_SITENAME\}-spree/, 'the compose variable is written for the container tool, not expanded');
  assert.doesNotMatch(compose, /docker\.sock:|\/proc:|\/sys:/, 'nothing of the host is mounted');
  const nginx = fs.readFileSync(path.join(p.dir, '.ddev', 'nginx_full', 'nginx-site.conf'), 'utf8');
  assert.match(nginx, /set \$app http:\/\/storefront:3001;/);
  assert.match(nginx, /set \$app http:\/\/spree:3000;/);
  assert.match(fs.readFileSync(path.join(p.dir, '.ddev', 'config.spree-commerce.yaml'), 'utf8'), /^  - site1-admin$/m);
  const env = path.join(p.dir, '.ddev', '.env.shop');
  assert.strictEqual((fs.statSync(env).mode & 0o777).toString(8), '600', 'the keys are for the owner only');
  const keys = fs.readFileSync(env, 'utf8');
  assert.match(keys, /^SECRET_KEY_BASE=[0-9a-f]{128}$/m);
  // A second write keeps the keys: the shop's data stays readable.
  bash(`PROJECT_NAME=site1 ; spree_commerce_write_ddev_config "${p.dir}"`);
  assert.strictEqual(fs.readFileSync(env, 'utf8'), keys);
});

test('the testing hook adds the pack, the tags, the users registry and the pack\'s settings, once', () => {
  const p = project('spree-commerce');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const first = bash(`testing_configure_spree_commerce "${p.dir}"`, env);
  assert.strictEqual(first.status, 0, first.stderr + first.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/spree-commerce-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/spree-commerce-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/);
  assert.match(cucumber, /administrator: \{ username: 'administrator@example\.com', password: 'dD\.123123ddd' \},/, 'the users registry');
  assert.match(cucumber, /shop: \{ adminUrl: process\.env\.SHOP_ADMIN_URL \|\| 'https:\/\/site1-admin\.ddev\.site\/dashboard', country: 'us\/en' \},/, 'the pack\'s settings');
  assert.match(cucumber, /javascript: \{ mode: .*ignore: 'status of \(401\|403\|404\|422\)'/, 'the browser noise of the shop');
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/, 'the address of the storefront');
  const feature = fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8');
  assert.match(feature, /Given I am logged in to the dashboard as "administrator"/, 'a first feature');
  // A second run adds nothing and resets nothing.
  const again = bash(`testing_configure_spree_commerce "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`testing_configure_spree_commerce "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.strictEqual(r.stdout, '');
});
