#!/bin/sh
# Installs Squeryl on this computer, a Mac or Linux. It needs only Docker (Docker Desktop on a Mac) and your license key,
# and it is short on purpose, so you can read it.
#
# What it does: looks up the current release, unless you name a version, checks Docker is installed, running and usable, asks for your
# license key, checks that key with Squeryl's license service, makes a folder (~/Squeryl, or SQUERYL_DIR), downloads the Squeryl image,
# copies the real installer out of that image, and runs it. Nothing is installed outside that folder and Docker. Your key is kept in that
# folder and goes nowhere else.
#
#   curl -fsSL <address of this file> | sh
#
# The help below lists its settings, with examples: curl … | sh -s -- --help, or sh install.sh --help
set -eu

show_help() {
  cat <<'EOF'
Installs Squeryl on this computer, a Mac or Linux.

It needs Docker (Docker Desktop on a Mac) and your license key. Run it as yourself, not as root.
For a server, with a web address of its own, use server.sh instead: sh server.sh --help

HOW TO RUN IT
  curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh | sh

  Or download install.sh, read it, and run:  sh install.sh

  It installs the current release, unless you name another version.

OPTIONS
  --version=VERSION         Install this version, such as 1.2.3.
  --version=ADDRESS         Install the version that the Squeryl at this web address runs. Start it with https://
  --status                  Show what is on this computer: Docker and every Squeryl. It changes nothing.
  --dry-run                 Show what this command would do, with the settings you give it, and change nothing. It fails if
                            the real one would refuse.
  -h, --help                Show this help.

SETTINGS
  Put any of these before sh. All are optional.

  SQUERYL_DIR               The folder Squeryl goes in. Usually Squeryl, in your home folder.
                            [Default: $HOME/Squeryl]
  SQUERYL_PROJECT           Its name in Docker. Usually squeryl. A second Squeryl needs another name and another folder.
                            Small letters, digits, - and _.
                            [Default: squeryl]
  SQUERYL_VERSION           The version to install, by its name only. --version overrides it, and takes an address too.
                            [Default: the current release]
  SQUERYL_LICENSE_KEY_FILE  A file holding your license key, instead of being asked for it.
                            [Default: none, so it asks you]

  For testing Squeryl itself:
  SQUERYL_IMAGE_SOURCE      Where Squeryl's image is downloaded from.
                            [Default: ghcr.io/squeryl-ai/squeryl-tracker]
  SQUERYL_LICENSE_SERVICE   The license service to use.
                            [Default: https://license.squeryl-ai.cloud/squeryl]

EXAMPLES
  What is on this computer:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh | sh -s -- --status

  A version you were given:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh | sh -s -- --version=1.2.3

  The version another Squeryl runs:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh |
      sh -s -- --version=https://squeryl.example.com

  What an install would do, without doing it:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh | sh -s -- --dry-run

  In a folder of your choice:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh |
      SQUERYL_DIR="$HOME/Documents/Squeryl" sh

  A second Squeryl on the same computer:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh |
      SQUERYL_DIR="$HOME/Squeryl-2" SQUERYL_PROJECT=squeryl-2 sh

  With every choice made, from a copy you downloaded:
    SQUERYL_DIR="$HOME/Squeryl-2" SQUERYL_PROJECT=squeryl-2 \
      SQUERYL_LICENSE_KEY_FILE="$HOME/squeryl-key.txt" sh install.sh --version=1.2.3

AFTERWARDS
  cd ~/Squeryl && ./squeryl help     (or the folder you chose)

More: https://github.com/LocalSEOGuide/squeryl-install
EOF
}

say()  { printf '%s\n' "$*"; }
fail() { printf '❌ %s\n' "$*" >&2; exit 1; }

dry_run="" status="" wanted=""
while [ $# -gt 0 ]; do
  case "$1" in
    --version=?*) wanted=${1#--version=} ;;
    --version | --version=)
      case "$1${2:-}" in --version | --version-* | --version=*)
        fail "Say which version: --version=1.2.3, or --version=https://squeryl.example.com for the one that Squeryl runs." ;;
      esac
      wanted=$2; shift ;;
    --status) status=1 ;;
    --dry-run) dry_run=1 ;;
    -h | --help | help) show_help; exit 0 ;;
    *) fail "install.sh does not understand $1. To see what it can do: sh install.sh --help" ;;
  esac
  shift
done

RELEASE=""   # the current release, such as 0.1.0: set here each time one is published. Empty means none yet.
FINDER=https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/getVersionId.sh   # looks a version up
DIR=${SQUERYL_DIR:-$HOME/Squeryl}
SOURCE=${SQUERYL_IMAGE_SOURCE:-ghcr.io/squeryl-ai/squeryl-tracker}   # where it downloads from
SERVICE=${SQUERYL_LICENSE_SERVICE:-https://license.squeryl-ai.cloud/squeryl}
SUPPORT=support@localseoguide.com
PROJECT=${SQUERYL_PROJECT:-squeryl}
# A login that is not a terminal's may not have Docker Desktop's folders on its PATH.
PATH="$PATH:/usr/local/bin:/opt/homebrew/bin:/Applications/Docker.app/Contents/Resources/bin"

field() { printf '%s' "$1" | sed -n "s/.*\"$2\": *\"\([^\"]*\)\".*/\1/p" | head -n 1; }
registry_of() {   # the name a Docker login file uses for the registry in this image address
  first=${1%%/*}
  case "$first" in
    docker.io | index.docker.io) printf 'https://index.docker.io/v1/' ;;
    *.* | *:* | localhost) printf '%s' "$first" ;;
    *) printf 'https://index.docker.io/v1/' ;;   # no registry named: Docker Hub
  esac
}

plan() { printf '%-9s %s\n' "$1" "$2"; }   # a line of --status or --dry-run

columns() {   # columns [GAP]: lines divided by |, lined up
  awk -F '|' -v gap="${1:-2}" '{for (i = 1; i <= NF; i++) {cell[NR, i] = $i; if (length($i) > wide[i]) wide[i] = length($i)}; cells = NF}
    END {for (n = 1; n <= NR; n++) {line = " "; for (i = 1; i <= cells; i++) line = line sprintf("%*s%-*s", i == 1 ? 1 : gap, "", i == cells ? 0 : wide[i], cell[n, i]); print line}}'
}

installations() {   # one line for each Squeryl on this computer: project|version|address|folder|state
  docker ps -a --filter label=com.docker.compose.service=web --format \
    '{{.Label "com.docker.compose.project"}}|{{.Label "com.docker.compose.project.working_dir"}}|{{.State}}|{{.Image}}' </dev/null |
    sort -t '|' -k 1,1 | while IFS='|' read -r project folder state image; do
      case "$image" in */squeryl-tracker:*) version=${image##*:} ;; *) version="" ;; esac
      [ -n "$version" ] || [ -f "$folder/squeryl" ] || continue
      address="can't be read by $(id -un)"   # its .env is its owner's alone
      if [ -r "$folder/.env" ]; then
        version=$(sed -n 's/^PS_IMAGE_TAG=//p' "$folder/.env")
        address=$(sed -n 's/^PS_PUBLIC_URL=//p' "$folder/.env")
        [ -n "$address" ] || address=http://localhost:$(sed -n 's/^PS_PORT=//p' "$folder/.env")
      fi
      printf '%s|%s|%s|%s|%s\n' "$project" "$version" "$address" "$folder" "$state"
    done
}

if [ -n "$status" ]; then   # it only looks: Docker is not started, and nothing is written
  command -v docker >/dev/null 2>&1 || { plan Docker "not installed, so there is no Squeryl here"; exit 0; }
  docker info >/dev/null 2>&1 </dev/null || { plan Docker "not running, or not yours to use, so what is here can't be listed"; exit 0; }
  plan Docker "$(docker version --format '{{.Server.Version}}' </dev/null), running"
  rows=$(installations)
  [ -n "$rows" ] || { plan Squeryl "none here"; exit 0; }
  plan Squeryl "$(printf '%s\n' "$rows" | wc -l | tr -d ' ') here"
  say ""
  printf 'SQUERYL_PROJECT|SQUERYL_VERSION|ADDRESS|SQUERYL_DIR\n%s\n' "$rows" | cut -d '|' -f 1-4 | columns
  printf '%s\n' "$rows" | awk -F '|' '$5 != "running" {if (!n++) print ""; print "  " $1 " is not running."}'
  say ""
  say "For more info:"
  say ""
  printf '%s\n' "$rows" | awk -F '|' '{f = $4; if (f ~ / /) f = "\"" f "\""; print "cd " f "|&& ./squeryl status"}' | columns 1
  exit 0
fi

look_up() {   # look_up --latest | --url=ADDRESS: the version getVersionId.sh prints for that, or why there is none
  finder=$(curl -fsSL -m 15 "$FINDER" 2>/dev/null </dev/null) ||
    { say "Could not look up which version to install. Check that this computer is online and try again."; return 1; }
  found=$(printf '%s\n' "$finder" | sh -s -- "$1" 2>&1) || { printf '%s\n' "$found" | sed -n 's/^❌ //p'; return 1; }
  printf '%s\n' "$found" | tail -n 1   # the last line, because sh itself may have warned about something first
}

# Which version: the one --version names, else SQUERYL_VERSION, else the current release. This comes before anything else, and
# before asking for a key, because until the first release there is nothing to install.
case "$wanted" in
  */* | *:*)   # a web address: no version has either in its name
    VERSION=$(look_up "--url=$wanted") || fail "$VERSION"
    say "▶ The Squeryl at $wanted runs $VERSION" ;;
  ?*) VERSION=$wanted ;;   # exactly as given
  *) VERSION=${SQUERYL_VERSION:-} ;;
esac
if [ -z "$VERSION" ]; then
  if latest=$(look_up --latest); then VERSION=$latest
  elif [ -n "$RELEASE" ]; then
    VERSION=$RELEASE
    say "Could not look up the current release, so this is the one this copy of install.sh names: $VERSION."
  else
    case "$latest" in *"released yet"*) ;; *) fail "$latest" ;; esac
    say "Squeryl isn't ready to install yet, so nothing was changed on this computer."
    say "Write to $SUPPORT and we'll let you know when it is."
    exit 1
  fi
fi
IMAGE=ghcr.io/localseoguide/squeryl-tracker:$VERSION     # what the image is called on this computer, wherever it came from

# A Mac uses Docker Desktop. Linux usually has Docker Engine, run by the system, though Docker Desktop exists there too.
case "$(uname -s)" in
  Darwin)
    DOCKER="Docker Desktop"
    GET_DOCKER="Get it from https://www.docker.com/products/docker-desktop/, open it once, then run this again."
    GET_COMPOSE="Update Docker Desktop to the current version, then run this again." ;;
  Linux)
    DOCKER="Docker"
    GET_DOCKER="Install Docker Engine, with its Compose plugin, as https://docs.docker.com/engine/install/ says, then run this again."
    GET_COMPOSE="Install Docker's Compose plugin, as https://docs.docker.com/compose/install/linux/ says, then run this again." ;;
  *) fail "This installer works on a Mac or on Linux. Windows isn't ready yet: write to $SUPPORT and we'll let you know when it is." ;;
esac

command -v docker >/dev/null 2>&1 || fail "$DOCKER is not installed. $GET_DOCKER"
if ! problem=$(docker info 2>&1 >/dev/null </dev/null); then
  if [ "$(uname -s)" = Darwin ]; then
    if [ -n "$dry_run" ]; then
      plan Docker "not running. It would be started, and the rest can't be known until it is"
      say ""; say "Nothing was changed."; exit 0
    fi
    say "▶ Starting Docker Desktop…"
    open -a Docker 2>/dev/null || true
    tries=0
    until docker info >/dev/null 2>&1 </dev/null; do
      tries=$((tries + 1))
      [ "$tries" -le 60 ] || fail "Docker Desktop did not start within two minutes. Open it, wait until it says it is running, then run this again."
      sleep 2
    done
  else
    case "$problem" in
      *"permission denied"*)
        fail "Your account, $(id -un), is not allowed to use Docker. Add it to the docker group with: sudo usermod -aG docker $(id -un)
   Then sign out and back in, or start a new SSH session, and run this again." ;;
    esac
    if [ "$(docker context show 2>/dev/null </dev/null)" = desktop-linux ]; then
      fail "Docker Desktop is not running. Start it, wait until it says it is running, then run this again."
    fi
    if command -v systemctl >/dev/null 2>&1; then
      fail "Docker is installed but not running. Start it, and have it start with this computer, with: sudo systemctl enable --now docker
   Then run this again."
    fi
    fail "Docker is installed but not running. Start it, then run this again."
  fi
fi
docker compose version >/dev/null 2>&1 </dev/null || fail "Docker Compose is missing. $GET_COMPOSE"
# Squeryl's image is published for 64-bit Intel or AMD (amd64) and 64-bit ARM (arm64) computers.
arch=$(docker version --format '{{.Server.Arch}}' 2>/dev/null </dev/null || true)
case "$arch" in
  amd64 | arm64 | "") ;;
  *) fail "Squeryl runs on 64-bit Intel, AMD or ARM computers, and Docker here says this one is $arch." ;;
esac

[ ! -f "$DIR/.env" ] || fail "Squeryl is already installed in $DIR. See how it is doing with: cd \"$DIR\" && ./squeryl status"
if [ -n "$(docker ps -aq --filter "label=com.docker.compose.project=$PROJECT" </dev/null)$(docker volume ls -q --filter "label=com.docker.compose.project=$PROJECT" </dev/null)" ]; then
  # Its containers say which folder it was installed in, wherever that is; once only its data is left, nothing does.
  other=$(docker ps -a --filter "label=com.docker.compose.project=$PROJECT" --format '{{.Label "com.docker.compose.project.working_dir"}}' </dev/null | grep -v '^$' | head -n 1)
  [ -z "$other" ] || fail "Squeryl is already installed on this computer, in $other, and one computer takes one installation. See how it is doing with: cd \"$other\" && ./squeryl status"
  fail "Squeryl is already installed on this computer, and one computer takes one installation. Run ./squeryl status in its folder to see how it is doing."
fi

if [ -n "$dry_run" ]; then   # everything above is what the real one checks too, and stops at
  [ -n "${SQUERYL_SERVER:-}" ] || plan Docker "already here, nothing to do"
  plan Squeryl "$VERSION would be installed in $DIR, as $PROJECT"
  if docker image inspect "$IMAGE" >/dev/null 2>&1 </dev/null; then plan "" "It is already downloaded"
  else plan "" "It would be downloaded first. Whether that works can't be known until then"
  fi
  if [ -z "${SQUERYL_LICENSE_KEY_FILE:-}" ]; then plan "" "It would ask for your license key, and check it"
  elif [ -r "$SQUERYL_LICENSE_KEY_FILE" ]; then plan "" "It would check the license key in $SQUERYL_LICENSE_KEY_FILE"
  else fail "Cannot read $SQUERYL_LICENSE_KEY_FILE."
  fi
  [ -n "${SQUERYL_SERVER:-}" ] || { say ""; say "Nothing was changed."; }
  exit 0
fi

# This script may be arriving on stdin (curl | sh), so the key is asked for on the terminal itself.
if [ -n "${SQUERYL_LICENSE_KEY_FILE:-}" ]; then
  [ -r "$SQUERYL_LICENSE_KEY_FILE" ] || fail "Cannot read $SQUERYL_LICENSE_KEY_FILE."
  key=$(tr -d ' \r\n' < "$SQUERYL_LICENSE_KEY_FILE")
elif ( : < /dev/tty ) 2>/dev/null; then
  printf 'Your license key, from the email it came in: ' > /dev/tty
  read -r key < /dev/tty
  key=$(printf '%s' "$key" | tr -d ' \r\n')
else
  fail "There is no terminal to ask for your license key on. Save it in a file, and run this again with SQUERYL_LICENSE_KEY_FILE set to that file."
fi
case "$key" in
  "" | *[!A-Za-z0-9-]*) fail "That does not look like a license key. Copy it again from the email it came in." ;;
esac

say "▶ Checking your license key…"
answer=$(curl -s -m 30 -w '\n%{http_code}' -X POST -H 'Content-Type: application/json' -d "{\"key\":\"$key\"}" "$SERVICE/download" </dev/null) \
  || fail "Could not reach the license service. Check that this computer is online and try again. If it keeps happening, write to $SUPPORT."
status=$(printf '%s\n' "$answer" | tail -n 1)
body=$(printf '%s\n' "$answer" | sed '$d')
if [ "$status" != 200 ]; then
  reason=$(field "$body" error)
  fail "${reason:-The license service answered $status. Please try again shortly, or write to $SUPPORT.}"
fi

mkdir -p "$DIR"
cd "$DIR"

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
  say "▶ Downloading Squeryl $VERSION. The first time, this can take a few minutes…"
  user=$(field "$body" user); token=$(field "$body" token)
  # A throwaway Docker login, used for this one download, so the read token stays nowhere on this computer. It starts
  # with no record of which Docker this computer uses, and Docker Desktop's socket is often not the default one.
  login="" docker_host=""
  if [ -n "$token" ]; then
    docker_host=$(docker context inspect --format '{{.Endpoints.docker.Host}}' 2>/dev/null </dev/null || true)
    login=$(mktemp -d)
    printf '{"auths":{"%s":{"auth":"%s"}}}\n' "$(registry_of "$SOURCE")" "$(printf '%s:%s' "$user" "$token" | base64 | tr -d '\n')" > "$login/config.json"
  fi
  pulled=0
  ( [ -z "$docker_host" ] || export DOCKER_HOST="$docker_host"; docker ${login:+--config "$login"} pull "$SOURCE:$VERSION" </dev/null ) || pulled=1
  [ -z "$login" ] || rm -rf "$login"
  [ "$pulled" = 0 ] || fail "Could not download Squeryl $VERSION. Check that this computer is online. If it keeps happening, write to $SUPPORT."
  # One name on this computer, wherever it came from, so the installer need not know where that was.
  if [ "$SOURCE:$VERSION" != "$IMAGE" ]; then
    docker tag "$SOURCE:$VERSION" "$IMAGE" </dev/null
    docker image rm "$SOURCE:$VERSION" >/dev/null 2>&1 </dev/null || true
  fi
fi

# The real installer travels inside the image, so it always matches the version it installs.
for file in squeryl compose.yaml README.md; do
  docker run --rm --entrypoint cat "$IMAGE" "/app/install/$file" > "$file" </dev/null || fail "Squeryl $VERSION does not carry its installer, so nothing was installed."
done
chmod +x squeryl

say "▶ Installing Squeryl $VERSION in $DIR"
umask 077
printf '%s\n' "$key" > .license-key
result=0
# What it runs must not read from this script's stdin.
./squeryl install --version "$VERSION" --key-file .license-key </dev/null || result=$?
rm -f .license-key
exit "$result"
