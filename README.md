<p align="center"><img src="https://raw.githubusercontent.com/webship/spree-commerce-steps/2.0.x/assets/logo.svg" alt="Spree Commerce logo" width="120"></p>

# @webship.co/workspace-spree-commerce

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-spree-commerce) · [GitHub](https://github.com/webship/workspace-spree-commerce) · [Issues](https://github.com/webship/workspace-spree-commerce/issues) · [Releases](https://github.com/webship/workspace-spree-commerce/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Spree Commerce for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes the
open-source shop in containers (the back end from its official image, with its PostgreSQL and its admin dashboard, and
the open-source storefront built from its source); its sample catalogue and its admin account; a tool that runs the
back end's command line and reads its log and what it holds; the
[Spree Commerce step pack](https://github.com/webship/spree-commerce-steps) wired into the workspace's testing setup;
and its AI items (two agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): a shop is a row like any other, so the row menus the core draws
(start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its shops with a file of its own
(`.ddev/config.spree-commerce.yaml`).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-spree-commerce --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate spree-commerce --with-needs                        # plugins.spree-commerce in settings.yml
bash core/scripts/plugins.sh --install spree-commerce                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure spree-commerce                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require spree-commerce --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove spree-commerce` then takes the package out
of the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-spree-commerce-project.sh`, `cmd-tools-spree-commerce-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `spree-commerce-site-builder`, `spree-commerce-tester` | `ai-agents/` |
| The skill `spree-commerce-scenarios` | `ai-skills/` |
| The command `/spree-commerce-test` | `ai-commands/` |
| The prompts `spree-commerce-build-and-test`, `spree-commerce-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh`, which this plugin's testing hook answers to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate spree-commerce --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install spree-commerce
```

Everything the builder runs for a shop runs in containers, through the container tool the workspace already needs.
The plugin asks for no command of its own on the machine. Its shops run on DDEV, the workspace's default runtime; the
builder does not offer the other runtimes of the workspace yet.

A shop is four containers, each capped at 1 GB: the web container (nginx in front of the apps), `spree` (the back end,
about 500 MB in use), `postgres` and `storefront` (about 100 MB). The storefront is built once from its source in a
container of its own that ends with the build: that build needs about 5 GB for a few minutes
(`SPREE_COMMERCE_BUILD_MEMORY`), so check `free -g` first. Nothing is published on the machine.

## The open-source shop only

The back end is under the BSD-3-Clause licence and its storefront under MIT. The builder runs the official image
`ghcr.io/spree/spree` and the storefront's own source at a pinned commit:

- update checks, usage data and the agents' feedback to the vendor are off (`SPREE_TELEMETRY_DISABLED`,
  `SPREE_UPDATE_CHECK_DISABLED`, `SPREE_AGENT_FEEDBACK_DISABLED`), and the storefront's build sends nothing out;
- no payment provider: a guest pays with the offline payment method "Check", which `--install` offers on the storefront;
- no vendor account and no licence key anywhere.

## What the package holds

| File | What it is |
| --- | --- |
| `commands/cmd-spree-commerce-project.sh` | The builder, in the Build list as **Spree Commerce (the open-source shop: admin dashboard and storefront)**, installed in every sites folder |
| `commands/cmd-tools-spree-commerce-cli.sh` | The run of a shop: what it is, the back end's command line, a restart, its log, what it holds, the default account |
| `scripts/functions/fun-spree-commerce.sh` | The functions both call, and the hooks the core's tools look for (`set_spree_commerce_users`, `add_spree_commerce_users`, `cancel_spree_commerce_users`, each also under its dashed name, and `testing_configure_spree_commerce`) |
| `scripts/args/arg-spree-commerce.sh`, `scripts/args/arg-spree-commerce-cli.sh` | Their arguments |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `ai/agents/`, `ai/skills/`, `ai/commands/`, `ai/prompts/` | The AI items |
| `features/spree-commerce.feature` | The plugin's own webship-js feature, run against a dashboard with the plugin installed |
| `src/index.ts` | What the dashboard's assistant is told about Spree Commerce |
| `i18n/en.json`, `i18n/ar.json` | The strings the plugin draws, and their Arabic |

## What is different from a CMS

| | WordPress (the reference plugin) | Spree Commerce |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=php --webserver-type=nginx-fpm`, no database container of DDEV's; nginx sends the project's address to the storefront and `<name>-admin` to the back end |
| Recognised by | The DDEV project type | The file `.ddev/config.spree-commerce.yaml`, the plugin's claim on the project |
| Getting the code | `wp core download` | The official image `ghcr.io/spree/spree` (6.1.1) and the storefront's source at a pinned commit |
| Install | `wp core install` | The back end prepares its database at its start; the builder seeds the store |
| Database | MariaDB | PostgreSQL, a service of the project |
| Accounts | WP-CLI | A Ruby script the back end reads from stdin |
| Removing it | `ddev delete` | The same; the volumes go with it |

## The commands

`bash <command> --help` is always safe.

### Build a shop

```bash
cd ~/workspace/dev
bash cmd-spree-commerce-project.sh shopsite --install --add-users   # what the step pack's scenarios read
bash cmd-spree-commerce-project.sh shopbare                         # the store's seed only
```

| Flag | What it does |
| --- | --- |
| `--install` | The back end's sample catalogue (products, categories, customers, two orders) and the payment method "Check" offered on the storefront |
| `--add-users` | The default account `administrator` (`administrator@example.com`, an admin of the store, the workspace's shared password) |
| `--launch` | Open the storefront when it is ready |

The storefront answers at `https://shopsite.ddev.site` and the dashboard at `https://shopsite-admin.ddev.site/dashboard`.
A project of the same name is deleted first. The first build pulls the images and builds the storefront (about ten
minutes).

### Work on a shop

```bash
bash cmd-tools-spree-commerce-cli.sh shopsite                  # release, catalogue, what it holds
bash cmd-tools-spree-commerce-cli.sh shopsite --rails about    # the back end's command line
bash cmd-tools-spree-commerce-cli.sh shopsite --restart        # the project's containers
bash cmd-tools-spree-commerce-cli.sh shopsite --logs           # the end of the back end's log
bash cmd-tools-spree-commerce-cli.sh shopsite --counts         # what a test run must leave as it found it
bash cmd-tools-spree-commerce-cli.sh shopsite --add-users      # the default account again
bash cmd-tools-spree-commerce-cli.sh shopsite --cancel-users   # remove it (the last admin stays)
```

### Test a site

```bash
bash cmd-tools-testing.sh shopsite                  # webship-js, the step pack, its settings, a first feature
bash cmd-tools-testing.sh shopsite --run            # run the suite in the container
bash cmd-tools-testing.sh shopsite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a Spree Commerce shop it also adds `@webship-js/spree-commerce-steps`
to `package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the users registry, the
pack's settings (the admin dashboard's address), the browser noise of the shop (`javascript.ignore`), the tags that
keep the pack's assertions that must fail out of a normal run, and the storefront's address in place of the starter's
`http://localhost:8080`. It places `tests/features/site.feature` when the project has none. Run it again and it adds
what is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `spree-commerce-scenarios` lists
them by area):

```gherkin
Feature: A product in the dashboard
  Scenario: A product is made and deleted
    Given I am logged in to the dashboard as "administrator"
    When I start a new product
    And I fill in "Name" with "webship-test-lamp"
    And I set the price of the "Default" variant to "24.00"
    And I create the product
    Then the price of the "Default" variant should be "24.00"
    When I delete the product
    Then the product list should not show "webship-test-lamp"
```

`tests/features/site.feature` and the features of the step pack pass on a shop built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places it
in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `spree-commerce-site-builder` | Build, maintain or remove a shop with the commands above, in containers only |
| Agent | `spree-commerce-tester` | Set the testing stack up, look at the shop in the Playwright MCP browser first, write scenarios from the pack's steps and run them; a suite removes what it makes and never writes a platform name into a step phrase |
| Skill | `spree-commerce-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the traps found on a real shop, and three features that pass on a shop with its sample catalogue |
| Command | `/spree-commerce-test <site> [feature or @tag]` | Run the suite of a shop from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `spree-commerce-build-and-test` | Start a session that builds a shop, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `spree-commerce-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of the shop |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command into
Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh spree-commerce-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh spree-commerce-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh spree-commerce-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from the
folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout are
Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says in
words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI as it
is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/spree-commerce.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Licence

The plugin is under the ISC licence. Spree Commerce is under the BSD-3-Clause licence and its storefront under MIT. The
plugin holds none of their code: the builder runs the official image and checks the storefront's source out.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.

---

Logo: Spree Commerce, the favicon of its admin dashboard (BSD-3-Clause), unmodified; shown from the step pack's repository.
