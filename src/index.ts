/**
 * Spree Commerce for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/spree-commerce/ (with the first feature of an app),
 * and its AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills,
 * the command in AI Commands, the prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in
 * the Build list because it is a cmd-*-project.sh, the row menus are the core's, the AI items are listed like any
 * other. What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A Spree Commerce shop is a DDEV project of type php (nginx in front of the back end and the
 * storefront): the plugin claims it with .ddev/config.spree-commerce.yaml, and the core's tools call its functions
 * under spree-commerce.
 */
export const PLATFORM = 'spree-commerce';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-spree-commerce-project.sh', 'cmd-tools-spree-commerce-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['spree-commerce-site-builder', 'spree-commerce-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['spree-commerce-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['spree-commerce-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['spree-commerce-build-and-test', 'spree-commerce-scenarios-for-an-area'];

/** What the assistant is told about Spree Commerce in this workspace. */
export function assistantContext(): string {
  return [
    'Spree Commerce (a plugin, @webship.co/workspace-spree-commerce): the open-source shop is built with',
    '`bash cmd-spree-commerce-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'a DDEV project of type php with no database container of DDEV\'s, whose nginx sends https://<name>.ddev.site to the storefront and https://<name>-admin.ddev.site to the back end (the official ghcr.io/spree/spree image at a pinned release: the APIs and the admin dashboard at /dashboard), with its PostgreSQL;',
    'the open-source storefront is built once from its source at a pinned commit, in a container of its own that needs about 5 GB and ends with the build; each service is capped at 1 GB.',
    'Update checks and usage data are off; there is no payment provider.',
    '`--install` loads the sample catalogue and offers the payment method "Check" on the storefront; `--add-users` makes the account administrator (administrator@example.com, an admin of the store, the workspace\'s shared password).',
    '`bash cmd-tools-spree-commerce-cli.sh <name>` says what the shop is; `--rails <args>` runs the back end\'s command line,',
    '`--restart` restarts the project, `--logs` shows the back end\'s log, `--counts` says what a test run must leave as it found it,',
    '`--add-users` and `--cancel-users` manage the default account.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the Spree Commerce step pack; `--run` runs the suite.',
    `For Spree Commerce work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Never enter a card, a payment provider\'s key or a licence key, and never sign in to the vendor\'s services.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
