#!/usr/bin/env bash

# Spree Commerce for the Webship Workspace: make the open-source shop in a project of its own (the back end from its
# official image with its PostgreSQL, and the open-source storefront built from its source); with --install the store
# seeded with the back end's sample catalogue and the offline payment method "Check" offered on the storefront, with
# --add-users the default admin account; read what it holds, its log, its version; and wire its step pack into the
# testing setup.
#
# Placed by `plugins.sh --install spree-commerce` in core/scripts/plugins/spree-commerce/functions/, where bootstrap
# sources it after the core's own functions. Everything runs in the project's containers (DDEV by default), never on
# the host:
#   web         nginx: https://<project>.ddev.site to the storefront, https://<project>-admin.ddev.site to the back end;
#   spree       the back end, from the official image: the APIs and the admin dashboard (/dashboard);
#   storefront  the storefront (Next.js), from its source at a pinned commit in the project's storefront/ folder;
#   postgres    the database.
# Each service is capped at 1 GB. The storefront is built once in a container of its own that ends with the build
# (SPREE_COMMERCE_BUILD_MEMORY, 5 GB: the build needs it). Update checks, usage data and the agents' feedback are off;
# no payment provider. The back end's keys are in .ddev/.env.shop, a file only its owner reads; a password never goes
# on a command line.
#
# DDEV has no project type for it, so a project is recognised by a file (.ddev/config.spree-commerce.yaml, written by
# the builder), and four names are the ones the core's tools look for (the core asks for the user tools by the
# plugin's name, with its dash or with an underscore, so each has both; it runs every testing_configure_* function, so
# that one has one name only):
#   set_spree_commerce_users          the default accounts
#   add_spree_commerce_users          write them into the shop
#   cancel_spree_commerce_users       remove them
#   testing_configure_spree_commerce  the step pack in the testing stack (cmd-tools-testing.sh <project>)

# The step pack the shop is tested with and the release line it is required at.
readonly SPREE_COMMERCE_STEPS_PACKAGE='@webship-js/spree-commerce-steps';
readonly SPREE_COMMERCE_STEPS_VERSION='^2.0.0';

# The releases: the back end's image, the storefront's source, the database, the Node.js image of the storefront.
readonly SPREE_COMMERCE_VERSION="${SPREE_COMMERCE_VERSION:-6.1.1}";
readonly SPREE_COMMERCE_STOREFRONT_COMMIT="${SPREE_COMMERCE_STOREFRONT_COMMIT:-7b4ed525a999c329b5b4e4e37641000fdd3ba850}";
readonly SPREE_COMMERCE_DB_IMAGE="${SPREE_COMMERCE_DB_IMAGE:-postgres:18-alpine}";
readonly SPREE_COMMERCE_NODE_IMAGE="${SPREE_COMMERCE_NODE_IMAGE:-node:26-alpine}";
readonly SPREE_COMMERCE_BUILD_MEMORY="${SPREE_COMMERCE_BUILD_MEMORY:-5g}";

# The default accounts, the ones a scenario logs in as: administrator, an admin of the store (the whole dashboard).
# Accounts are configuration, created once in the shop; a test suite never creates or deletes one.
function set_spree_commerce_users() {
  users=(administrator);
  user_administrator_name='administrator' ;
  user_administrator_mail='administrator@example.com' ;
  user_administrator_password='dD.123123ddd' ;
  user_administrator_role='admin' ;
}
function set_spree-commerce_users() { set_spree_commerce_users "$@" ; }

# Is this folder a Spree Commerce project? The builder leaves .ddev/config.spree-commerce.yaml in it.
function spree_commerce_is_project() {
  [ -f "${1}/.ddev/config.spree-commerce.yaml" ] ;
}

# Go to the project a tool was asked about, or say why not.
function spree_commerce_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! spree_commerce_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a Spree Commerce project (it has no .ddev/config.spree-commerce.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# The files the container tool is told about the project: the back end, the storefront and the database as services,
# nginx in front of them, the memory caps, the back end's keys (made once), and the plugin's claim on the project.
function spree_commerce_write_ddev_config() {
  local project_path="$1" ;
  mkdir -p "${project_path}/.ddev/nginx_full" "${project_path}/public" || return 1 ;
  cat > "${project_path}/.ddev/config.spree-commerce.yaml" <<YAMLEOF
# Spree Commerce in this project. Written by the Spree Commerce builder of the workspace; build again rather than
# editing by hand. The web container serves no files of its own: its nginx sends https://\${DDEV_SITENAME}.ddev.site
# to the storefront and https://\${DDEV_SITENAME}-admin.ddev.site to the back end (.ddev/docker-compose.spree-commerce.yaml).
additional_hostnames:
  - ${PROJECT_NAME}-admin
web_environment:
  - SPREE_URL=http://spree:3000
YAMLEOF
  if [ ! -f "${project_path}/.ddev/.env.shop" ] ; then
    ( umask 077 ;
      set_spree_commerce_users ;
      {
        printf 'SECRET_KEY_BASE=%s\n' "$(openssl rand -hex 64)" ;
        printf 'JWT_SECRET_KEY=%s\n' "$(openssl rand -hex 64)" ;
        printf 'ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY=%s\n' "$(openssl rand -hex 32)" ;
        printf 'ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY=%s\n' "$(openssl rand -hex 32)" ;
        printf 'ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT=%s\n' "$(openssl rand -hex 32)" ;
        printf 'ADMIN_EMAIL=%s\n' "${user_administrator_mail}" ;
        printf 'ADMIN_PASSWORD=%s\n' "${user_administrator_password}" ;
      } > "${project_path}/.ddev/.env.shop" ) || return 1 ;
  fi
  cat > "${project_path}/.ddev/docker-compose.spree-commerce.yaml" <<YAMLEOF
# Written by the Spree Commerce builder of the workspace.
#   spree       the back end, from its official image: the APIs and the admin dashboard (/dashboard), port 3000.
#               Background jobs are not run in it. Update checks, usage data and the agents' feedback are off.
#   storefront  the open-source storefront, built once from its source in storefront/ by the builder, then served on
#               port 3001; until it is built it waits.
#   postgres    the database.
# The back end's keys are in .ddev/.env.shop (only its owner reads it). Each container is capped at 1 GB.
services:
  web:
    mem_limit: 1g
  postgres:
    image: ${SPREE_COMMERCE_DB_IMAGE}
    container_name: ddev-\${DDEV_SITENAME}-postgres
    restart: "no"
    environment:
      POSTGRES_HOST_AUTH_METHOD: trust
      PGDATA: /var/lib/postgresql/18/docker
    mem_limit: 1g
    labels:
      com.ddev.site-name: \${DDEV_SITENAME}
      com.ddev.approot: \${DDEV_APPROOT}
    volumes:
      - shop-db:/var/lib/postgresql
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -h 127.0.0.1 -U postgres"]
      interval: 3s
      retries: 40
      timeout: 3s
  spree:
    image: ghcr.io/spree/spree:${SPREE_COMMERCE_VERSION}
    container_name: ddev-\${DDEV_SITENAME}-spree
    restart: "no"
    env_file:
      - .env.shop
    environment:
      DATABASE_URL: postgres://postgres@postgres:5432/spree_production
      SPREE_HOST: \${DDEV_SITENAME}-admin.\${DDEV_TLD}
      RAILS_FORCE_SSL: "false"
      RAILS_ASSUME_SSL: "true"
      SOLID_QUEUE_IN_PUMA: "false"
      WEB_CONCURRENCY: "0"
      RAILS_MAX_THREADS: "5"
      SPREE_TELEMETRY_DISABLED: "1"
      SPREE_UPDATE_CHECK_DISABLED: "1"
      SPREE_AGENT_FEEDBACK_DISABLED: "1"
      DO_NOT_TRACK: "1"
      SPREE_RATE_LIMIT_REGISTER: "1000"
      SPREE_RATE_LIMIT_LOGIN: "1000"
      SPREE_RATE_LIMIT_REFRESH: "1000"
    expose:
      - "3000"
    mem_limit: 1g
    depends_on:
      postgres:
        condition: service_healthy
    labels:
      com.ddev.site-name: \${DDEV_SITENAME}
      com.ddev.approot: \${DDEV_APPROOT}
    volumes:
      - shop-storage:/rails/storage
    healthcheck:
      test: ["CMD-SHELL", "curl -fsS -o /dev/null http://localhost:3000/up"]
      interval: 5s
      retries: 60
      timeout: 5s
      start_period: 30s
  storefront:
    image: ${SPREE_COMMERCE_NODE_IMAGE}
    container_name: ddev-\${DDEV_SITENAME}-storefront
    restart: "no"
    user: "\${DDEV_UID}:\${DDEV_GID}"
    working_dir: /app
    environment:
      HOME: /app/.home
      NODE_ENV: production
      NEXT_TELEMETRY_DISABLED: "1"
      DO_NOT_TRACK: "1"
      PORT: "3001"
      HOSTNAME: 0.0.0.0
      SPREE_API_URL: http://spree:3000
      SPREE_IMAGES_URL: https://\${DDEV_SITENAME}-admin.\${DDEV_TLD}
      NEXT_PUBLIC_DEFAULT_COUNTRY: us
      NEXT_PUBLIC_DEFAULT_LOCALE: en
      NEXT_PUBLIC_SITE_URL: https://\${DDEV_SITENAME}.\${DDEV_TLD}
      VERCEL_ANALYTICS: "false"
    command: ["sh", "-c", "until [ -f .next/standalone/.built ]; do sleep 3; done; set -a; . ./.spree-key.env; set +a; cd .next/standalone && exec node server.js"]
    expose:
      - "3001"
    mem_limit: 1g
    labels:
      com.ddev.site-name: \${DDEV_SITENAME}
      com.ddev.approot: \${DDEV_APPROOT}
    volumes:
      - ../storefront:/app
volumes:
  shop-db:
  shop-storage:
YAMLEOF
  cat > "${project_path}/.ddev/nginx_full/nginx-site.conf" <<'NGINXEOF'
# Written by the Spree Commerce builder of the workspace: <project>.ddev.site goes to the storefront (port 3001),
# <project>-admin.ddev.site to the back end (port 3000). DDEV's router ends HTTPS and forwards plain HTTP here, so
# the apps are told the scheme the router forwarded.
map $http_x_forwarded_proto $forwarded_scheme {
    default $http_x_forwarded_proto;
    ''      $scheme;
}
map $http_upgrade $connection_upgrade {
    default upgrade;
    ''      close;
}
server {
    listen 80 default_server;
    listen 443 ssl default_server;
    server_name _;
    ssl_certificate /etc/ssl/certs/master.crt;
    ssl_certificate_key /etc/ssl/certs/master.key;
    include /etc/nginx/monitoring.conf;
    error_log /dev/stdout info;
    access_log /var/log/nginx/access.log;
    client_max_body_size 64m;
    resolver 127.0.0.11 valid=10s ipv6=off;
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-Proto $forwarded_scheme;
    proxy_set_header X-Forwarded-Host $host;
    proxy_set_header X-Forwarded-Port 443;
    proxy_set_header X-Forwarded-For $remote_addr;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection $connection_upgrade;
    proxy_http_version 1.1;
    proxy_read_timeout 300;
    proxy_buffer_size 32k;
    proxy_buffers 16 32k;
    location / {
        set $app http://storefront:3001;
        if ($host ~* "-admin\.") {
            set $app http://spree:3000;
        }
        proxy_pass $app;
    }
}
NGINXEOF
  printf '%s\n' '<!doctype html><title>Shop</title><p>Every request of this project goes to the shop.</p>' > "${project_path}/public/index.html" ;
}

# The name of a container of the project (ddev-<project>-<service>), from the project's own config.
function spree_commerce_container() {
  local name ;
  name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' .ddev/config.yaml | head -n 1)" ;
  echo "ddev-${name:-${PROJECT_NAME}}-${1}" ;
}

# A Ruby script run in the back end with the app loaded, read from stdin (a password in it never goes on a command
# line). `password` is the workspace's shared password.
function spree_commerce_ruby() {
  set_spree_commerce_users ;
  {
    printf 'password = %s\n' "$(SPREE_PW="${user_administrator_password}" python3 -c 'import json,os; print(json.dumps(os.environ["SPREE_PW"]))')" ;
    printf '%s\n' "$1" ;
  } | docker exec -i -w /rails "$(spree_commerce_container spree)" bin/rails runner - 2> >(grep -v -E 'warning:|^\[Spree|^\s*$' >&2) ;
}

# Wait until the back end answers in the project.
function spree_commerce_wait() {
  local i ;
  for i in $(seq 1 120) ; do
    if docker exec "$(spree_commerce_container spree)" curl -fsS -o /dev/null --max-time 5 http://localhost:3000/up > /dev/null 2>&1 ; then
      return 0 ;
    fi
    sleep 3 ;
  done
  echo "The back end did not answer; the last lines of its log:" ;
  ddev logs -s spree --tail 30 < /dev/null 2>&1 | tail -30 ;
  return 1 ;
}

# The release of the back end.
function spree_commerce_release() {
  spree_commerce_ruby 'print Spree.version' 2>/dev/null | tail -n 1 || echo 'not answering' ;
}

# Was the store seeded with the sample catalogue (--install)?
function spree_commerce_is_installed() {
  [ "$(spree_commerce_ruby 'print Spree::Product.count > 0 ? "yes" : "no"' 2>/dev/null | tail -n 1)" = yes ] ;
}

# The store: its seed (countries, zones, shipping, the first admin), the sample catalogue, "Check" offered on the
# storefront too, and the storefront's publishable API key.
function spree_commerce_add_test_content() {
  docker exec -w /rails -e CI=1 "$(spree_commerce_container spree)" spree seed < /dev/null > /dev/null || return 1 ;
  if ! spree_commerce_is_installed ; then
    docker exec -w /rails "$(spree_commerce_container spree)" bin/rails spree:load_sample_data < /dev/null > /dev/null || return 1 ;
  fi
  spree_commerce_ruby '
Spree::PaymentMethod::Check.find_by!(name: "Check").update!(display_on: "both", storefront_visible: true, active: true)
puts "  the sample catalogue (#{Spree::Product.count} products), the payment method Check on the storefront"
' || return 1 ;
}

# The storefront's source at the pinned commit, in the project's storefront/ folder. Fetched before the project
# starts: the storefront's service mounts the folder, and a folder the container tool makes for a mount is not the
# user's.
function spree_commerce_fetch_storefront() {
  local project_path="$1" ;
  if [ ! -d "${project_path}/storefront/.git" ] ; then
    git clone -q https://github.com/spree/storefront.git "${project_path}/storefront" || return 1 ;
  fi
  git -C "${project_path}/storefront" checkout -q "${SPREE_COMMERCE_STOREFRONT_COMMIT}" || return 1 ;
  mkdir -p "${project_path}/storefront/.home" ;
}

# The storefront's publishable key, and its build in a container of its own on the project's network (it reads the
# store from the back end), which ends with the build.
function spree_commerce_build_storefront() {
  local project_path="$1" key pnpm_version ;
  if [ ! -s "${project_path}/storefront/.spree-key.env" ] ; then
    key="$(spree_commerce_ruby '
store = Spree::Store.default
key = Spree::ApiKey.where(name: "Storefront", key_type: "publishable").first || Spree::ApiKey.create!(name: "Storefront", key_type: "publishable", store: store, server_side: true)
print key.token
' | tail -n 1)" ;
    ( umask 077 ; printf 'SPREE_PUBLISHABLE_KEY=%s\n' "${key}" > "${project_path}/storefront/.spree-key.env" ) || return 1 ;
  fi
  [ -f "${project_path}/storefront/.next/standalone/.built" ] && return 0 ;
  echo "  building the storefront (a few minutes; its build container is capped at ${SPREE_COMMERCE_BUILD_MEMORY})" ;
  pnpm_version="$(sed -n 's/.*"packageManager": "pnpm@\([^+"]*\).*/\1/p' "${project_path}/storefront/package.json")" ;
  docker run --rm --name "ddev-${PROJECT_NAME}-storefront-build" --memory "${SPREE_COMMERCE_BUILD_MEMORY}" \
    --memory-swap "${SPREE_COMMERCE_BUILD_MEMORY}" --network "ddev-${PROJECT_NAME}_default" --user "$(id -u):$(id -g)" \
    -v "${project_path}/storefront:/app" -w /app -e HOME=/app/.home -e NEXT_TELEMETRY_DISABLED=1 -e DO_NOT_TRACK=1 \
    -e NODE_ENV=production -e SPREE_API_URL=http://spree:3000 -e "SPREE_IMAGES_URL=https://${PROJECT_NAME}-admin.ddev.site" \
    -e NEXT_PUBLIC_DEFAULT_COUNTRY=us -e NEXT_PUBLIC_DEFAULT_LOCALE=en -e "NEXT_PUBLIC_SITE_URL=https://${PROJECT_NAME}.ddev.site" \
    -e VERCEL_ANALYTICS=false "${SPREE_COMMERCE_NODE_IMAGE}" sh -c "set -e; set -a; . ./.spree-key.env; set +a; \
      npx --yes pnpm@${pnpm_version} install --frozen-lockfile --prod=false; \
      npx --yes pnpm@${pnpm_version} run build; \
      cp -r public .next/standalone/; mkdir -p .next/standalone/.next; cp -r .next/static .next/standalone/.next/; \
      touch .next/standalone/.built" < /dev/null > /dev/null || return 1 ;
}

# Build a Spree Commerce project from nothing: the containers, the store (with --install the sample catalogue), the
# storefront, and with --add-users the default accounts.
function spree_commerce_build() {
  trim_project_name ;
  if ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]] ; then
    echo "The project name \"${PROJECT_NAME}\" must be small letters, digits and dashes: it is the host name of the shop." ;
    exit 1 ;
  fi
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  # nginx in the web container (in front of the apps), no database container of DDEV's.
  ddev config --project-type=php --docroot=public --webserver-type=nginx-fpm --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  spree_commerce_write_ddev_config "${project_path}" || exit 1 ;
  spree_commerce_fetch_storefront "${project_path}" || { echo "The storefront's source could not be fetched." ; exit 1 ; } ;
  ddev_up start -y || exit 1 ;
  spree_commerce_wait || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    spree_commerce_add_test_content || { echo "The store could not be seeded." ; exit 1 ; } ;
  else
    docker exec -w /rails -e CI=1 "$(spree_commerce_container spree)" spree seed < /dev/null > /dev/null || exit 1 ;
  fi
  spree_commerce_build_storefront "${project_path}" || { echo "The storefront could not be built." ; exit 1 ; } ;
  if [ "${ADD_USERS}" == 'yes' ] ; then
    set_spree_commerce_users ;
    add_spree_commerce_users || exit 1 ;
    cd "${project_path}" || exit 1 ;
  fi
  echo "${doc_name} ${PROJECT_NAME} has been built: Spree $(spree_commerce_release), with its open-source storefront." ;
  echo "Go to https://${PROJECT_NAME}.ddev.site (the storefront) and https://${PROJECT_NAME}-admin.ddev.site/dashboard (administrator@example.com, the workspace's shared password)" ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Write the default accounts into the shop: each an admin of the store, its password set back.
function add_spree_commerce_users() {
  spree_commerce_enter_project || return 1 ;
  local u m list="" ;
  for u in "${users[@]}" ; do
    m="user_${u}_mail" ;
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${u}";
    echo "          Email: ${!m}";
    echo "           Role: admin of the store";
    echo " ================================================================= ";
    list="${list}\"${!m}\", " ;
  done
  spree_commerce_ruby "
[${list}].each do |email|
  user = Spree.admin_user_class.find_or_initialize_by(email: email)
  user.password = password
  user.password_confirmation = password
  user.save!
  role = Spree::Role.find_or_create_by!(name: 'admin')
  user.spree_roles << role unless user.spree_roles.include?(role)
end
" || { cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ; } ;
  echo "The password is the workspace's shared test password; each account signs in with its email address." ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}
function add_spree-commerce_users() { add_spree_commerce_users "$@" ; }

# Remove the default accounts from the shop, all but the last admin (the dashboard needs one).
function cancel_spree_commerce_users() {
  spree_commerce_enter_project || return 1 ;
  local u m list="" ;
  for u in "${users[@]}" ; do
    m="user_${u}_mail" ;
    list="${list}\"${!m}\", " ;
  done
  spree_commerce_ruby "
[${list}].each do |email|
  user = Spree.admin_user_class.find_by(email: email)
  next unless user
  if Spree.admin_user_class.count <= 1
    puts '  ' + email + ': kept (the last admin of the store)'
  else
    user.destroy!
    puts '  ' + email + ': removed'
  end
end
" ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}
function cancel_spree-commerce_users() { cancel_spree_commerce_users "$@" ; }

# What the shop holds that a test run must leave as it found it, one line each. Products a scenario deletes stay in
# the database as deleted, and the orders a guest of the suite places (an address "webship-test-...@example.com") stay,
# as a shop keeps every order: both are left out and counted apart.
function spree_commerce_counts() {
  spree_commerce_ruby '
suite = Spree::Order.where("email LIKE ?", "webship-test-%")
puts "admins: #{Spree.admin_user_class.count}"
puts "customers: #{Spree.user_class.count}"
puts "products: #{Spree::Product.count}"
puts "products named webship-test: #{Spree::Product.where("name LIKE ?", "webship-test%").count}"
puts "variants: #{Spree::Variant.count}"
Spree::Order.where.not(id: suite.select(:id)).group(:status).count.sort.each { |status, n| puts "orders #{status}: #{n}" }
puts "orders of the suite: #{suite.count}"
puts "payment methods: #{Spree::PaymentMethod.count}"
' ;
}

# What cmd-tools-spree-commerce-cli.sh does: the first of --rails, --restart, --logs, --counts, --add-users,
# --cancel-users that was asked for; with none of them, what the shop is.
function spree_commerce_cli_tool() {
  trim_project_name ;
  spree_commerce_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${RAILS}" == '_none_' ] ; then
    # Unquoted on purpose: --rails "routes -g products" is a command and its arguments, run in the back end.
    docker exec -w /rails "$(spree_commerce_container spree)" bin/rails ${RAILS} < /dev/null ;
    exit $? ;
  fi

  if [ "${RESTART}" == 'yes' ] ; then
    ddev restart < /dev/null || exit 1 ;
    spree_commerce_wait || exit 1 ;
    echo "Spree $(spree_commerce_release): served again at https://${PROJECT_NAME}.ddev.site" ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s spree --tail 100 < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] ; then
    spree_commerce_counts || exit 1 ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_spree_commerce_users ;
    add_spree_commerce_users || exit 1 ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_spree_commerce_users ;
    cancel_spree_commerce_users || exit 1 ;
  else
    echo "${doc_name}/${PROJECT_NAME}: Spree $(spree_commerce_release) at https://${PROJECT_NAME}.ddev.site (the storefront) and https://${PROJECT_NAME}-admin.ddev.site/dashboard" ;
    if spree_commerce_is_installed ; then echo "Sample catalogue: yes" ; else echo "Sample catalogue: none (build again with --install)" ; fi
    echo "Holds:" ;
    spree_commerce_counts ;
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a Spree Commerce project. The core's testing_configure calls this in the
# project folder once webship-js is scaffolded and before the dependencies are installed; for a project that is not
# Spree Commerce it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives
# cucumber.js the tags that keep the pack's assertions that must fail out of a normal run, the users registry of the
# default accounts, the pack's settings (the address of the admin dashboard), the browser noise to leave out, and the
# address of the storefront, and writes a first feature when the project has none of its own. Every part is skipped
# when it is already there, so a second run adds what the first missed and never resets a suite.
function testing_configure_spree_commerce() {
  local project_path="$1";
  spree_commerce_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Spree Commerce: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Spree Commerce step pack (${SPREE_COMMERCE_STEPS_PACKAGE} ${SPREE_COMMERCE_STEPS_VERSION}).";
  set_spree_commerce_users ;
  local registry="" user user_mail user_password ;
  for user in "${users[@]}" ; do
    user_mail="user_${user}_mail"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_mail}|${!user_password}"$'\n' ;
  done
  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;
  site_name="${site_name:-${PROJECT_NAME}}" ;

  python3 - "${project_path}" "${SPREE_COMMERCE_STEPS_PACKAGE}" "${SPREE_COMMERCE_STEPS_VERSION}" "${registry}" "https://${site_name}.ddev.site" "https://${site_name}-admin.ddev.site/dashboard" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, registry, address, admin = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=2) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to the email address the dashboard's sign-in form",
        pad + "// asks for (the default accounts: cmd-tools-spree-commerce-cli.sh --add-users).",
        pad + "// WEBSHIP_USER_<HANDLE>_USERNAME and _PASSWORD replace them.",
        pad + "users: {",
    ]
    for handle, mail, password in rows:
        additions.append(pad + "  %s: { username: '%s', password: '%s' }," % (handle, mail, password))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if not re.search(r"^[ \t]*shop:[ \t]*\{", src, re.M):
    additions += [
        pad + "// The settings of the step pack: the admin dashboard's address (SHOP_ADMIN_URL wins), the storefront's",
        pad + "// country and language.",
        pad + "shop: { adminUrl: process.env.SHOP_ADMIN_URL || '%s', country: 'us/en' }," % admin,
    ]
    print('  cucumber.js: the settings of the step pack (shop)')
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# The browser noise of the shop: a wrong password (401, 422) and the dashboard asking again for a product it has just
# deleted (404).
noise = 'status of (401|403|404|422)'
if noise not in src:
    js = re.search(r"^([ \t]*)javascript:[ \t]*\{(.*)\},[ \t]*$", src, re.M)
    if js and 'ignore:' not in js.group(2):
        line = re.sub(r"\s*\},[ \t]*$", ", ignore: '%s' }," % noise, js.group(0))
        src = src[:js.start()] + line + src[js.end():]
        print('  cucumber.js: the browser noise of the shop is ignored')
    elif not js:
        src = src[:world.end()] + '\n' + pad + "javascript: { mode: process.env.WEBSHIP_JS_ERROR_MODE || 'warn', levels: ['error'], ignore: '%s' }," % noise + src[world.end():]
        print('  cucumber.js: the browser noise of the shop is ignored')

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the storefront's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the storefront (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the shop yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/spree-commerce/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the dashboard, a product and a guest's order" ;
  fi
}
