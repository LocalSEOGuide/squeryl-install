#!/bin/sh
# Sets up Squeryl on a Hostinger server, run on your own computer. You buy the server and approve one sign-in.
#
#   curl -fsSL <address of this file> | sh
#
# It signs in to Hostinger through your browser, sets up the server if it is new, puts an SSH key made for this one run on the server, points your domain at
# the server if you use one, runs server.sh there, then takes the key away and signs out. It is safe to run again: it adds
# what is missing and leaves the rest alone. It never buys, reinstalls or deletes a server.
#
# It uses only what a Mac already has: curl, ssh and Perl. It never sees your password, and it keeps nothing on this computer.
# shellcheck disable=SC2016   # the $ in single quotes is Perl's
set -eu

show_help() {
  cat <<'EOF'
Sets up Squeryl on a Hostinger server, from your own computer.

First buy a VPS at https://www.hostinger.com/vps-hosting. Leave out what to install: after you pay, Hostinger asks again, on
a page called "Choose what to install". Close it, because this script does that part. Have your license key ready.

HOW TO RUN IT
  In Terminal, on your own Mac or Linux computer:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/hostinger.sh | sh

  Or download hostinger.sh, read it, and run:  sh hostinger.sh

  Your browser opens at Hostinger, where you sign in and approve. Hostinger's approval covers your whole account and
  can't be limited to one server, so the script keeps a short list of what it may ask for, and signs out when it ends.
  Then it asks which server, the account and folder for Squeryl there, its web address, the version and your license key,
  and does the rest. All but the key have an answer ready: press Return to take it.

  A new server is set up with Ubuntu 26.04, in the location you choose. One that is already set up with Ubuntu is used as it
  is. This script never buys, erases or reinstalls a server.

THE WEB ADDRESS
  You need no domain. Squeryl can use the name Hostinger already gives the server, with its own in front, such as
  squeryl.srvNNNNNNN.hstgr.cloud. For a domain of your own, the script adds the DNS record if Hostinger looks after that
  domain's DNS. If another company does, it shows you the record to add there, and waits for it.

RUNNING IT AGAIN
  It is safe at any time, also after it stopped halfway. If Squeryl is already on the server, it asks whether you mean that
  one or want another beside it. Nothing you don't name is changed.

OPTIONS
  --version=VERSION         Install this version, such as 1.2.3, or update a Squeryl already there to it.
  --version=ADDRESS         The same, with the version that the Squeryl at this web address runs. Start it with https://
                            Without --version, it asks about a new Squeryl, and offers the current release. One already
                            there stays as it is. Until the first release there is none to offer, so --version is needed.
  --status                  Show your servers, every Squeryl on them with its web address, and your domains. To look inside a
                            server it puts an SSH key there for a moment. It changes nothing else.
  --status --format=json    The same and every domain's DNS records, for a program to read. It prints nothing but the JSON.
                            [Default: --format=txt]
  -h, --help                Show this help.

SETTINGS
  Put any of these before sh. All are optional: without them it asks.

  SQUERYL_VPS               The server, such as srv1234567. With --status, look at only this one.
                            [Default: the only one you have. With more, it asks]
  SQUERYL_LOCATION          Where a new server should be, by its city, such as Boston.
                            [Default: none, so it shows you the list]
  SQUERYL_ADDRESS           Squeryl's web address, such as squeryl.example.com. On a Squeryl already there, its new address.
                            [Default: none, so it asks, and offers the ready-made one above]
  SQUERYL_LICENSE_KEY_FILE  A file on this computer holding your license key, instead of being asked for it.
                            [Default: none, so it asks you]
  SQUERYL_ACCOUNT           The account on the server that runs Squeryl, new or already there. Usually squeryl.
                            [Default: none, so it asks, and offers squeryl]
  SQUERYL_DIR               The folder on the server that Squeryl goes in, inside the account's home folder.
                            [Default: none, so it asks, and offers Squeryl in the account's home folder]
  SQUERYL_PROJECT           Its name in Docker, and the start of its ready-made address. Usually the account's name.
                            [Default: the account's name, with a number after it for a second one]
  SQUERYL_VERSION           The version, by its name only. --version overrides it, and takes an address too.
                            [Default: none, so it asks, and offers the current release]
  SQUERYL_SIGN_IN_WAIT      How many seconds to wait for you to approve the sign-in.
                            [Default: 300]

  For testing:
  SQUERYL_STAGING           Handed on to server.sh, whose --help says what it does. So are the next three.
                            [Default: none]
  SQUERYL_STARTER_URL       Where the server gets install.sh.
                            [Default: server.sh's own]
  SQUERYL_IMAGE_SOURCE      Where Squeryl's image is downloaded from.
                            [Default: server.sh's own]
  SQUERYL_LICENSE_SERVICE   The license service to use.
                            [Default: server.sh's own]
  SQUERYL_SERVER_SCRIPT_URL Where to get server.sh, such as file:///Users/me/server.sh for a copy on this computer.
                            [Default: https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh]
  SQUERYL_HOSTINGER_AUTH    Where to sign in.
                            [Default: https://auth.hostinger.com]
  SQUERYL_HOSTINGER_API     Where Hostinger's API is.
                            [Default: https://developers.hostinger.com]

EXAMPLES
  Set up a server, or add to one:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/hostinger.sh | sh

  With a version you were given, or the address of a Squeryl that runs it:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/hostinger.sh |
      sh -s -- --version=https://squeryl.example.com

  Your servers, and every Squeryl on them:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/hostinger.sh | sh -s -- --status

  The same as JSON, for one server:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/hostinger.sh |
      SQUERYL_VPS=srv1234567 sh -s -- --status --format=json

  A new server, with every choice made:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/hostinger.sh |
      SQUERYL_VPS=srv1234567 SQUERYL_LOCATION="Boston 2" SQUERYL_ADDRESS=squeryl.example.com sh

  A new address for the Squeryl under the account squeryl:
    curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/hostinger.sh |
      SQUERYL_ACCOUNT=squeryl SQUERYL_ADDRESS=squeryl.example.com sh

More: https://github.com/LocalSEOGuide/squeryl-install
EOF
}

AUTH=${SQUERYL_HOSTINGER_AUTH:-https://auth.hostinger.com}
API=${SQUERYL_HOSTINGER_API:-https://developers.hostinger.com}
SERVER_SCRIPT=${SQUERYL_SERVER_SCRIPT_URL:-https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh}
WAIT=${SQUERYL_SIGN_IN_WAIT:-300}
ACCOUNT=${SQUERYL_ACCOUNT:-} DIR=${SQUERYL_DIR:-} PROJECT=${SQUERYL_PROJECT:-} ADDRESS=${SQUERYL_ADDRESS:-} VERSION=${SQUERYL_VERSION:-}
OAUTH=$AUTH/api/external/v1/oauth-server
FINDER=https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/getVersionId.sh   # looks a version up
SUPPORT=support@localseoguide.com
MARK=squeryl-setup   # every SSH key this script makes is named squeryl-setup-…, so one left behind can be found

say()  { printf '%s\n' "$*"; }
fail() { printf '❌ %s\n' "$*" >&2; exit 1; }

# All of it is in functions, called on the last line, so a download that is cut short runs nothing.
main() {
  only_look="" format="" wanted=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --version=?*) wanted=${1#--version=} ;;
      --version | --version=)
        case "$1${2:-}" in --version | --version-* | --version=*)
          fail "Say which version: --version=1.2.3, or --version=https://squeryl.example.com for the one that Squeryl runs." ;;
        esac
        wanted=$2; shift ;;
      --status) only_look=1 ;;
      --format=json | --format=txt) format=${1#--format=} ;;
      --format*) fail "Choose --format=txt or --format=json." ;;
      -h | --help | help) show_help; return ;;
      *) fail "hostinger.sh does not understand $1. To see what it can do: sh hostinger.sh --help" ;;
    esac
    shift
  done
  [ -n "$only_look" ] || [ -z "$format" ] || fail "--format goes with --status."
  # Then nothing but the JSON is printed, and a problem if there is one, with the errors.
  if [ "$format" = json ]; then exec 4>&1 1>/dev/null; fi
  case "$WAIT" in "" | *[!0-9]*) fail "SQUERYL_SIGN_IN_WAIT is a number of seconds, such as 300." ;; esac
  for tool in curl perl openssl ssh ssh-keygen; do
    command -v "$tool" >/dev/null 2>&1 || fail "This needs $tool, which isn't on this computer."
  done
  perl -MJSON::PP -MIO::Socket::INET -e 1 2>/dev/null || fail "Perl on this computer lacks what this needs. On Ubuntu: sudo apt install perl"
  key_file=${SQUERYL_LICENSE_KEY_FILE:-}
  [ -z "$key_file" ] || [ -r "$key_file" ] || fail "Cannot read $key_file."
  ADDRESS=$(printf %s "$ADDRESS" | tr '[:upper:]' '[:lower:]' | sed 's,^https://,,; s,/$,,')
  [ -z "$ADDRESS" ] || is_name "$ADDRESS" || fail "$ADDRESS is not a web address Squeryl can use. It needs a name such as squeryl.example.com."

  [ -n "$only_look" ] || choose_version

  work=$(mktemp -d "${TMPDIR:-/tmp}/squeryl.XXXXXX") token="" client="" listener="" our_key="" connected="" vps="" vps_new="" CODE="" quiet="" patience=60
  trap leave EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM HUP
  sign_in
  if [ -n "$only_look" ]; then show_status; return; fi
  choose_server
  [ -z "$vps_new" ] || set_up_server
  open_firewall
  get_server_script
  connect || fail "$why"
  choose_squeryl
  # A ready-made address needs no record, so it can be waited for before anything looks it up. One of your own gets its record
  # only after the check.
  case "$ADDRESS" in
    *."$vps_name.hstgr.cloud") point_address; check_first ;;
    *) check_first; point_address ;;
  esac
  install_squeryl
}

leave() {   # however it ends, also after an error or Control + C
  code=$?
  trap - EXIT; trap '' INT TERM HUP
  set +e
  unset IFS   # Control + C while a line is being read can leave it changed, and then nothing below would work
  [ -z "$listener" ] || kill "$listener" 2>/dev/null
  [ -z "$our_key" ] || take_key_away
  if [ -n "$token" ]; then
    if form "$OAUTH/token/revoke" token "$token" client_id "$client" >/dev/null 2>&1; then say "✅ Signed out of Hostinger"
    else say "⚠️  Could not sign out of Hostinger. The sign-in ends by itself within 24 minutes." >&2
    fi
  fi
  rm -rf "$work"
  exit "$code"
}

# --- asking you -----------------------------------------------------------------------------------------------------------

somebody() { ( : < /dev/tty ) 2>/dev/null; }

question() {   # question TEXT DEFAULT: the answer, in $answer. This script may itself be arriving on stdin, so it asks the terminal
  printf '%s' "$1" > /dev/tty
  IFS= read -r answer < /dev/tty || exit 130
  answer=$(printf %s "$answer" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
  [ -n "$answer" ] || answer=$2
}

yes_to() { question "$1 [y/N] " n; case "$answer" in [yY] | [yY][eE][sS]) ;; *) return 1 ;; esac; }

is_name() {   # a web address that can be looked up: letters, digits, dots and dashes, with a dot somewhere inside
  case "$1" in *[!a-z0-9.-]* | .* | -* | *. | *- | *..* | *.-* | *-.*) return 1 ;; *.*) ;; *) return 1 ;; esac
}

is_account() { case "$1" in [!a-z]* | *[!a-z0-9_-]* | "" | root) return 1 ;; esac; }

# --- signing in -----------------------------------------------------------------------------------------------------------
# The way Hostinger's own command-line tool does it: the browser asks you, then hands a one-time code to this script, which
# listens on this computer only. The code is worthless without the random secret that stays here.

sign_in() {
  secret=$(random) state=$(random)
  proof=$(printf %s "$secret" | openssl dgst -sha256 -binary | openssl base64 | tr '+/' '-_' | tr -d '=\n')

  STATE=$state WAIT=$WAIT WORK=$work perl -e "$LISTENER" </dev/null &
  listener=$!
  tries=0
  until [ -s "$work/port" ]; do
    tries=$((tries + 1))
    [ "$tries" -le 100 ] || fail "Could not listen for the browser's answer on this computer."
    sleep 0.1
  done
  back=http://127.0.0.1:$(cat "$work/port")/callback

  reply=$(curl -fsS -m 30 -H 'Content-Type: application/json' \
    --data "{\"client_name\":\"Squeryl setup\",\"redirect_uris\":[\"$back\"]}" "$OAUTH/register" </dev/null) ||
    fail "Hostinger did not accept the start of a sign-in. Try again in a few minutes."
  client=$(printf %s "$reply" | pick 'print safe($d->{client_id})')
  [ -n "$client" ] || fail "Hostinger's answer to the start of a sign-in was not understood."

  page="$OAUTH/authorize?response_type=code&client_id=$client&redirect_uri=$(printf %s "$back" | sed 's,:,%3A,g; s,/,%2F,g')"
  page="$page&state=$state&code_challenge=$proof&code_challenge_method=S256"
  say "▶ Opening Hostinger in your browser. Sign in there and allow \"Squeryl setup\""
  say "  If no page opens, copy this address into your browser:"
  say "  $page"
  { open "$page" || xdg-open "$page"; } >/dev/null 2>&1 </dev/null || [ "$format" != json ] ||
    printf 'To sign in to Hostinger, open this address in your browser: %s\n' "$page" >&2

  # Hostinger sends no answer when someone declines, so all there is to go by is the time.
  wait "$listener" || { listener=""; fail "No approval arrived within $WAIT seconds, so nothing was done. To try again, run the same command."; }
  listener=""
  reply=$(form "$OAUTH/token" grant_type authorization_code code "$(cat "$work/code")" redirect_uri "$back" \
    client_id "$client" code_verifier "$secret") || fail "Hostinger did not accept the approval. To try again, run the same command."
  keep_token "$reply" || fail "Hostinger approved, but its answer was not understood."
  say "✅ Signed in to Hostinger"
}

keep_token() {
  new=$(printf %s "$1" | pick 'print safe($d->{access_token})')
  [ -n "$new" ] || return 1
  token=$new token_until=$(($(date +%s) + $(printf %s "$1" | pick 'print int($d->{expires_in} || 0)')))
}

stay_signed_in() {   # a sign-in lasts 24 minutes, and can be renewed while it does. Never in a subshell, which would lose the new one
  [ "$(date +%s)" -gt $((token_until - 300)) ] || return 0
  reply=$(form "$OAUTH/token" grant_type refresh_token refresh_token "$token" client_id "$client" 2>/dev/null) && keep_token "$reply"
}

random() { openssl rand -base64 48 | tr '+/' '-_' | tr -d '=\n'; }

# Waits for the browser to come back with the code. Browsers also open connections they never use and ask for an icon, and
# an old tab can send an old answer, so it goes on listening until the answer with this run's state arrives.
LISTENER='
use strict; use IO::Socket::INET; use IO::Select;
my $work = $ENV{WORK}; my $end = time + $ENV{WAIT};
sub put { my ($name, $text) = @_; umask 077;
  open(my $f, ">", "$work/$name.new") or exit 2; print $f $text; close $f; rename "$work/$name.new", "$work/$name" }
my $door = IO::Socket::INET->new(LocalAddr => "127.0.0.1", LocalPort => 0, Proto => "tcp", Listen => 10) or exit 2;
put("port", $door->sockport);
$SIG{PIPE} = "IGNORE";
my $all = IO::Select->new($door); my %asked;
while ((my $left = $end - time) > 0) {
  for my $s ($all->can_read($left)) {
    if ($s == $door) { my $new = $door->accept or next; $all->add($new); next }
    my $n = sysread($s, my $part, 8192);
    if ($n) { $asked{$s} .= $part; next if $asked{$s} !~ /\r?\n\r?\n/ and length $asked{$s} < 65536 }
    my ($query) = ($asked{$s} // "") =~ m{\AGET /callback\?(\S*) HTTP/};
    my %q = map { my ($k, $v) = split /=/, $_, 2; $v //= ""; $v =~ s/%([0-9A-Fa-f]{2})/chr hex $1/ge; ($k => $v) } split /&/, $query // "";
    my $mine = ($q{state} // "") eq $ENV{STATE} && ($q{code} // "") =~ m{\A[\w.~+/=-]+\z};
    my $text = $mine ? "Approved. You can close this tab and go back to the Terminal window."
                     : "This is not the page Squeryl is waiting for. Go back to the newest Hostinger tab.";
    my $body = "<!doctype html><meta charset=utf-8><title>Squeryl</title>"
             . "<body style=\"font:18px system-ui;margin:15vh auto;max-width:28em;padding:0 1em\">$text";
    print $s "HTTP/1.1 " . ($mine ? "200 OK" : "404 Not Found") . "\r\nContent-Type: text/html; charset=utf-8\r\n"
           . "Content-Length: " . length($body) . "\r\nConnection: close\r\n\r\n$body" if $n;
    $all->remove($s); delete $asked{$s}; close $s;
    if ($mine) { put("code", $q{code}); exit 0 }
  }
}
exit 1'

# --- talking to Hostinger -------------------------------------------------------------------------------------------------

# Everything this script may ask Hostinger for. The approval covers the whole account, so this list is the limit. Buying,
# reinstalling and deleting a server are not on it. The one DELETE takes away an SSH key.
allowed() {
  case "$(printf %s "$1" | sed -E 's,/[0-9]+,/N,g; s,/(zones|propagation)/[a-z0-9][a-z0-9.-]*,/\1/DOMAIN,')" in
    "GET /api/vps/v1/virtual-machines" | "GET /api/vps/v1/virtual-machines/N" | "GET /api/vps/v1/templates") ;;
    "GET /api/vps/v1/data-centers" | "POST /api/vps/v1/virtual-machines/N/setup") ;;   # setup: only for a server never set up
    "GET /api/vps/v1/virtual-machines/N/ssh-keys" | "POST /api/vps/v1/virtual-machines/N/ssh-keys") ;;
    "DELETE /api/vps/v1/virtual-machines/N/ssh-keys") ;;
    "GET /api/vps/v1/firewall/N" | "POST /api/vps/v1/firewall/N/rules" | "POST /api/vps/v1/firewall/N/sync") ;;
    "GET /api/domains/v1/portfolio" | "GET /api/dns/v1/zones/DOMAIN") ;;
    "GET /api/dns/v1/propagation/DOMAIN/A") ;;
    "POST /api/dns/v1/zones/DOMAIN/records" | "PATCH /api/dns/v1/zones/DOMAIN/records") ;;
    *) return 1 ;;
  esac
}

try() {   # try METHOD PATH [JSON]: Hostinger's answer in $work/answer, and its number in $CODE, or 000 if none came. The
  # sign-in goes to curl unseen, never on a command line others can read.
  allowed "$1 $2" || fail "This script may not ask Hostinger for $1 $2."
  stay_signed_in || fail "The sign-in to Hostinger ended. To go on from here, run the same command again."
  CODE=$(printf 'header = "Authorization: Bearer %s"\n' "$token" |
    curl -sS -m 60 -K - -X "$1" -H 'Accept: application/json' -H 'Content-Type: application/json' ${3:+--data "$3"} \
      -o "$work/answer" -w '%{http_code}' "$API$2" 2> "$work/curl-said") || CODE=000
}

call() {   # as try, but there has to be an answer
  try "$@"
  [ "$CODE" != 000 ] || fail "Could not reach Hostinger. Check this computer's internet connection, then run the same command again.
   $(tail -n 1 "$work/curl-said")"
}

ask() {   # as call, but only a good answer will do
  call "$@"
  case "$CODE" in
    2??) ;;
    401 | 403) fail "Hostinger refused this sign-in for $2 ($CODE)." ;;
    429) fail "Hostinger says there were too many requests. Wait a few minutes, then run the same command again." ;;
    *) fail "Hostinger answered $2 with an error ($CODE): $(said_why)" ;;
  esac
}

said_why() { answered 'print clean(join " ", $d->{error} // $d->{message} // "no reason given", map { ref $_ ? @$_ : $_ } values %{$d->{errors} || {}})'; }

form() {   # form ADDRESS NAME VALUE...: send a form, its values unseen as above
  address=$1; shift
  while [ $# -gt 0 ]; do printf 'data-urlencode = "%s=%s"\n' "$1" "$2"; shift 2; done |
    curl -fsS -m 30 -K - "$address"
}

pick() {   # pick PERL: read a JSON answer. safe() passes only what a token can hold, clean() only what is safe to print.
  perl -MJSON::PP -e 'binmode STDOUT, ":utf8"; my $d = eval { local $/; decode_json(<STDIN>) } // {};
    my @all = ref $d eq "ARRAY" ? @$d : ();
    sub safe { my $t = shift // ""; $t =~ m{\A[\w.~+/=-]+\z} ? $t : "" }
    sub clean { my $t = shift // ""; $t =~ s/[[:cntrl:]]|\|/ /g; substr $t, 0, 200 }
    '"$1"
}
answered() { pick "$1" < "$work/answer"; }

# --- what is there --------------------------------------------------------------------------------------------------------

show_status() {
  list_servers
  if [ -n "${SQUERYL_VPS:-}" ]; then line=$(named_server); printf '%s\n' "$line" > "$work/servers"; fi
  [ -s "$work/servers" ] || { say ""; say "There is no VPS in this Hostinger account."; }
  # Hostinger can't tell what is inside a server, so this looks. That takes an SSH key there for a moment.
  get_server_script
  quiet=1 patience=6
  : > "$work/found"
  while IFS= read -r line <&3; do
    read_server "$line"
    printf 'server|%s|%s|%s|%s|%s\n' "$vps_name" "$vps_plan" "$vps_state" "$vps_ip" "$vps_system" >> "$work/found"
    say ""
    if [ "$vps_state" = initial ]; then say "$vps_name  $vps_plan, new, not set up yet"; continue; fi
    say "$vps_name  $vps_plan, $vps_ip, ${vps_system:-no system named}, $vps_state"
    [ "$vps_state" = running ] || continue
    case "$vps_system" in Ubuntu*) ;; *) continue ;; esac
    if connect && see_squeryls; then
      # address|version|running|account|project|folder
      awk -v off="$(sed -n 's/^  \(.*\) is not running\.$/\1/p' "$work/status" | tr '\n' ' ')" '{
        f = $5; for (i = 6; i <= NF; i++) f = f " " $i
        print ($4 == "none" ? "" : $4) "|" $3 "|" (index(" " off, " " $2 " ") ? "" : 1) "|" $1 "|" $2 "|" f}' "$work/squeryls" > "$work/seen"
      [ -s "$work/seen" ] || say "  No Squeryl here"
      awk -F '|' '{printf "  %s\n    Squeryl %s, %s. Account %s, in %s\n", ($1 == "" ? "No web address" : $1), $2, ($3 ? "running" : "not running"), $4, $6}' "$work/seen"
      sed 's/^/squeryl|/' "$work/seen" >> "$work/found"
      printf 'looked|\n' >> "$work/found"
    else
      say "  Could not look inside: $why"
      printf 'problem|%s\n' "$(printf %s "$why" | tr '|\n' '  ')" >> "$work/found"
    fi
    take_key_away
  done 3< "$work/servers"
  say ""
  say "Domains bought at Hostinger"
  ask GET /api/domains/v1/portfolio
  answered '
    my %seen; @all = grep { $_->{domain} && !$seen{"$_->{domain} $_->{status}"}++ } @all;
    printf "%s|%s\n", clean($_->{domain}), clean($_->{status}) for @all;' > "$work/domains"
  [ -s "$work/domains" ] || say "  none"
  awk -F '|' '{printf "  %s, %s\n", $1, $2}' "$work/domains"
  say ""
  [ "$format" = json ] || return 0
  while IFS='|' read -r domain status <&3; do
    zone=""
    if is_name "$domain"; then
      call GET "/api/dns/v1/zones/$domain"
      case "$CODE" in 2??) zone=$work/zone.$domain; cp "$work/answer" "$zone" ;; esac
    fi
    printf 'domain|%s|%s|%s\n' "$domain" "$status" "$zone" >> "$work/found"
  done 3< "$work/domains"
  as_json >&4
}

as_json() {   # the same, for a program to read, with every domain's DNS records. "squeryls" is null for a server that could not be
  # looked inside, and "dns_records" for a domain whose DNS is not at Hostinger
  perl -MJSON::PP -e '
    my %all = (servers => [], domains => []);
    sub text { my $t = shift; defined $t && length $t ? $t : undef }
    sub records { my $file = text(shift) // return undef; open my $f, "<", $file or return undef; local $/; my $zone = eval { decode_json(<$f>) } || [];
      [map { my $r = $_; map { {name => $r->{name}, type => $r->{type}, ttl => $r->{ttl}, value => $_->{content},
        enabled => $_->{is_disabled} ? JSON::PP::false : JSON::PP::true} } @{$r->{records} || []} } @$zone] }
    while (<STDIN>) {
      chomp; utf8::decode($_); my ($what, $rest) = split /\|/, $_, 2; my @f = split /\|/, $rest, -1; my $last = $all{servers}[-1];
      if ($what eq "server") {
        push @{$all{servers}}, {name => $f[0], plan => text($f[1]), state => text($f[2]), ip => text($f[3]), system => text($f[4]), squeryls => undef, problem => undef}
      } elsif ($what eq "squeryl") {
        push @{$last->{squeryls}}, {address => text($f[0]), version => text($f[1]), running => $f[2] ? JSON::PP::true : JSON::PP::false,
          account => $f[3], project => $f[4], folder => join("|", @f[5 .. $#f])}
      } elsif ($what eq "looked") { $last->{squeryls} ||= [] }
      elsif ($what eq "problem") { $last->{problem} = $rest }
      elsif ($what eq "domain") { push @{$all{domains}}, {name => $f[0], status => text($f[1]), dns_records => records($f[2])} }
    }
    print JSON::PP->new->utf8->canonical->pretty->encode(\%all)' < "$work/found"
}

# --- the server -----------------------------------------------------------------------------------------------------------

list_servers() {
  ask GET /api/vps/v1/virtual-machines
  # One line each, new ones first: number|name|plan|state|address|system|firewall
  answered 'print join("|", int $_->{id}, map { clean($_) } "srv" . int $_->{id}, $_->{plan}, $_->{state},
      ($_->{ipv4} || [])->[0]{address}, ($_->{template} || {})->{name}, $_->{firewall_group_id}), "\n"
    for sort { ($b->{state} eq "initial") <=> ($a->{state} eq "initial") || $a->{id} <=> $b->{id} } @all;' > "$work/servers"
}

named_server() {   # the line of the one SQUERYL_VPS names
  awk -F '|' -v n="${SQUERYL_VPS%%.*}" '$2 == n || $1 == n {print; found = 1} END {exit !found}' "$work/servers" ||
    fail "There is no $SQUERYL_VPS in this Hostinger account. Its servers: $(cut -d '|' -f 2 "$work/servers" | tr '\n' ' ')"
}

choose_server() {   # sets vps, its number at Hostinger, and what is known about it
  list_servers
  count=$(wc -l < "$work/servers" | tr -d ' ')
  if [ "$count" = 0 ]; then
    shop=https://www.hostinger.com/vps-hosting
    somebody || fail "There is no VPS in this Hostinger account. Buy one at $shop, then run the same command again."
    say "There is no VPS in this Hostinger account yet. Opening the page to buy one: $shop"
    say "After you pay, Hostinger asks you to \"Choose what to install\". Close that page. This script does that part."
    { open "$shop" || xdg-open "$shop"; } >/dev/null 2>&1 </dev/null || true
    question "Once you have bought it, press Return to look again. " ""
    choose_server
    return
  fi
  if [ -n "${SQUERYL_VPS:-}" ]; then line=$(named_server)
  elif [ "$count" = 1 ]; then line=$(cat "$work/servers")
  else
    somebody || fail "This Hostinger account has $count servers. Say which one with SQUERYL_VPS: $(cut -d '|' -f 2 "$work/servers" | tr '\n' ' ')"
    say ""
    say "Your servers:"
    awk -F '|' '{printf "  %d  %s, %s, %s\n", NR, $2, $3, ($4 == "initial" ? "new, not set up yet" : $5 ", " $6)}' "$work/servers"
    question "Which one is for Squeryl? [1] " 1
    line=$(awk -v n="$answer" 'NR == n' "$work/servers")
    [ -n "$line" ] || fail "There is no server $answer in that list. To try again, run the same command."
  fi
  read_server "$line"
  if [ "$vps_state" = initial ]; then vps_new=1; say "✅ $vps_name is new, and not set up yet"; return; fi
  wait_for_server
}

wait_for_server() {   # until it runs, if it is still being set up or started
  waited=0
  while :; do   # one that is still being set up or started is waited for
    case "$vps_state" in
      running) break ;;
      creating | recreating | restoring | starting | unsuspending) ;;
      initial) [ -n "$vps_new" ] || fail "$vps_name is not set up yet. Run the same command again." ;;   # asked for, not begun yet
      stopped | stopping) fail "$vps_name is not running. Start it at Hostinger, then run the same command again." ;;
      *) fail "Hostinger says $vps_name is \"$vps_state\". Once it is running, run the same command again." ;;
    esac
    [ "$waited" -gt 0 ] || [ -n "$vps_new" ] || say "▶ Waiting for $vps_name, which Hostinger says is \"$vps_state\". This can take 10 minutes…"
    [ "$waited" -lt 1800 ] || fail "$vps_name was still \"$vps_state\" after half an hour. Look at it at Hostinger, then run the same command again."
    sleep 10; waited=$((waited + 10))
    ask GET "/api/vps/v1/virtual-machines/$vps"
    read_server "$(answered 'print join("|", int $d->{id}, map { clean($_) } "srv" . int $d->{id}, $d->{plan}, $d->{state},
      ($d->{ipv4} || [])->[0]{address}, ($d->{template} || {})->{name}, $d->{firewall_group_id})')"
  done
  case "$vps_system" in
    Ubuntu*) ;;
    *) fail "$vps_name runs $vps_system, and Squeryl needs Ubuntu. This script never replaces a server's system, because that erases it.
   If nothing on it matters, change it to Ubuntu 26.04 at Hostinger (OS & Panel, Operating System), then run the same command again." ;;
  esac
  case "$vps_ip" in "" | *[!0-9.]*) fail "Hostinger gives no IPv4 address for $vps_name, and Squeryl needs one." ;; esac
  if [ -n "$vps_new" ]; then say "✅ $vps_name is set up, with $vps_system"
  else say "✅ $vps_name is running, with $vps_system. It is used as it is"
  fi
}

set_up_server() {   # asks everything first, then sets up a server that has never been
  ask GET /api/vps/v1/templates
  # With Docker already in it if Hostinger offers that. Without, server.sh installs it.
  system=$(answered 'for my $name ("Ubuntu 26.04 with Docker", "Ubuntu 26.04 LTS") {
      my ($t) = grep { ($_->{name} // "") eq $name } @all; if ($t) { print int $t->{id}, "|$name"; last }
    }')
  [ -n "$system" ] || fail "Hostinger does not offer Ubuntu 26.04 any more. Please tell $SUPPORT."

  ask GET /api/vps/v1/data-centers
  # number|city|country, by continent
  answered 'print join("|", int $_->{id}, clean($_->{city} // $_->{name}), uc clean($_->{location})), "\n"
    for sort { ($a->{continent} // "") cmp ($b->{continent} // "") || ($a->{city} // "") cmp ($b->{city} // "") } @all;' > "$work/places"
  [ -s "$work/places" ] || fail "Hostinger gives no locations for a server just now. Try again in a few minutes."
  # Asked even if one was chosen when it was bought: Hostinger does not pass that on.
  if [ -n "${SQUERYL_LOCATION:-}" ]; then
    place=$(awk -F '|' -v p="$SQUERYL_LOCATION" 'tolower($2) == tolower(p) || $1 == p {print; exit}' "$work/places")
    [ -n "$place" ] || fail "Hostinger has no location $SQUERYL_LOCATION for a server. It has: $(cut -d '|' -f 2 "$work/places" | tr '\n' ' ')"
  else
    somebody || fail "Say where the new server should be, with SQUERYL_LOCATION: $(cut -d '|' -f 2 "$work/places" | tr '\n' ' ')"
    say ""
    say "Where should the server be? Choose the place nearest to the people who will use it."
    awk -F '|' '{printf "  %2d  %s, %s\n", NR, $2, $3}' "$work/places"
    question "Which one? " ""
    place=$(awk -v n="$answer" 'NR == n' "$work/places")
    [ -n "$place" ] || fail "There is no $answer in that list, so nothing was done. To try again, run the same command."
  fi
  ask_about_squeryl

  # Looked at again right before, because this is the one step that would matter on a server in use.
  ask GET "/api/vps/v1/virtual-machines/$vps"
  [ "$(answered 'print $d->{state}')" = initial ] || fail "$vps_name has been set up in the meantime. Run the same command again to use it."
  city=${place#*|}; city=${city%|*}
  say ""
  say "▶ Setting up $vps_name with ${system#*|}, in $city. This can take 10 minutes…"
  # With no password given, Hostinger makes a random one and shows it to nobody. This script uses an SSH key instead.
  ask POST "/api/vps/v1/virtual-machines/$vps/setup" "{\"template_id\":${system%%|*},\"data_center_id\":${place%%|*}}"
  vps_state=creating
  sleep 10
  wait_for_server
}

read_server() {
  IFS='|' read -r vps vps_name vps_plan vps_state vps_ip vps_system vps_firewall <<EOF
$1
EOF
}

open_firewall() {   # Hostinger's own firewall, outside the server. Most servers have none switched on
  case "$vps_firewall" in "" | *[!0-9]*) say "✅ Hostinger's firewall is off for this server, and stays that way"; return ;; esac
  ask GET "/api/vps/v1/firewall/$vps_firewall"
  # Port 22 may well be open to some addresses only, and this computer may be one of them, so any rule for it will do.
  closed=$(answered '
    my %named = (SSH => 22, HTTP => 80, HTTPS => 443);
    my @open = grep { ($_->{action} // "accept") eq "accept" } @{$d->{rules} || []};
    print join " ", grep { my $port = $_; !grep {
      my ($from, $to) = split /[:-]/, $_->{port} // ""; $to //= $from;
      my $any = ($_->{source} // "") eq "any" || ($_->{source_detail} // "") =~ m{^(any|0\.0\.0\.0/0)$};
      ($any || $port == 22) && ( ($_->{protocol} // "") eq "any" || ($named{$_->{protocol} // ""} // 0) == $port
        || $_->{protocol} eq "TCP" && (($from // "") !~ /^\d+$/ || $from <= $port && $port <= $to) )
    } @open } 22, 80, 443;')
  if [ -z "$closed" ]; then say "✅ Hostinger's firewall already lets in what Squeryl needs"; return; fi
  others=$(awk -F '|' -v f="$vps_firewall" -v me="$vps" '$7 == f && $1 != me {printf " %s", $2}' "$work/servers")
  say "Hostinger's firewall \"$(answered 'print clean($d->{name})')\" is on for this server and does not let in port $(printf %s "$closed" | sed 's/ /, /g')."
  [ -z "$others" ] || say "The same firewall also covers$others, so a change to it counts there too."
  somebody || fail "Let those ports in at Hostinger, then run the same command again."
  yes_to "Let them in?" || fail "Squeryl can't be reached without them, so nothing was changed."
  for port in $closed; do
    ask POST "/api/vps/v1/firewall/$vps_firewall/rules" "{\"protocol\":\"TCP\",\"port\":\"$port\",\"source\":\"any\",\"source_detail\":\"any\"}"
  done
  ask POST "/api/vps/v1/firewall/$vps_firewall/sync"
  say "✅ Hostinger's firewall now lets in port $(printf %s "$closed" | sed 's/ /, /g')"
}

note() { [ -n "$quiet" ] || say "$*"; }   # --status prints only what it finds

connect() {   # puts a key made for this run on the server, and waits until it opens the door. If it can't, $why says why
  call GET "/api/vps/v1/virtual-machines/$vps/ssh-keys"
  case "$CODE" in 2??) ;; *) why="Hostinger did not say which SSH keys $vps_name has ($CODE): $(said_why)"; return 1 ;; esac
  left=$(answered 'print encode_json({keys => [map { $_->{key} } grep { ($_->{name} // "") =~ /^'$MARK'-/ } @all]}) if grep { ($_->{name} // "") =~ /^'$MARK'-/ } @all;')
  if [ -n "$left" ]; then
    ask DELETE "/api/vps/v1/virtual-machines/$vps/ssh-keys" "$left"
    note "✅ Removed an SSH key left by an earlier run that was cut short"
  fi
  [ -f "$work/key" ] || ssh-keygen -q -t ed25519 -N '' -C "$MARK-$(openssl rand -hex 6)" -f "$work/key" </dev/null
  our_key=$(cat "$work/key.pub")
  note "▶ Connecting to $vps_name, with an SSH key made for this run"
  tries=0
  while :; do   # a server that has only just started may not take one yet
    call POST "/api/vps/v1/virtual-machines/$vps/ssh-keys" "{\"keys\":[\"$our_key\"]}"
    case "$CODE" in 2??) break ;; esac
    tries=$((tries + 1))
    [ "$tries" -le $((patience / 3)) ] || { why="Hostinger did not put an SSH key on $vps_name ($CODE): $(said_why)"; return 1; }
    sleep 10
  done
  tries=0
  until on_server true </dev/null 2> "$work/ssh-said"; do
    tries=$((tries + 1))
    [ "$tries" -le "$patience" ] || { why="Could not sign in to $vps_name over SSH: $(tail -n 1 "$work/ssh-said" | tr -d '[:cntrl:]')"; return 1; }
    sleep 5
  done
  connected=1
  on_server "$TIDY" </dev/null || { why="Could not clear up on $vps_name after an earlier run."; return 1; }
  note "✅ Connected to $vps_name"
}

on_server() {   # on_server COMMAND: run it on the server as root. It uses this run's key and nothing else of yours, and remembers
  # the server only for this run: a server that is reinstalled gets a new identity, which your own list would object to.
  ssh -F /dev/null ${terminal:+-t} -i "$work/key" -o IdentitiesOnly=yes -o IdentityAgent=none -o BatchMode=yes -o ConnectTimeout=10 \
    -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$work/known_hosts" -o LogLevel=ERROR "root@$vps_ip" "$1"
}

# server.sh gives Squeryl's account the keys root has, this run's among them. This takes it out of there, and clears away
# what a run that was cut short may have left.
TIDY="for f in /home/*/.ssh/authorized_keys; do [ ! -f \"\$f\" ] || [ -L \"\$f\" ] || ! grep -q ' $MARK-[0-9a-f]*\$' \"\$f\" || sed -i '/ $MARK-[0-9a-f]*\$/d' \"\$f\"; done; rm -rf /root/$MARK.*"

take_key_away() {   # and looks whether it is gone, because Hostinger can remove it and still answer with an error
  terminal="" gone="" tidy="" tries=0
  ours=$(printf %s "$our_key" | cut -d ' ' -f 2)
  [ -n "$connected" ] || tidy=1
  while [ "$tries" -lt 3 ]; do
    [ "$tries" = 0 ] || sleep 5
    tries=$((tries + 1))
    [ -n "$tidy" ] || ! on_server "$TIDY" </dev/null >/dev/null 2>&1 || tidy=1
    stay_signed_in || true
    try DELETE "/api/vps/v1/virtual-machines/$vps/ssh-keys" "{\"keys\":[\"$our_key\"]}"
    try GET "/api/vps/v1/virtual-machines/$vps/ssh-keys"
    case "$CODE" in 2??) [ "$(answered 'print ref $d eq "ARRAY" ? scalar grep { index($_->{key} // "", "'"$ours"'") >= 0 } @all : "?"')" != 0 ] || gone=1 ;; esac
    # Once the key is gone from root, there is no signing in to tidy up either.
    [ -z "$gone" ] || break
  done
  [ -n "$tidy" ] || gone=""
  our_key="" connected=""
  if [ -n "$gone" ]; then note "✅ Removed this run's SSH key from $vps_name"
  else say "⚠️  This run's SSH key may still be on $vps_name. It is useless without its other half, which is deleted now. Running
   the same command again removes it." >&2
  fi
}

# --- which Squeryl --------------------------------------------------------------------------------------------------------

get_server_script() {
  curl -fsSL -m 60 "$SERVER_SCRIPT" -o "$work/server.sh" </dev/null || fail "Could not download server.sh. Check this computer's internet connection, then run the same command again."
}

see_squeryls() {   # what is on this server, one line each in $work/squeryls: account project version address folder
  there=$(on_server "d=\$(mktemp -d /root/$MARK.XXXXXX) && cat > \"\$d/server.sh\" && echo \"\$d\"" < "$work/server.sh")
  case "$there" in /root/"$MARK".*) ;; *) why="Could not copy server.sh to $vps_name."; return 1 ;; esac
  on_server "sh $there/server.sh --status" < /dev/null > "$work/status" || { why="server.sh could not say what is on $vps_name."; return 1; }
  awk '/^ *SQUERYL_ACCOUNT /{t = 1; next} t && !NF {exit} t' "$work/status" | sed 's/^ *//' > "$work/squeryls"
}

choose_squeryl() {   # an existing one, or fresh=1 for a new one
  see_squeryls || fail "$why"
  fresh=1
  if [ -n "$ACCOUNT$DIR$PROJECT" ]; then
    # The ones that fit all that was given. With several under one account, the usual folder is meant.
    awk -v a="$ACCOUNT" -v d="$DIR" -v p="$PROJECT" '{f = $5; for (i = 6; i <= NF; i++) f = f " " $i}
      (a == "" || $1 == a) && (d == "" || f == d) && (p == "" || $2 == p)' "$work/squeryls" > "$work/fit"
    line=$(cat "$work/fit")
    [ "$(wc -l < "$work/fit")" -le 1 ] || line=$(grep '/Squeryl$' "$work/fit" | head -n 1)
    [ -n "$line" ] || [ ! -s "$work/fit" ] || fail "There is more than one Squeryl under that account. Say which with SQUERYL_DIR: $(awk '{f = $5; for (i = 6; i <= NF; i++) f = f " " $i; printf "%s ", f}' "$work/fit")"
    [ -z "$line" ] || this_one "$line"
  elif [ -s "$work/squeryls" ]; then
    if somebody; then choose_from_list
    else line=$(grep -E '^squeryl .*/Squeryl$' "$work/squeryls" | head -n 1); [ -z "$line" ] || this_one "$line"
    fi
  fi
  if [ -n "$fresh" ]; then [ -n "$vps_new" ] || ask_about_squeryl; return; fi
  # A new address for one that is here, which none beside it may have
  [ -z "$ADDRESS" ] || ! grep -vF "$line" "$work/squeryls" | awk -v v="https://$ADDRESS" '$4 == v {found = 1} END {exit !found}' ||
    fail "Another Squeryl on this server already has $ADDRESS. Choose another name."
}

this_one() {
  fresh=""
  read -r ACCOUNT PROJECT _ _ DIR <<EOF
$1
EOF
}

choose_from_list() {
  say ""
  say "Squeryl is already on this server:"
  awk '{f = $5; for (i = 6; i <= NF; i++) f = f " " $i; printf "  %d  %s, version %s, in %s\n", NR, ($4 == "none" ? $2 : $4), $3, f}' "$work/squeryls"
  another=$(($(wc -l < "$work/squeryls") + 1))
  say "  $another  Install another one beside it"
  while :; do
    question "Which one do you mean? [1] " 1
    [ "$answer" != "$another" ] || return 0
    line=$(awk -v n="$answer" 'NR == n' "$work/squeryls")
    [ -z "$line" ] || break
    say "Type a number from 1 to $another."
  done
  this_one "$line"
}

taken() {   # taken COLUMN VALUE: does a Squeryl on this server have that account (1), name in Docker (2), address (4) or folder (5)?
  awk -v c="$1" -v v="$2" '{f = $5; for (i = 6; i <= NF; i++) f = f " " $i} (c == 5 ? f : $c) == v {found = 1} END {exit !found}' "$work/squeryls"
}

free_name() {   # free_name NAME COLUMN: NAME, or NAME-2, NAME-3… if a Squeryl here has it already
  name=$1 n=2
  while taken "$2" "$name" || { [ "$2" = 1 ] && taken 2 "$name"; }; do name=$1-$n; n=$((n + 1)); done
  printf %s "$name"
}

# What a new one needs. Each question has an answer ready in brackets, and one that was given as a setting isn't asked. All of
# them come before anything is changed.
ask_about_squeryl() {
  [ -f "$work/squeryls" ] || : > "$work/squeryls"   # a new server has none
  if somebody && { [ -z "$ACCOUNT" ] || [ -z "$DIR" ] || [ -z "$ADDRESS" ] || [ -z "$VERSION" ]; }; then
    say ""
    say "Press Return to take the answer in brackets."
  fi

  usual=$(free_name squeryl 1)
  while [ -z "$ACCOUNT" ]; do
    if somebody; then question "The account on the server that runs Squeryl [$usual] " "$usual"; else answer=$usual; fi
    if is_account "$answer"; then ACCOUNT=$answer
    else say "$answer can't be an account. Use small letters, digits, - and _, starting with a letter. Squeryl should not run as root."
    fi
  done
  is_account "$ACCOUNT" || fail "$ACCOUNT can't be an account. Use small letters, digits, - and _, starting with a letter. Squeryl should not run as root."
  [ -n "$PROJECT" ] || PROJECT=$(free_name "$ACCOUNT" 2)   # its name in Docker, which is nobody's to choose unless they want to

  home=""
  [ -z "$connected" ] || home=$(on_server "getent passwd $ACCOUNT | cut -d: -f6" </dev/null) || home=""
  home=${home:-/home/$ACCOUNT}
  usual=$home/Squeryl
  ! taken 5 "$usual" || usual=$home/$PROJECT
  while [ -z "$DIR" ]; do
    if somebody; then question "The folder Squeryl goes in [$usual] " "$usual"; else answer=$usual; fi
    case "$answer" in \~/*) answer=$home/${answer#\~/} ;; esac
    answer=${answer%/}
    if why_not=$(bad_folder "$answer"); then say "$why_not"; else DIR=$answer; fi
  done
  ! why_not=$(bad_folder "$DIR") || fail "$why_not"

  ready_made=$(printf %s "$PROJECT" | tr '_' '-' | sed 's/-*$//').$vps_name.hstgr.cloud
  while [ -z "$ADDRESS" ]; do
    if somebody; then question "Its web address: this one, or a name in a domain of your own [$ready_made] " "$ready_made"; else answer=$ready_made; fi
    answer=$(printf %s "$answer" | tr '[:upper:]' '[:lower:]' | sed 's,^https://,,; s,/$,,')
    if ! is_name "$answer"; then say "That is not a name Squeryl can use. It needs one such as squeryl.example.com."
    elif taken 4 "https://$answer"; then say "Another Squeryl on this server already has $answer."
    else ADDRESS=$answer
    fi
  done
  ! taken 4 "https://$ADDRESS" || fail "Another Squeryl on this server already has $ADDRESS. Choose another name."

  while [ -z "$VERSION" ]; do
    if somebody; then question "The version: this one, another, or the address of a Squeryl that runs it [$release] " "$release"; else answer=$release; fi
    version_from "$answer" || say "$why"
  done

  license=""
  if [ -n "$key_file" ]; then license=$(tr -d ' \r\n' < "$key_file"); is_key "$license" || fail "What is in $key_file does not look like a license key."; fi
  while [ -z "$license" ]; do
    somebody || fail "There is no terminal to ask for your license key on. Save it in a file, and run this again with SQUERYL_LICENSE_KEY_FILE set to that file."
    question "Your license key, from the email it came in: " ""
    answer=$(printf %s "$answer" | tr -d ' \r\n')
    if is_key "$answer"; then license=$answer; else say "That does not look like a license key. Copy it again from the email it came in."; fi
  done
  say ""
  say "▶ Installing Squeryl $VERSION under the account $ACCOUNT, in $DIR, at https://$ADDRESS"
}

is_key() { case "$1" in "" | *[!A-Za-z0-9-]*) return 1 ;; esac; }

bad_folder() {   # bad_folder FOLDER: why it can't be used, or nothing and a failure if it can
  case "$1" in
    *[!A-Za-z0-9\ ._/-]* | *..* | *//* | *" ") say "$1 can't be the folder. Use letters, digits, spaces, dots, - and _." ;;
    "$home"/?*) if taken 5 "$1"; then say "Another Squeryl on this server is already in $1."; else return 1; fi ;;
    *) say "The folder has to be inside $home, because the account makes it itself." ;;
  esac
}

# --- its web address ------------------------------------------------------------------------------------------------------

point_address() {   # makes ADDRESS lead to the server, if this run names one that needs it
  [ -n "$ADDRESS" ] || return 0
  case "$ADDRESS" in *."$vps_name.hstgr.cloud")   # Hostinger makes these, for a new server perhaps a moment after the server itself
    wait_for_name ""
    say "✅ $ADDRESS leads to this server"
    return ;;
  esac

  zone=$ADDRESS found=""   # the part of the name that Hostinger looks after, longest first
  while is_name "$zone"; do
    call GET "/api/dns/v1/zones/$zone"
    case "$CODE" in
      2??) if [ "$(answered 'print scalar @all')" -gt 0 ]; then found=1; break; fi ;;
      401 | 429 | 5??) ask GET "/api/dns/v1/zones/$zone" ;;
    esac
    zone=${zone#*.}
  done
  if [ -z "$found" ]; then wait_for_name "Hostinger does not look after the DNS of $ADDRESS. Where it is looked after"; return; fi

  short=${ADDRESS%"$zone"}; short=${short%.}; [ -n "$short" ] || short=@
  # What it has now, a line each: type, off or on, value
  now=$(answered '
    for my $r (grep { my $n = lc($_->{name} // ""); $n eq "'"$short"'" || $n eq "'"$ADDRESS"'" } @all) {
      next if ($r->{type} // "") !~ /^(A|AAAA|CNAME|ALIAS)$/;
      print "$r->{type} ", $_->{is_disabled} ? "off " : "on ", clean($_->{content}), "\n" for @{$r->{records} || []};
    }')
  if [ -z "$now" ]; then
    ask POST "/api/dns/v1/zones/$zone/records" "{\"name\":\"$short\",\"type\":\"A\",\"content\":\"$vps_ip\"}"
    say "✅ Added the DNS record: $ADDRESS now leads to $vps_ip"
  elif [ "$now" = "A on $vps_ip" ]; then say "✅ $ADDRESS already leads to this server"
  else
    old=${now#A on }
    case "$old" in
      *[!0-9.]*) fail "$ADDRESS has DNS records at Hostinger that this script won't change:
$(printf '%s\n' "$now" | sed 's/^/     /; s/ on / /; s/ off / (switched off) /')
   Squeryl needs a single A record there, leading to $vps_ip. Change them at Hostinger, or choose another name, then run the same command again." ;;
    esac
    say "$ADDRESS leads to $old now, not to this server. Something may be using it."
    somebody || fail "Nothing was changed. Choose another name, or change that DNS record at Hostinger to $vps_ip."
    yes_to "Make it lead to this server, $vps_ip, instead?" || fail "Nothing was changed. To use another name, run the same command again."
    ask PATCH "/api/dns/v1/zones/$zone/records" "{\"name\":\"$short\",\"type\":\"A\",\"content\":\"$old\",\"new_content\":\"$vps_ip\"}"
    say "✅ Changed the DNS record: $ADDRESS now leads to $vps_ip, and no longer to $old"
  fi
  wait_for_name ""
}

wait_for_name() {   # wait_for_name WHY: until the server itself finds it, because that is where it is checked. WHY asks you for the record
  waited=0 out="" unsure=0
  until found_by_server; do
    if [ "$waited" = 0 ]; then
      if [ -n "$1" ]; then
        say "$1, add this record${leads:+ in place of the one leading to $leads}:"
        say "     Type: A     Name: $ADDRESS     Value: $vps_ip"
        say "▶ Waiting for it. You can also stop with Control + C, and run the same command again once it is there…"
      else say "▶ Waiting until the internet knows. This usually takes a few minutes…"
      fi
    fi
    if [ -n "$out" ] && [ "$out" != told ]; then
      if [ -z "$leads" ]; then say "▶ The record is there now, but $vps_name asked before it was, and still gets that answer: no such name. That usually ends within 10 minutes…"
      else say "▶ The record is there now, but $vps_name still gets the old one, $leads. That can last $out minutes…"
      fi
      out=told
    fi
    [ "$waited" -lt 3600 ] || fail "$ADDRESS still does not lead to $vps_ip after an hour. Check its DNS record, then run the same command again."
    stay_signed_in || fail "The sign-in to Hostinger ended. To go on from here, run the same command again."
    sleep 15; waited=$((waited + 15))
  done
  [ -z "$1" ] || say "✅ $ADDRESS leads to this server"
}

found_by_server() {   # asks the server only once the name's own nameservers have the record. One who asks too early gets the old
  # answer, and goes on getting it for as long as that may be remembered, often half an hour.
  try GET "/api/dns/v1/propagation/$ADDRESS/A"
  case "$CODE" in 2??)
    # What they say: the address, or each of several, and for how many minutes it may be remembered
    IFS='|' read -r leads minutes <<EOF
$(answered 'my (%a, $ttl); for (@{($d->{authoritative} || {})->{nameservers} || []}) { $a{$_}++ for @{$_->{records} || []}; $ttl = $_->{ttl} if ($_->{ttl} || 0) > ($ttl || 0) }
      print clean(join " ", sort keys %a), "|", int((($ttl || 0) + 59) / 60)')
EOF
    [ "$leads" = "$vps_ip" ] || return 1 ;;
  *)   # its check can be busy or time out. After a few tries the server is asked all the same
    leads="" minutes="" unsure=$((unsure + 1))
    [ "$unsure" -gt 3 ] || return 1 ;;
  esac
  leads=$(on_server "resolvectl flush-caches 2>/dev/null; getent ahostsv4 $ADDRESS | awk 'NR == 1 {print \$1}'" </dev/null) || leads=""
  [ "$leads" != "$vps_ip" ] || return 0
  [ -n "$out" ] || out=${minutes:-30}
  return 1
}

# --- Squeryl --------------------------------------------------------------------------------------------------------------

look_up() {   # look_up --latest | --url=ADDRESS: the version getVersionId.sh prints for that, or why there is none
  finder=$(curl -fsSL -m 15 "$FINDER" 2>/dev/null </dev/null) ||
    { say "Could not look up which version to install. Check that this computer is online and try again."; return 1; }
  found=$(printf '%s\n' "$finder" | sh -s -- "$1" 2>&1) || { printf '%s\n' "$found" | sed -n 's/^❌ //p'; return 1; }
  printf '%s\n' "$found" | tail -n 1   # the last line, because sh itself may have warned about something first
}

version_from() {   # version_from TEXT: into $VERSION, as it is, or the one the Squeryl at that address runs. Fails with $why
  case "$1" in
    */* | *:*)   # a web address: no version has either in its name
      why=$(look_up "--url=$1") || return 1
      VERSION=$why
      say "▶ The Squeryl at $1 runs $VERSION" ;;
    *) VERSION=$1 ;;
  esac
}

choose_version() {   # before anything else: what was named, or the release to offer when it asks. With neither, there is nothing to install
  if [ -n "$wanted" ]; then version_from "$wanted" || fail "$why"; fi
  [ -z "$VERSION" ] || return 0
  release=$(look_up --latest) || {
    case "$release" in *"released yet"*) ;; *) fail "$release" ;; esac
    case "$0" in
      *hostinger.sh) again="sh $0" ;;
      *) again="curl -fsSL https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/hostinger.sh | sh -s --" ;;   # piped into sh
    esac
    fail "No version of Squeryl has been released yet, so say which one to use, with --version. Nothing was changed.

   A version you were given, in place of VERSION:
     $again --version=VERSION

   Or the version another Squeryl runs, with its web address in place of this one:
     $again --version=https://squeryl.example.com

   Everything this can do, with examples:
     $again --help"
  }
}

check_first() {   # asks server.sh what it would refuse, before a DNS record or anything else is changed for it
  settings=""
  setting SQUERYL_ACCOUNT "$ACCOUNT"; setting SQUERYL_DIR "$DIR"; setting SQUERYL_PROJECT "$PROJECT"; setting SQUERYL_ADDRESS "$ADDRESS"
  setting SQUERYL_VERSION "$VERSION"; setting SQUERYL_STAGING "${SQUERYL_STAGING:-}"
  setting SQUERYL_STARTER_URL "${SQUERYL_STARTER_URL:-}"; setting SQUERYL_IMAGE_SOURCE "${SQUERYL_IMAGE_SOURCE:-}"
  setting SQUERYL_LICENSE_SERVICE "${SQUERYL_LICENSE_SERVICE:-}"
  if [ -n "$fresh" ]; then
    printf '%s\n' "$license" | on_server "umask 077; cat > $there/key"
    setting SQUERYL_LICENSE_KEY_FILE "$there/key"
  fi
  # A dry run looks up the address, and one that has no record yet would be remembered as "no such name", long after the record
  # is there. So it is given a name that always leads to this server.
  known=""
  case "$ADDRESS" in "" | *."$vps_name.hstgr.cloud") ;; *) known=" SQUERYL_ADDRESS='check.$vps_name.hstgr.cloud'" ;; esac
  on_server "cd $there && env$settings$known sh server.sh --dry-run" < /dev/null > "$work/plan" 2>&1 || {
    say ""
    grep -vE '^(Docker|Traefik|Account)  |^$' "$work/plan" >&2 || true
    [ -z "$vps_new" ] || fail "So Squeryl was not installed. $vps_name itself is set up. Once that is put right, run the same command again."
    fail "So nothing was changed. Once that is put right, run the same command again."
  }
}

about_password() {
  say ""
  say "This server's root password is one nobody has seen, and Squeryl doesn't need it. To sign in to the server yourself, first"
  say "set your own at Hostinger: VPS, Manage, Settings, Main settings, Change Root Password."
}

install_squeryl() {   # server.sh does it, and decides what is already right
  say ""
  say "▶ Now on $vps_name:"
  say ""
  terminal=""; ! somebody || terminal=1
  result=0
  if [ -n "$terminal" ]; then on_server "cd $there && env$settings sh server.sh" < /dev/tty || result=$?
  else on_server "cd $there && env$settings sh server.sh" < /dev/null || result=$?
  fi
  terminal=""
  say ""
  [ "$result" = 0 ] || fail "That did not finish on $vps_name. The lines above say why, and what to do. If you can't tell, write to $SUPPORT."
  [ -z "$vps_new" ] || { about_password; say ""; }
}

setting() {   # setting NAME VALUE: add it to what server.sh is given, quoted so that no value can be taken for a command
  [ -z "$2" ] || settings="$settings $1='$(printf %s "$2" | sed "s/'/'\\\\''/g")'"
}

main "$@"; exit   # on one line: sh reads a script as it runs, so nothing after this is ever read, even if the file changes
