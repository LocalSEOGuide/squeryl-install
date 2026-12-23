#!/bin/sh
# Prepares an Ubuntu server for Squeryl, then installs Squeryl on it. Run it as root. It is safe to run again: it does only
# what is still missing.
#
#   curl -fsSL <address of this file> | sh
#
# 1. The server: Docker if there is none, and one Traefik for the whole server. Traefik holds ports 80 and 443, gets every
#    https certificate, and passes each web address to the program it belongs to, so a server can run several Squeryls, and
#    other programs beside them. One already here is used, not replaced.
# 2. Squeryl: an account to run it under (your SSH keys work for it too), then install.sh there, which asks for your license
#    key and the web address.
#
# With nobody there to answer, as in a hosting provider's post-install script, it stops after 1. So it does with
# --prepare-only: curl … | sh -s -- --prepare-only
#
# The help below lists its settings, with examples: curl … | sh -s -- --help, or sh server.sh --help
set -eu

show_help() {
  cat <<'EOF'
Prepares an Ubuntu server and installs Squeryl on it, at a web address of its own.

First it sets up the server: Docker if there is none, and one Traefik, which gives every program on the server its https
address. Then it makes an account for Squeryl and installs it there. It is safe to run again: it does only what is missing.

Before you start, point the web address at this server with a DNS A record, let ports 80 and 443 in through your
provider's firewall, and have your license key ready.

HOW TO RUN IT
  Signed in to the server as root:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh | sh

  Or download server.sh, read it, and run:  sh server.sh

OPTIONS
  --prepare-only            Set up Docker and Traefik, then stop. It also stops there when nobody is present to answer, as in
                            a hosting provider's post-install script.
  -h, --help                Show this help.

SETTINGS
  Put any of these before sh. All are optional.

  SQUERYL_ACCOUNT           The account that runs Squeryl, new or already there. Usually squeryl.
                            [Default: squeryl]
  SQUERYL_ADDRESS           Its web address, such as squeryl.example.com, instead of being asked for it.
                            [Default: none, so it asks you]
  SQUERYL_DIR               The folder Squeryl goes in. Usually Squeryl, in the account's home folder.
                            [Default: Squeryl, in the account's home folder, such as /home/squeryl/Squeryl]
  SQUERYL_PROJECT           Its name in Docker. Usually the account's name. A second Squeryl under the same account needs
                            another name and another folder. Small letters, digits, - and _.
                            [Default: the account's name]
  SQUERYL_VERSION           The version to install. Usually the current release.
                            [Default: the current release]
  SQUERYL_LICENSE_KEY_FILE  A file holding your license key, instead of being asked for it. The account must be able to
                            read it.
                            [Default: none, so it asks you]

  For testing:
  SQUERYL_STAGING           1 gives every address on this server a test certificate. Browsers warn about those, but they
                            don't use up the weekly limit on real ones. 0 goes back to real ones.
                            [Default: none, so nothing changes. A new server gets real certificates]
  SQUERYL_STARTER_URL       Where to get install.sh, such as file:///srv/squeryl/install.sh for a copy on the server.
                            [Default: https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh]
  SQUERYL_IMAGE_SOURCE      Where Squeryl's image is downloaded from.
                            [Default: ghcr.io/squeryl-ai/squeryl-tracker]
  SQUERYL_LICENSE_SERVICE   The license service to use.
                            [Default: https://license.squeryl-ai.cloud/squeryl]

EXAMPLES
  Only prepare the server:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh |
      sh -s -- --prepare-only

  A second Squeryl, under an account of its own:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh |
      SQUERYL_ACCOUNT=team2 SQUERYL_ADDRESS=team2.example.com sh

  A second Squeryl, under the same account, in another folder:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh |
      SQUERYL_DIR=/home/squeryl/squeryl-2 SQUERYL_PROJECT=squeryl-2 SQUERYL_ADDRESS=team2.example.com sh

  From your own computer, with copies of server.sh and install.sh in /srv/squeryl on the server, and every choice made:
    ssh -t root@server.example.com 'cd /srv/squeryl && SQUERYL_ACCOUNT=squeryl SQUERYL_DIR=/home/squeryl/squeryl-2 SQUERYL_PROJECT=squeryl-2 SQUERYL_ADDRESS=team2.example.com SQUERYL_VERSION=1.2.3 SQUERYL_STARTER_URL=file:///srv/squeryl/install.sh sh server.sh'

AFTERWARDS
  su - squeryl                       (or the account you chose)
  cd ~/Squeryl && ./squeryl help     (or the folder you chose)

More: https://github.com/LocalSEOGuide/squeryl-install
EOF
}

ACCOUNT=${SQUERYL_ACCOUNT:-squeryl}
STARTER=${SQUERYL_STARTER_URL:-https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh}
SUPPORT=support@localseoguide.com
TRAEFIK=traefik:v3.8
TRAEFIK_DIR=/docker/traefik
STAGING=https://acme-staging-v02.api.letsencrypt.org/directory

say()  { printf '%s\n' "$*"; }
fail() { printf '❌ %s\n' "$*" >&2; exit 1; }

# All of it is in functions, called on the last line, so a download that is cut short runs nothing.
main() {
  prepare_only=""
  case "${1:-}" in
    "") ;;
    --prepare-only) prepare_only=1 ;;
    -h | --help | help) show_help; return ;;
    *) fail "server.sh does not understand $1. To see what it can do: sh server.sh --help" ;;
  esac
  [ "$(id -u)" = 0 ] || fail "Run this as root: put sudo before sh at the end of the command."
  case "$ACCOUNT" in
    [!a-z]* | *[!a-z0-9_-]*) fail "$ACCOUNT can't be an account name. Use small letters, digits, - and _, starting with a letter." ;;
  esac
  [ "$ACCOUNT" != root ] || fail "Squeryl should not run as root. Choose another account name."
  id=""; [ ! -r /etc/os-release ] || id=$(. /etc/os-release && printf '%s' "${ID:-}")
  [ "$id" = ubuntu ] || fail "This sets up a server running Ubuntu. On another Linux, install Docker yourself, then use install.sh."

  need_docker
  need_traefik
  if [ -n "$prepare_only" ]; then say "✅ This server is ready: Docker, and Traefik for its web addresses."; return; fi
  install_squeryl
}

need_docker() {
  if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1 </dev/null; then
    say "▶ Installing Docker. This can take a few minutes…"
    # A new server may still be installing its own updates, so wait for those rather than fail.
    log=$(mktemp)
    { apt-get -o DPkg::Lock::Timeout=600 update &&
      DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=600 install -y docker.io docker-compose-v2 curl ca-certificates
    } > "$log" 2>&1 </dev/null || { tail -n 20 "$log" >&2; fail "Docker could not be installed. The lines above say why."; }
    rm -f "$log"
  fi
  docker info >/dev/null 2>&1 </dev/null && return
  systemctl enable --now docker >/dev/null 2>&1 </dev/null || true
  tries=0
  until docker info >/dev/null 2>&1 </dev/null; do
    tries=$((tries + 1))
    [ "$tries" -le 30 ] || fail "Docker is installed but did not start. To see why: journalctl -u docker"
    sleep 2
  done
}

# --- the one Traefik ------------------------------------------------------------------------------------------------------
# What every program here can count on: entry points web (80, sent on to https) and websecure (443), a certificate resolver
# called letsencrypt, and nothing served unless a container asks for it with the label traefik.enable=true.

need_traefik() {
  if in_use 443 || in_use 80; then
    traefik_works 5 || fail "Something on this server already holds port 80 or 443, and it is not a Traefik that Squeryl can use.
   If it is a web server or proxy you want to keep, install Squeryl with install.sh and put it behind that: Squeryl's README
   says how, under \"Behind your own proxy\". If it is the Traefik a hosting provider put here, it may be too old for this Docker.
   To let this script put a new one in its place, run these two, then this again:
     docker rm -f \$(docker ps -q --filter name=traefik)
     mv $TRAEFIK_DIR $TRAEFIK_DIR.old"
    set_staging
    return
  fi
  say "▶ Starting Traefik, which looks after this server's web addresses and certificates"
  mkdir -p "$TRAEFIK_DIR"
  [ -f "$TRAEFIK_DIR/docker-compose.yml" ] || traefik_file > "$TRAEFIK_DIR/docker-compose.yml"
  [ -f "$TRAEFIK_DIR/.env" ] || : > "$TRAEFIK_DIR/.env"
  set_staging
  traefik_up
  traefik_works 30 || fail "Traefik did not start as it should. To see why: docker logs traefik"
}

traefik_up() {
  (cd "$TRAEFIK_DIR" && docker compose up -d --quiet-pull) >/dev/null 2>&1 </dev/null ||
    (cd "$TRAEFIK_DIR" && docker compose up -d) </dev/null || fail "Traefik could not be started. The lines above say why."
}

set_staging() {   # test certificates and real ones are kept apart, so changing over asks for new ones
  case "${SQUERYL_STAGING:-}" in
    "") return ;;
    0) server=""; store="" ;;
    *) server=$STAGING; store=acme-staging ;;
  esac
  grep -q TRAEFIK_ACME_SERVER "$TRAEFIK_DIR/docker-compose.yml" 2>/dev/null ||
    fail "The Traefik on this server was not made by this script, so SQUERYL_STAGING can't change which certificates it gets."
  before=$(cat "$TRAEFIK_DIR/.env" 2>/dev/null || true)
  after=$(printf '%s\n' "$before" | grep -v -e '^TRAEFIK_ACME_SERVER=' -e '^TRAEFIK_ACME_STORE=' -e '^$' || true)
  [ -z "$server" ] || after=$(printf '%s\nTRAEFIK_ACME_SERVER=%s\nTRAEFIK_ACME_STORE=%s' "$after" "$server" "$store")
  [ "$before" != "$after" ] || return 0
  printf '%s\n' "$after" | grep -v '^$' > "$TRAEFIK_DIR/.env" || true
  ! in_use 443 || traefik_up
}

in_use() { rc=0; curl -s -o /dev/null --connect-timeout 2 -m 4 "http://127.0.0.1:$1" </dev/null || rc=$?; [ "$rc" != 7 ]; }

traefik_works() {   # traefik_works SECONDS: a container that asks for an address is given it. This finds a Traefik that cannot
  # talk to this server's Docker, which looks healthy and serves nothing.
  word=probe-$(od -An -N6 -tx1 /dev/urandom | tr -d ' \n')
  probe=$(docker run -d --rm --label traefik.enable=true --label "traefik.http.routers.$word.rule=Host(\`$word.invalid\`)" \
    --label "traefik.http.routers.$word.entrypoints=websecure" --label "traefik.http.routers.$word.tls=true" \
    --label "traefik.http.services.$word.loadbalancer.server.port=8080" \
    "$TRAEFIK" --ping=true --entrypoints.traefik.address=:8080 2>/dev/null </dev/null) || return 1
  waited=0 found=1
  while [ "$waited" -lt "$1" ]; do
    if [ "$(curl -sk -m 3 --resolve "$word.invalid:443:127.0.0.1" "https://$word.invalid/ping" </dev/null)" = OK ]; then found=0; break; fi
    sleep 1; waited=$((waited + 1))
  done
  docker rm -f "$probe" >/dev/null 2>&1 </dev/null || true
  return "$found"
}

traefik_file() {
  cat <<TRAEFIK_FILE
# This server's one Traefik, made by Squeryl's server.sh. It serves any container that asks with labels, not only Squeryl:
#   traefik.enable=true
#   traefik.http.routers.NAME.rule=Host(\`app.example.com\`)
#   traefik.http.routers.NAME.entrypoints=websecure
#   traefik.http.routers.NAME.tls.certresolver=letsencrypt
#   traefik.http.services.NAME.loadbalancer.server.port=PORT
# NAME must be different for every program here. To update Traefik: docker compose pull && docker compose up -d
services:
  traefik:
    image: $TRAEFIK
    container_name: traefik
    restart: unless-stopped
    network_mode: host
    command:
      - --api.dashboard=false
      - --api.insecure=false
      - --log.level=WARN
      - --log.nocolor=true
      # A visitor can't imitate a header Traefik sets by writing its name with _ or . in place of -
      - --global.aliasheadersstrategy=delete
      - --providers.docker=true
      - --providers.docker.endpoint=unix:///var/run/host/docker.sock
      - --providers.docker.exposedbydefault=false
      - --entrypoints.web.address=:80
      - --entrypoints.websecure.address=:443
      # The time allowed for a whole upload. Traefik's own 60 seconds cuts off a large one.
      - --entrypoints.websecure.transport.respondingTimeouts.readTimeout=30m
      - --certificatesresolvers.letsencrypt.acme.httpchallenge=true
      - --certificatesresolvers.letsencrypt.acme.httpchallenge.entrypoint=web
      - --certificatesresolvers.letsencrypt.acme.email=\${TRAEFIK_ACME_EMAIL:-}
      - --certificatesresolvers.letsencrypt.acme.caserver=\${TRAEFIK_ACME_SERVER:-https://acme-v02.api.letsencrypt.org/directory}
      - --certificatesresolvers.letsencrypt.acme.storage=/letsencrypt/\${TRAEFIK_ACME_STORE:-acme}.json
      - --entrypoints.web.http.redirections.entrypoint.to=websecure
      - --entrypoints.web.http.redirections.entrypoint.scheme=https
    volumes:
      - traefik-letsencrypt:/letsencrypt
      # The folder, not the socket file: Docker makes a new file when it restarts, and Traefik would keep the old one.
      - /run:/var/run/host:ro

volumes:
  traefik-letsencrypt:
TRAEFIK_FILE
}

# --- Squeryl --------------------------------------------------------------------------------------------------------------

install_squeryl() {
  home=$(getent passwd "$ACCOUNT" | cut -d: -f6 || true)
  folder=${SQUERYL_DIR:-${home:-/home/$ACCOUNT}/Squeryl}
  if [ -n "$home" ] && [ -f "$folder/.env" ]; then
    cd "$home"
    say "✅ Squeryl is already installed on this server, under the account $ACCOUNT."
    as_account sh -c 'cd "$1" && ./squeryl status' sh "$folder" </dev/null || true
    next_time
    return
  fi
  if [ -z "${SQUERYL_LICENSE_KEY_FILE:-}" ] && ! ( : < /dev/tty ) 2>/dev/null; then
    say "✅ This server is ready for Squeryl. To install it, sign in to the server and run the same command again."
    return
  fi

  if [ -z "$home" ]; then
    say "▶ Making the account $ACCOUNT, which runs Squeryl"
    useradd --create-home --shell /bin/bash "$ACCOUNT"
    home=$(getent passwd "$ACCOUNT" | cut -d: -f6)
    folder=${SQUERYL_DIR:-$home/Squeryl}
  fi
  usermod -aG docker "$ACCOUNT"
  if [ -s /root/.ssh/authorized_keys ] && [ ! -e "$home/.ssh/authorized_keys" ]; then
    install -d -m 700 -o "$ACCOUNT" -g "$ACCOUNT" "$home/.ssh"
    install -m 600 -o "$ACCOUNT" -g "$ACCOUNT" /root/.ssh/authorized_keys "$home/.ssh/authorized_keys"
  fi

  cd "$home"
  starter=$(mktemp)
  curl -fsSL "$STARTER" -o "$starter" </dev/null || fail "Could not download Squeryl's installer. If it keeps happening, write to $SUPPORT."
  # Docker knows each installation by a project name. The account's name serves, so two accounts never share one.
  as_account env SQUERYL_SERVER=1 SQUERYL_PROJECT="${SQUERYL_PROJECT:-$ACCOUNT}" sh < "$starter"
  rm -f "$starter"
  next_time
}

as_account() { runuser -u "$ACCOUNT" -- env HOME="$home" USER="$ACCOUNT" LOGNAME="$ACCOUNT" "$@"; }

next_time() {
  say ""
  say "To look after Squeryl later, sign in to this server and run these two first:"
  say "  su - $ACCOUNT"
  say "  cd $folder"
}

main "$@"
