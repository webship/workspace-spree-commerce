#!/usr/bin/env bash

# Installed by the Spree Commerce plugin (plugins.sh --install spree-commerce); __WORKSPACE__ is the workspace it was
# installed into.
#
# The tools of a Spree Commerce shop of this workspace, in its containers: what the shop is, the back end's command
# line, a restart, its log, what it holds that a test run must leave as it found it, and the default accounts.

# Bootstrap.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

distribution_name="spree-commerce";

ARGPARSE_DESCRIPTION="The tools of a Spree Commerce shop of __WORKSPACE__: status, the back end's command line, a restart, the log, the counts, the default accounts"
source ${WORKSPACE_SCRIPTS}/plugins/spree-commerce/args/arg-spree-commerce-cli.sh || exit 1 ;

shift $#;

spree_commerce_cli_tool ;
