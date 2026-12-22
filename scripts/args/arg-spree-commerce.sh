#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name (the dashboard answers at <name>-admin).')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Load the back end\'s sample catalogue (products, categories, customers, two orders) and offer the payment method "Check" on the storefront: what the step pack\'s scenarios read. Without it the store has its seed only (countries, zones, shipping).')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default account administrator (an admin of the store, administrator@example.com) with the workspace\'s shared password: what the test scenarios log in to the dashboard as.')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the storefront in a browser when it is ready.')
ARGEOF
