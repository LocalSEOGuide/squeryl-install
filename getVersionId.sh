#!/bin/sh
# Prints the current release of Squeryl, or the version an installation runs. It needs only curl, reads one web page,
# and changes nothing.
#
#   curl -fsSL <address of this file> | sh -s -- --url=https://squeryl.example.com
#
# The help below lists its options, with examples: curl … | sh -s -- --help, or sh getVersionId.sh --help
set -eu

show_help() {
  cat <<'EOF'
Prints the current release of Squeryl, or the version an installation runs, to use where a version is asked for.

It only looks: it changes nothing, here or there, and needs no license key or sign-in.

HOW TO RUN IT
  curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/getVersionId.sh |
    sh -s -- --url=https://squeryl.example.com

  Or download getVersionId.sh, read it, and run:  sh getVersionId.sh --url=https://squeryl.example.com

OPTIONS
  With none, it prints the current release.

  --url=ADDRESS             The web address of the Squeryl to ask. Any page's address will do.
  --latest                  The current release: the one install.sh installs when you name no version. The same as no option.
  --format=txt|json         txt prints the version alone. json prints it with the address it came from.
                            [Default: txt]
  -h, --help                Show this help.

EXAMPLES
  The current release:
    sh getVersionId.sh

  The version a Squeryl runs:
    sh getVersionId.sh --url=https://squeryl.example.com

  The same as JSON:
    sh getVersionId.sh --url=https://squeryl.example.com --format=json

WHAT TO DO WITH IT
  Update a Squeryl you already have:   cd ~/Squeryl && ./squeryl update --version=VERSION
  Install that version:                sh install.sh --version=VERSION

  Both can also take the address themselves, and look the version up:
    cd ~/Squeryl && ./squeryl update --version=https://squeryl.example.com
    sh install.sh --version=https://squeryl.example.com

  With no --version, both use the current release.

More: https://github.com/LocalSEOGuide/squeryl-install
EOF
}

STARTER=https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh   # its RELEASE line names the current release

fail() {   # what is wrong, and always where to read how to use this
  printf '❌ %s\n' "$*" >&2
  case "$0" in
    *getVersionId.sh) printf '   For how to use it, with examples: sh %s --help\n' "$0" >&2 ;;
    *) printf '   For how to use it, with examples, run the same command with --help as its only option.\n' >&2 ;;   # piped into sh
  esac
  exit 1
}

is_version() {   # could this name a version? It came from another computer, so nothing else is passed on
  case "$1" in '' | [.-]* | *[!A-Za-z0-9_.-]*) return 1 ;; esac
  [ "${#1}" -le 128 ]
}

# All of it is in functions, called on the last line, so a download that is cut short runs nothing.
main() {
  url="" latest="" format=txt
  while [ $# -gt 0 ]; do
    case "$1" in
      --url=?*) url=${1#--url=} ;;
      --url) [ -n "${2:-}" ] || fail "Say which address: --url=https://squeryl.example.com"; url=$2; shift ;;
      --latest) latest=1 ;;
      --format=json | --format=txt) format=${1#--format=} ;;
      --format) case "${2:-}" in json | txt) format=$2; shift ;; *) fail "Choose --format=txt or --format=json." ;; esac ;;
      --format*) fail "Choose --format=txt or --format=json." ;;
      -h | --help | help) show_help; return ;;
      *) fail "getVersionId.sh does not understand $1." ;;
    esac
    shift
  done
  [ -z "$url" ] || [ -z "$latest" ] || fail "Give --url or --latest, not both."
  [ -n "$url" ] || latest=1   # with no address, the current release
  command -v curl >/dev/null 2>&1 || fail "This needs curl, which is not installed."

  if [ -n "$latest" ]; then
    starter=$(curl -fsL -m 15 "$STARTER" </dev/null) || fail "Could not look up the current release. Check that this computer is online and try again."
    version=$(printf '%s\n' "$starter" | sed -n 's/^RELEASE="\([^"]*\)".*/\1/p' | head -n 1)
    [ -n "$version" ] || fail "No version of Squeryl has been released yet. To get the one another Squeryl runs, use --url=https://squeryl.example.com with its address."
    is_version "$version" || fail "Could not read the current release. Write to support@localseoguide.com."
  else
    case "$url" in
      http://* | https://*) ;;
      localhost* | 127.0.0.1*) url=http://$url ;;
      *) url=https://$url ;;
    esac
    asked=$url
    url=$(printf '%s' "$url" | sed 's|^\(https\{0,1\}://[^/?#]*\).*|\1|')   # its pages all share one Squeryl
    case "${url#*://}" in '' | :* | *: | *[!A-Za-z0-9.:-]*) fail "That does not look like a web address: $asked" ;; esac
    answer=$(curl -fsL -m 15 "$url/healthz" </dev/null) || fail "No Squeryl answered at $url. Check the address, and that this computer is online."
    version=$(printf '%s' "$answer" | sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' | head -n 1)
    is_version "$version" || fail "$url does not say which version of Squeryl it runs."
  fi

  if [ "$format" = txt ]; then printf '%s\n' "$version"
  elif [ -n "$latest" ]; then printf '{"version": "%s"}\n' "$version"
  else printf '{"version": "%s", "url": "%s"}\n' "$version" "$url"
  fi
}

main "$@"
