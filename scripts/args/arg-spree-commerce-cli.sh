#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The Spree Commerce project in this workspace.')
parser.add_argument('--rails',
                    default="_none_",
                    help='The back end\'s own command line (bin/rails) in its container, with its arguments. A value that starts with a dash is joined to the flag with =. Example: --rails "about"')
parser.add_argument('-r', '--restart',
                    action='store_true',
                    default=False,
                    help='Restart the project\'s containers (the back end, the storefront, the database and nginx).')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the back end\'s log.')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the shop holds that a test run must leave as it found it (admins, customers, products, variants, orders by status, payment methods; the orders of the suite left out), to compare test runs.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default account administrator again (an admin of the store, its password back).')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Remove the default accounts from the shop, all but the last admin.')
ARGEOF
