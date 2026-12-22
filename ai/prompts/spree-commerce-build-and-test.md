Build a Spree Commerce shop with its sample catalogue and admin account in a sites folder and prove it with its first webship-js feature.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Build the Spree Commerce shop named <name> with its sample catalogue and admin account in this sites folder and test it with webship-js
# ~/workspace/<dev|test|sandboxes|demos> · https://<name>.ddev.site and https://<name>-admin.ddev.site/dashboard · container-based (DDEV by default)
# the builder deletes a project of the same name first: stop if <name> is a site somebody still needs
# four containers, each capped at 1 GB, and a one-off build of the storefront that needs about 5 GB: check free -g and df -h / first, build one shop at a time
# the open-source shop only: no payment provider, no card, no licence key, no sign-in to any vendor service; the guest pays with "Check"
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-spree-commerce-project.sh <name> --install --add-users
   (the back end, its database and the storefront; the sample catalogue; the admin account)
2. bash cmd-tools-spree-commerce-cli.sh <name>
   tell me the release and what it holds
3. bash cmd-tools-testing.sh <name>
   webship-js, the step pack, its settings and tests/features/site.feature
4. bash cmd-tools-testing.sh <name> --dry-run --path tests/features/site.feature
5. bash cmd-tools-testing.sh <name> --run --path tests/features/site.feature

If a command fails, show the line that failed and stop. Do not retry with other flags.
When the feature is green: the address, the release, how many scenarios and steps passed.
Then ask me whether to keep the site or remove it with: bash cmd-tools-remove.sh <name>
"""
```
