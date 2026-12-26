#!/bin/sh
# Prepares an Ubuntu server for Squeryl, then installs Squeryl on it. Run it as root. It is safe to run again: it adds what
# is missing, changes what you ask for that differs, and leaves the rest alone.
#
#   curl -fsSL <address of this file> | sh
#
# 1. The server: Docker if there is none, and one Traefik for the whole server. Traefik holds ports 80 and 443, gets every
#    https certificate, and passes each web address to the program it belongs to, so a server can run several Squeryls, and
#    other programs beside them. One already here is used, not replaced.
# 2. Squeryl: an account to run it under (your SSH keys work for it too), then install.sh there, which asks for your license
#    key. On a Hostinger server its web address is a name Hostinger already gives the server. On another it asks for one.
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
address. Then it makes an account for Squeryl and installs it there.

Before you start, have your license key ready. If your provider has a firewall switched on, let ports 80 and 443 in.

THE WEB ADDRESS
  On a Hostinger server you need no domain. Squeryl uses the name Hostinger already gives the server, with its own in
  front, such as squeryl.srvNNNNNNN.hstgr.cloud.

  To use a domain of your own, there or on any other server, first point it at the server with a DNS A record. Then set
  SQUERYL_ADDRESS, or change to it later with ./squeryl address.

RUNNING IT AGAIN
  It is safe at any time. It adds what is missing, and a SQUERYL_ADDRESS or --version that differs from what is there
  is changed to match, with a backup before a new version. What you don't name stays as it is, and so do your data
  and your license key.

HOW TO RUN IT
  Signed in to the server as root:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh | sh

  Or download server.sh, read it, and run:  sh server.sh

OPTIONS
  --version=VERSION         Install this version, such as 1.2.3. On a Squeryl already here, the newer version to update it to.
  --version=ADDRESS         The same, with the version that the Squeryl at this web address runs. Start it with https://
                            Without --version, a new Squeryl gets the current release, and one already here stays as it is.
                            Until the first release there is none to get, so a new one needs --version.
  --prepare-only            Set up Docker and Traefik, then stop. It also stops there when nobody is present to answer, as in
                            a hosting provider's post-install script.
  --status                  Show what is on this server: Docker, Traefik and every Squeryl. It changes nothing.
  --dry-run                 Show what this command would do, with the settings you give it, and change nothing. It fails if
                            the real one would refuse.
  -h, --help                Show this help.

SETTINGS
  Put any of these before sh. All are optional.

  SQUERYL_ACCOUNT           The account that runs Squeryl, new or already there. Usually squeryl.
                            [Default: squeryl]
  SQUERYL_ADDRESS           Its web address, such as squeryl.example.com. On a Squeryl already here, its new address.
                            [Default: on a Hostinger server, the ready-made one above. On any other, none, so it asks you]
  SQUERYL_DIR               The folder Squeryl goes in. Usually Squeryl, in the account's home folder.
                            [Default: Squeryl, in the account's home folder, such as /home/squeryl/Squeryl]
  SQUERYL_PROJECT           Its name in Docker. Usually the account's name. A second Squeryl under the same account needs
                            another name and another folder. Small letters, digits, - and _.
                            [Default: the account's name]
  SQUERYL_VERSION           The version, by its name only. --version overrides it, and takes an address too.
                            [Default: the current release. A Squeryl already here stays on its version]
  SQUERYL_LICENSE_KEY_FILE  A file holding your license key, instead of being asked for it. It can be root's alone.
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
  What is on this server:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh | sh -s -- --status

  What an update would do, without doing it:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh |
      sh -s -- --version=1.2.3 --dry-run

  The version another Squeryl runs:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh |
      sh -s -- --version=https://squeryl.example.com

  At an address of your own:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh |
      SQUERYL_ADDRESS=squeryl.example.com sh

  Only prepare the server:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh |
      sh -s -- --prepare-only

  A second Squeryl, under an account of its own:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh |
      SQUERYL_ACCOUNT=squeryl2 sh

  A second Squeryl, under the same account, in another folder:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh |
      SQUERYL_DIR=/home/squeryl/squeryl-2 SQUERYL_PROJECT=squeryl-2 sh

  From your own computer, with copies of server.sh and install.sh in /srv/squeryl on the server, and every choice made:
    ssh -t root@server.example.com 'cd /srv/squeryl && SQUERYL_ACCOUNT=squeryl SQUERYL_DIR=/home/squeryl/squeryl-2 SQUERYL_PROJECT=squeryl-2 SQUERYL_ADDRESS=squeryl-2.example.com SQUERYL_STARTER_URL=file:///srv/squeryl/install.sh sh server.sh --version=1.2.3'

AFTERWARDS
  su - squeryl                       (or the account you chose)
  cd ~/Squeryl && ./squeryl help     (or the folder you chose)

More: https://github.com/LocalSEOGuide/squeryl-install
EOF
}

ACCOUNT=${SQUERYL_ACCOUNT:-squeryl}
STARTER=${SQUERYL_STARTER_URL:-https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh}
FINDER=https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/getVersionId.sh   # looks a version up
SUPPORT=support@localseoguide.com
TRAEFIK=traefik:v3.8
TRAEFIK_DIR=/docker/traefik
STAGING=https://acme-staging-v02.api.letsencrypt.org/directory

say()  { printf '%s\n' "$*"; }
fail() { printf '❌ %s\n' "$*" >&2; exit 1; }
# With --dry-run, each step says what it would do in place of doing it.
dry()  { [ -n "$dry_run" ]; }
plan() { printf '%-9s %s\n' "$1" "$2"; }

# All of it is in functions, called on the last line, so a download that is cut short runs nothing.
main() {
  prepare_only="" dry_run="" status="" wanted=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --version=?*) wanted=${1#--version=} ;;
      --version | --version=)
        case "$1${2:-}" in --version | --version-* | --version=*)
          fail "Say which version: --version=1.2.3, or --version=https://squeryl.example.com for the one that Squeryl runs." ;;
        esac
        wanted=$2; shift ;;
      --prepare-only) prepare_only=1 ;;
      --dry-run) dry_run=1 ;;
      --status) status=1 ;;
      -h | --help | help) show_help; return ;;
      *) fail "server.sh does not understand $1. To see what it can do: sh server.sh --help" ;;
    esac
    shift
  done
  [ "$(id -u)" = 0 ] || fail "Run this as root: put sudo before sh at the end of the command."
  if [ -n "$status" ]; then show_status; return; fi
  case "$ACCOUNT" in
    [!a-z]* | *[!a-z0-9_-]*) fail "$ACCOUNT can't be an account name. Use small letters, digits, - and _, starting with a letter." ;;
  esac
  [ "$ACCOUNT" != root ] || fail "Squeryl should not run as root. Choose another account name."
  id=""; [ ! -r /etc/os-release ] || id=$(. /etc/os-release && printf '%s' "${ID:-}")
  [ "$id" = ubuntu ] || fail "This sets up a server running Ubuntu. On another Linux, install Docker yourself, then use install.sh."

  [ -n "$prepare_only" ] || choose_version   # first, so that with no version to install it stops before anything is changed
  need_docker
  need_traefik
  if [ -z "$prepare_only" ]; then install_squeryl
  elif ! dry; then say "✅ This server is ready: Docker, and Traefik for its web addresses."
  fi
  ! dry || { say ""; say "Nothing was changed."; }
}

docker_installed() { command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1 </dev/null; }
docker_up() { docker info >/dev/null 2>&1 </dev/null; }
docker_version() { docker version --format '{{.Server.Version}}' 2>/dev/null </dev/null; }

need_docker() {
  if docker_installed && docker_up; then
    if dry; then plan Docker "already here, nothing to do"; else say "✅ Docker is already here"; fi
    return
  fi
  if ! docker_installed; then
    if dry; then plan Docker "would be installed, from Ubuntu's own packages"; return; fi
    say "▶ Installing Docker. This can take a few minutes…"
    # A new server may still be installing its own updates, so wait for those rather than fail.
    log=$(mktemp)
    { apt-get -o DPkg::Lock::Timeout=600 update &&
      DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=600 install -y docker.io docker-compose-v2 curl ca-certificates
    } > "$log" 2>&1 </dev/null || { tail -n 20 "$log" >&2; fail "Docker could not be installed. The lines above say why."; }
    rm -f "$log"
  fi
  if dry; then plan Docker "here but not running, so it would be started"; return; fi
  systemctl enable --now docker >/dev/null 2>&1 </dev/null || true
  tries=0
  until docker_up; do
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
    # A dry run can only look for one: proving that it works takes a test container.
    if dry; then [ -n "$(traefik_running)" ]; else traefik_works 5; fi || fail "Something on this server already holds port 80 or 443, and it is not a Traefik that Squeryl can use.
   If it is a web server or proxy you want to keep, install Squeryl with install.sh and put it behind that: Squeryl's README
   says how, under \"Behind your own proxy\". If it is the Traefik a hosting provider put here, it may be too old for this Docker.
   To let this script put a new one in its place, run these two, then this again:
     docker rm -f \$(docker ps -q --filter name=traefik)
     mv $TRAEFIK_DIR $TRAEFIK_DIR.old"
    if ! dry; then say "✅ Traefik is already here"
    elif [ "$(traefik_settings)" = older ]; then plan Traefik "would get newer settings. Every web address here would pause for a few seconds"
    else plan Traefik "already here, nothing to do"
    fi
    keep_traefik_current
    set_staging
    return
  fi
  if dry; then plan Traefik "would be started, to look after this server's web addresses and certificates"; set_staging; return; fi
  say "▶ Starting Traefik, which looks after this server's web addresses and certificates"
  mkdir -p "$TRAEFIK_DIR"
  [ -f "$TRAEFIK_DIR/docker-compose.yml" ] || { traefik_file > "$TRAEFIK_DIR/docker-compose.yml"; remember_traefik; }
  [ -f "$TRAEFIK_DIR/.env" ] || : > "$TRAEFIK_DIR/.env"
  set_staging
  traefik_up
  traefik_works 30 || fail "Traefik did not start as it should. To see why: docker logs traefik"
}

traefik_running() {   # the image of the Traefik on this server, or nothing
  docker ps --format '{{.Image}}' 2>/dev/null </dev/null | grep -E '(^|/)traefik(:|@|$)' | head -n 1 || true
}

traefik_up() {
  (cd "$TRAEFIK_DIR" && docker compose up -d --quiet-pull) >/dev/null 2>&1 </dev/null ||
    (cd "$TRAEFIK_DIR" && docker compose up -d) </dev/null || fail "Traefik could not be started. The lines above say why."
}

# What this script last wrote is remembered by its fingerprint, so a file changed by hand is never written over.
fingerprint() { sha256sum | cut -d ' ' -f 1; }
remember_traefik() { fingerprint < "$TRAEFIK_DIR/docker-compose.yml" > "$TRAEFIK_DIR/.written-by-server.sh"; }

traefik_settings() {   # whose settings it runs on: current or older (this script wrote them), edited, or other
  file=$TRAEFIK_DIR/docker-compose.yml
  grep -q "made by Squeryl's server.sh" "$file" 2>/dev/null || { printf other; return; }
  now=$(fingerprint < "$file")
  if [ "$now" = "$(traefik_file | fingerprint)" ]; then printf current
  elif [ "$now" = "$(cat "$TRAEFIK_DIR/.written-by-server.sh" 2>/dev/null)" ]; then printf older
  else printf edited
  fi
}

keep_traefik_current() {   # a newer server.sh may write other settings than the one that made this Traefik
  ! dry || return 0
  file=$TRAEFIK_DIR/docker-compose.yml
  case "$(traefik_settings)" in
    current) remember_traefik; return ;;
    edited) say "   Its settings in $file are not the ones this script writes, so they are left as they are."; return ;;
    other) return ;;
  esac
  say "▶ Updating Traefik's settings. Every web address on this server pauses for a few seconds"
  cp "$file" "$file.before"
  traefik_file > "$file"
  if ! (traefik_up) || ! traefik_works 30; then
    mv "$file.before" "$file"
    traefik_up
    fail "Traefik did not work with its new settings, so the old ones were put back. Please tell $SUPPORT."
  fi
  rm -f "$file.before"
  remember_traefik
}

set_staging() {   # test certificates and real ones are kept apart, so changing over asks for new ones
  case "${SQUERYL_STAGING:-}" in
    "") return ;;
    0) server=""; store="" ;;
    *) server=$STAGING; store=acme-staging ;;
  esac
  if dry && [ ! -f "$TRAEFIK_DIR/docker-compose.yml" ]; then plan "" "with $([ -n "$server" ] && printf test || printf real) certificates"; return; fi
  grep -q TRAEFIK_ACME_SERVER "$TRAEFIK_DIR/docker-compose.yml" 2>/dev/null ||
    fail "The Traefik on this server was not made by this script, so SQUERYL_STAGING can't change which certificates it gets."
  before=$(cat "$TRAEFIK_DIR/.env" 2>/dev/null || true)
  after=$(printf '%s\n' "$before" | grep -v -e '^TRAEFIK_ACME_SERVER=' -e '^TRAEFIK_ACME_STORE=' -e '^$' || true)
  [ -z "$server" ] || after=$(printf '%s\nTRAEFIK_ACME_SERVER=%s\nTRAEFIK_ACME_STORE=%s' "$after" "$server" "$store")
  [ "$before" != "$after" ] || return 0
  if dry; then plan "" "would change every address on this server to $([ -n "$server" ] && printf test || printf real) certificates"; return; fi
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

look_up() {   # look_up --latest | --url=ADDRESS: the version getVersionId.sh prints for that, or why there is none
  finder=$(curl -fsSL -m 15 "$FINDER" 2>/dev/null </dev/null) ||
    { say "Could not look up which version to install. Check that this server is online and try again."; return 1; }
  found=$(printf '%s\n' "$finder" | sh -s -- "$1" 2>&1) || { printf '%s\n' "$found" | sed -n 's/^❌ //p'; return 1; }
  printf '%s\n' "$found" | tail -n 1   # the last line, because sh itself may have warned about something first
}

choose_version() {   # what --version names, which overrides SQUERYL_VERSION: a version as it is, or the one the Squeryl at an address runs
  case "$wanted" in
    */* | *:*)   # a web address: no version has either in its name
      SQUERYL_VERSION=$(look_up "--url=$wanted") || fail "$SQUERYL_VERSION"
      say "▶ The Squeryl at $wanted runs $SQUERYL_VERSION" ;;
    ?*) SQUERYL_VERSION=$wanted ;;
  esac
  if [ -n "${SQUERYL_VERSION:-}" ]; then export SQUERYL_VERSION; return; fi

  # None named. One already here stays on its own, and with nobody here to type a key none is installed. A new one gets the current
  # release from install.sh, so without a release there is nothing to install, and the server is left as it is.
  if already_here || nobody_here; then return; fi
  release=$(look_up --latest) && return
  case "$release" in *"released yet"*) ;; *) return ;; esac   # not known: install.sh has the last word
  case "$0" in
    *server.sh) again="sh $0" ;;
    *) again="curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh | sh -s --" ;;   # piped into sh
  esac
  fail "No version of Squeryl has been released yet, so say which one to use, with --version. Nothing was changed.

   A version you were given, in place of VERSION:
     $again --version=VERSION

   Or the version another Squeryl runs, with its web address in place of this one:
     $again --version=https://squeryl.example.com

   Everything this can do, with examples:
     $again --help"
}

already_here() {   # is the Squeryl that is meant on this server? Its account's $home and its $folder, either way
  home=$(getent passwd "$ACCOUNT" | cut -d: -f6 || true)
  folder=${SQUERYL_DIR:-${home:-/home/$ACCOUNT}/Squeryl}
  [ -n "$home" ] && [ -f "$folder/.env" ]
}

nobody_here() { [ -z "${SQUERYL_LICENSE_KEY_FILE:-}" ] && ! ( : < /dev/tty ) 2>/dev/null; }   # to type the license key

install_squeryl() {
  if already_here; then
    if dry; then match_settings; return; fi
    cd "$home"
    say "✅ Squeryl $(setting PS_IMAGE_TAG) is already here, in $folder"
    match_settings
    said=$(squeryl status) || true
    say "$said"
    # Someone who never finished setup needs the link itself, not a command to type on the server.
    case "$said" in *"./squeryl setup-link"*) say ""; squeryl setup-link || true ;; esac
    next_time
    address_works
    return
  fi
  if nobody_here; then
    if dry; then plan Squeryl "would not be installed, because nobody is here to type the license key"; return; fi
    say "✅ This server is ready for Squeryl. To install it, sign in to the server and run the same command again."
    return
  fi

  project=${SQUERYL_PROJECT:-$ACCOUNT}
  address=${SQUERYL_ADDRESS:-} ready_made=""
  if [ -z "$address" ]; then
    address=$(ready_made_name "$project")
    [ -z "$address" ] || ready_made=1
  fi
  starter=$(mktemp) copy=""
  trap 'rm -f "$starter" ${copy:+"$copy"}' EXIT   # also when the install stops halfway
  if dry; then plan_install; rm -f "$starter"; return; fi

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
  [ -z "$ready_made" ] || say "▶ Its web address will be https://$address, from the name Hostinger gives this server"
  get_starter
  # Docker knows each installation by a project name. The account's name serves, so two accounts never share one.
  key=${SQUERYL_LICENSE_KEY_FILE:-}
  if [ -n "$key" ]; then   # the account may be a minute old, so it can't have been given the file: it gets a copy for this one install
    [ -r "$key" ] || fail "Cannot read $key."
    copy=$(mktemp)
    cat "$key" > "$copy"; chown "$ACCOUNT" "$copy"
    key=$copy
  fi
  as_account env SQUERYL_SERVER=1 SQUERYL_PROJECT="$project" SQUERYL_ADDRESS="$address" SQUERYL_LICENSE_KEY_FILE="$key" sh < "$starter"
  rm -f "$starter"
  next_time
  [ -z "$ready_made" ] || say "To use a domain of your own instead, point it at this server, then: ./squeryl address https://squeryl.example.com"
  address_works "$address"
}

address_works() {   # address_works [WANTED]: the last thing said, because an address without its certificate is easily missed above
  # A Squeryl behind a proxy of its owner's, or with no address, has nothing to check here.
  if [ "$(setting PS_TRAEFIK)" = true ]; then
    ! squeryl address >/dev/null 2>&1 || return 0
    wanted=$(plain "$(setting PS_PUBLIC_URL)")
  else
    wanted=$(plain "${1:-}")
    [ -n "$wanted" ] && [ -z "$(setting PS_PUBLIC_URL)" ] || return 0
  fi
  say ""
  fail "Squeryl is installed, but https://$wanted does not work yet. The lines above say why.
   Wait a few minutes, then run the same command again. It keeps everything, and only tries the address again."
}

get_starter() {
  curl -fsSL "$STARTER" -o "$starter" </dev/null || fail "Could not download Squeryl's installer. If it keeps happening, write to $SUPPORT."
}

plan_install() {   # --dry-run, with no Squeryl here yet
  if [ -n "$home" ]; then plan Account "$ACCOUNT is already here"; else plan Account "$ACCOUNT would be made, to run Squeryl"; fi
  if docker_installed && docker_up; then   # the starter knows what it would refuse
    get_starter
    SQUERYL_SERVER=1 SQUERYL_DIR="$folder" SQUERYL_PROJECT="$project" sh "$starter" --dry-run </dev/null || { rm -f "$starter"; exit 1; }
  else
    plan Squeryl "would be installed in $folder, as $project"
  fi
  if [ -z "$address" ]; then plan Address "it would ask for one"; return; fi
  plan Address "would be https://$(plain "$address")${ready_made:+, from the name Hostinger gives this server}"
  where_it_leads "$(plain "$address")"
}

where_it_leads() {   # for --dry-run: the real one proves this through Traefik, which takes a test container
  ip=$(this_server)
  leads=$(getent ahostsv4 "$1" | awk 'NR == 1 {print $1}')
  if [ -z "$leads" ]; then plan "" "but it leads nowhere yet: it needs a DNS A record for $ip"
  elif [ "$leads" != "$ip" ]; then plan "" "but it leads to $leads, and this server is $ip. Unless that is a proxy of yours, change it first"
  fi
  plan "" "Its https certificate can't be known until a real run asks for it"
}

this_server() { ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -n 1; }
plain() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed 's,^https://,,; s,/$,,'; }   # an address as people type it, to its name

ready_made_name() {   # ready_made_name PROJECT: a web address that needs no domain, or nothing. Hostinger names every server, and
  # any name in front of that one leads to the server too. Another provider's server has no such name, so it is asked for.
  ip=$(this_server)
  [ -n "$ip" ] || return 0
  server=$(getent hosts "$ip" | awk 'NR == 1 {print $2}')
  case "$server" in *.hstgr.cloud) ;; *) return 0 ;; esac
  name=$(printf '%s' "$1" | tr '_' '-' | sed 's/-*$//').$server
  [ "$(getent ahostsv4 "$name" | awk 'NR == 1 {print $1}')" = "$ip" ] || return 0
  printf '%s' "$name"
}

match_settings() {   # a Squeryl already here: only what this run names, and differs, is changed
  dry || usermod -aG docker "$ACCOUNT"
  version=$(setting PS_IMAGE_TAG) old=$(setting PS_PUBLIC_URL)
  new=${SQUERYL_VERSION:-$version}
  if [ "$new" != "$version" ]; then
    # Someone may run the command they first installed with, long after an update. An older version can't read newer data.
    ! older "$new" "$version" || fail "Squeryl $new is older than $version, which is here now, so nothing was changed.
   To go back to the version before the last update: su - $ACCOUNT, then: cd $folder && ./squeryl rollback"
  fi
  address=$(plain "${SQUERYL_ADDRESS:-}")
  # One that never had an address gets the ready-made one, as a new one would. After ./squeryl address --clear the setting is
  # there but empty: someone took the address away, so it stays away.
  if [ -z "$address" ] && ! grep -q '^PS_PUBLIC_URL=' "$folder/.env"; then address=$(ready_made_name "$(setting COMPOSE_PROJECT_NAME)"); fi
  [ -z "$address" ] || [ "https://$address" != "$old" ] || address=""

  # An address whose certificate never came: running this again is how to ask for it again, so that is not "nothing to do".
  again=""
  if [ -z "$address" ] && [ -n "$old" ] && [ "$(setting PS_TRAEFIK)" = true ] && ! squeryl address >/dev/null 2>&1; then again=1; fi

  if [ "$new" != "$version" ] || [ -n "$address" ]; then
    [ -n "$(docker ps -q --filter "label=com.docker.compose.project=$(setting COMPOSE_PROJECT_NAME)" --filter label=com.docker.compose.service=web </dev/null)" ] ||
      fail "Squeryl is not running, so nothing was changed. Start it first: su - $ACCOUNT, then: cd $folder && ./squeryl start"
  fi

  if dry; then
    if [ "$new" = "$version" ]; then plan Squeryl "$version is already here, in $folder, nothing to do"
    else plan Squeryl "would update from $version to $new, with a backup first, in $folder"
    fi
    if [ -n "$address" ]; then plan Address "would change from ${old:-none} to https://$address"; where_it_leads "$address"
    elif [ -n "$again" ]; then plan Address "$old does not work yet, so it would be tried again"
    elif [ -n "$old" ]; then plan Address "$old, nothing to do"
    else plan Address "none, nothing to do"
    fi
    return
  fi
  [ "$new" = "$version" ] || squeryl update "$new"
  if [ -n "$address" ]; then squeryl address "https://$address" || [ "$(setting PS_PUBLIC_URL)" = "https://$address" ]
  elif [ -n "$again" ]; then
    say "▶ $old does not work yet. Trying again"
    squeryl address "$old" || true   # address_works has the last word
  elif [ -z "$old" ]; then say "   It has no web address. To give it one, run this again with SQUERYL_ADDRESS=squeryl.example.com before sh."
  fi
}

older() {   # older ONE TWO: was version ONE made before TWO? Yes only when both are on this server to compare
  one=$(made "$1") two=$(made "$2")
  [ -n "$one" ] && [ -n "$two" ] && [ "$one" != "$two" ] && [ "$(printf '%s\n%s\n' "$one" "$two" | sort | head -n 1)" = "$one" ]
}
made() { docker image inspect --format '{{.Created}}' "ghcr.io/localseoguide/squeryl-tracker:$1" 2>/dev/null </dev/null || true; }

setting() { sed -n "s/^$1=//p" "$folder/.env" | head -n 1; }
squeryl() { as_account sh -c 'cd "$1" && shift && exec ./squeryl "$@"' sh "$folder" "$@" </dev/null; }

as_account() { runuser -u "$ACCOUNT" -- env HOME="$home" USER="$ACCOUNT" LOGNAME="$ACCOUNT" "$@"; }

next_time() {
  say ""
  say "To look after Squeryl later, sign in to this server and run these two first:"
  say "  su - $ACCOUNT"
  say "  cd $folder"
}

# --- what is here ---------------------------------------------------------------------------------------------------------

show_status() {   # it only looks: no container is started, and nothing is written
  if ! docker_installed; then plan Docker "not installed, so there is no Squeryl here"; return; fi
  if ! docker_up; then plan Docker "installed, but not running, so what is here can't be listed"; return; fi
  plan Docker "$(docker_version), running"
  traefik=$(traefik_running)
  if [ -n "$traefik" ]; then
    case "$(traefik_settings)" in
      current) whose="with this script's settings" ;;
      older) whose="with settings from an earlier server.sh, which the next run brings up to date" ;;
      edited) whose="with settings changed by hand in $TRAEFIK_DIR" ;;
      *) whose="not set up by this script" ;;
    esac
    plan Traefik "${traefik##*:}, running, $whose"
  elif in_use 443 || in_use 80; then plan Traefik "not here, and something else holds port 80 or 443"
  else plan Traefik "not running"
  fi

  rows=$(installations)
  if [ -z "$rows" ]; then plan Squeryl "none here"; return; fi
  plan Squeryl "$(printf '%s\n' "$rows" | wc -l | tr -d ' ') here"
  say ""
  printf 'SQUERYL_ACCOUNT|SQUERYL_PROJECT|SQUERYL_VERSION|SQUERYL_ADDRESS|SQUERYL_DIR\n%s\n' "$rows" | cut -d '|' -f 1-5 | columns
  printf '%s\n' "$rows" | awk -F '|' '$6 != "running" {if (!n++) print ""; print "  " $2 " is not running."}'
  say ""
  say "For more info:"
  say ""
  printf '%s\n' "$rows" | awk -F '|' '{print "cd " $5 "|&& ./squeryl status"}' | columns 1
}

installations() {   # one line for each Squeryl here: account|project|version|address|folder|state
  docker ps -a --filter label=com.docker.compose.service=web --format \
    '{{.Label "com.docker.compose.project"}}|{{.Label "com.docker.compose.project.working_dir"}}|{{.State}}|{{.Image}}' </dev/null |
    sort -t '|' -k 1,1 | while IFS='|' read -r project folder state image; do
      case "$image" in */squeryl-tracker:*) ;; *) [ -f "$folder/squeryl" ] || continue ;; esac
      [ -f "$folder/.env" ] || continue
      address=$(setting PS_PUBLIC_URL)
      printf '%s|%s|%s|%s|%s|%s\n' "$(stat -c %U "$folder")" "$project" "$(setting PS_IMAGE_TAG)" "${address:-none}" "$folder" "$state"
    done
}

columns() {   # columns [GAP]: lines divided by |, lined up
  awk -F '|' -v gap="${1:-2}" '{for (i = 1; i <= NF; i++) {cell[NR, i] = $i; if (length($i) > wide[i]) wide[i] = length($i)}; cells = NF}
    END {for (n = 1; n <= NR; n++) {line = " "; for (i = 1; i <= cells; i++) line = line sprintf("%*s%-*s", i == 1 ? 1 : gap, "", i == cells ? 0 : wide[i], cell[n, i]); print line}}'
}

main "$@"; exit   # on one line: sh reads a script as it runs, so nothing after this is ever read, even if the file changes
