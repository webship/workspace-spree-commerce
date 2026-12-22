#!/usr/bin/env bash

# workspace-name: Spree Commerce (the open-source shop: admin dashboard and storefront)

# Installed by the Spree Commerce plugin (plugins.sh --install spree-commerce); __WORKSPACE__ is the workspace it was
# installed into.
#
# Build the open-source shop in containers: the back end from its official image (APIs and the admin dashboard at
# https://<name>-admin.ddev.site/dashboard) with its PostgreSQL, and the open-source storefront built from its source
# at https://<name>.ddev.site; update checks and usage data off, no payment provider; each service capped at 1 GB (the
# storefront's one-off build container at 5 GB). With --install the sample catalogue and the payment method "Check" on
# the storefront; with --add-users the default account administrator.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="spree-commerce";
distribution_title="Spree Commerce";
distribution_webroot="public";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} shop in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/spree-commerce/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/spree-commerce/args/arg-spree-commerce.sh || exit 1 ;

shift $#;

spree_commerce_build ;
