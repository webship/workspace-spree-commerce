# Changelog

## 1.0.0 (2026-12-22)

- First release: the builder `cmd-spree-commerce-project.sh` (the open-source shop in a DDEV project of its own: the
  back end from its official image 6.1.1 with its PostgreSQL and admin dashboard, the open-source storefront built from
  its source at a pinned commit; update checks and usage data off, no payment provider, each service capped at 1 GB;
  `--install` loads the sample catalogue and offers "Check" on the storefront, `--add-users` makes the admin account),
  the CLI tool `cmd-tools-spree-commerce-cli.sh` (status, `--rails`, `--restart`, `--logs`, `--counts`, `--add-users`,
  `--cancel-users`), the testing hook that wires `@webship-js/spree-commerce-steps` into the testing setup, and the AI
  items: the agents `spree-commerce-site-builder` and `spree-commerce-tester`, the skill `spree-commerce-scenarios`, the
  command `/spree-commerce-test` and two prompts.
