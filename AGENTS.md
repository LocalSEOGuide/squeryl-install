# AGENTS.md — squeryl-install

**This repository is public, and so is this file.** Keep anything internal out of it: no secrets, tokens, server names,
customer names or plans.

**Helping someone install Squeryl?** You don't need to change anything here. Follow [AI-INSTALL.md](AI-INSTALL.md).

## Changing this repository
It holds one small starter, in two forms, kept short so that anyone can read it before running it: `install.sh` for a Mac
or Linux, and `install.ps1` for Windows. Each checks Docker, makes the folder, downloads the image, copies the real
installer out of that image and runs it. The real installer travels inside each image, so it always matches the version it
installs: fixes to the installer belong there, not here. A change to one starter belongs in the other too.

- **`install.sh` is plain `sh` only.** It runs on customers' machines, usually piped from `curl`.
- **`server.sh` prepares an Ubuntu server (Docker and one shared Traefik), then runs `install.sh`.** Keep the first half free of
  anything about Squeryl: other programs use the same Traefik, and count on its entry points `web` and `websecure`, its
  certificate resolver `letsencrypt`, and nothing being served without the label `traefik.enable=true`. It must stay safe to
  run twice, never replace a Traefik that works, and finish by itself when there is no terminal, because hosting providers
  run it unattended as a new server is made.
- **`hostinger.sh` runs on the customer's own computer,** signs in to Hostinger through their browser, sets up a new server
  and runs `server.sh` on it. The sign-in covers their whole account, so every call goes through `allowed`: a call added there is a
  decision, and buying, reinstalling or deleting never goes in. What a server needs belongs in `server.sh`, not here. It uses
  only what a Mac has, whose `awk` and `sed` are stricter than Linux's. It must leave nothing behind however it ends: no SSH key,
  no file, no sign-in. The tracker's `install/rehearse-hostinger.sh` runs it against a stand-in for Hostinger.
- **`hostinger.sh --status` puts an SSH key on each server for a moment,** the only way to see inside, and changes nothing else.
  With `--format=json` it prints only the JSON. A key in that JSON is a promise to whoever reads it: add, but don't rename.
- **In the other scripts, `--status` and `--dry-run` change nothing, ever:** no container, file, account or setting, and Docker isn't started. In
  `install.sh` and `install.ps1` a dry run goes through the same checks as a real one and stops at the license key; in
  `server.sh` each step's "would" sits beside what it would do. A new step needs one too. The tracker's
  `install/rehearse-server.sh` compares the whole machine before and after.
- **Each script answers `--help`** before it checks anything, with every setting it reads, its default, and commands to copy. A setting
  added, changed or removed changes that help too: the pull request's check fails on one it does not name. Examples use made-up
  names (`example.com`, `1.2.3`).
- **Nothing it runs may read from stdin**, because when piped, stdin is the script itself. That is why each command that
  could read has `</dev/null`.
- **`install.ps1` is for Windows PowerShell 5.1, which every Windows 11 has, and is plain ASCII**, because 5.1 reads a
  script with no byte-order mark in the local code page. It runs as `irm … | iex` inside the person's own window, so it
  never calls `exit`, which would close that window before they could read why: a problem throws, is reported, and the
  script stops. GitHub's Windows runner checks it on every pull request (`.github/workflows/windows.yml`).
- **`getVersionId.sh` and `getVersionId.ps1` print a version and change nothing.** They read `/healthz` of the address given, or the
  `RELEASE` line of `install.sh` on `main`, so that line's form is a promise to them, and to a Squeryl from before
  `./squeryl update` ran them, which reads it itself. **Every newer Squeryl runs them, as published, when it updates,** so a change
  here reaches all of them at once: keep `--latest`, the version as the last line printed, the reason on the first line of a
  problem, and the words "released yet". What they read came from another computer: print it only when it could name a version.
  The version alone goes to the standard output and problems to the error output, because people put the result in a variable.
  Name no real installation in them.
- **PowerShell cuts `--url=https://NAME` in two at the colon** when a script is run with `-File`. `getVersionId.ps1`
  joins it again, and so does `install.ps1` for `--version=`.
- **Each release changes one line in each starter:** `RELEASE` in `install.sh` and `$Release` in `install.ps1`, the same
  value; the Windows check fails when they differ. While it is empty, the starter says Squeryl isn't ready yet and stops
  before asking for anything; `--version` overrides it for testing.
- **With no version named, a starter installs what `getVersionId --latest` prints,** so a copy saved long ago installs the current
  release too. Its own `RELEASE` line is only the fallback for when that can't be looked up, and it says so. It runs the published
  `getVersionId`, so there is one look-up, not two: a change there reaches the starters as soon as it is on `main`, and the words
  "released yet" are how they tell "no release" from "couldn't look".
- **`hostinger.sh` asks for the version, with that release as the answer in brackets.** With none released and none named, it stops
  before the sign-in: a new server takes 10 minutes to set up, which must not end in "nothing to install". `server.sh` stops as
  early, but only where it would install a new Squeryl: a second run, `--prepare-only` and a post-install script need no version.
- **`--version` takes a version, or anything with a `/` or `:` in it as an address,** which no version's name can hold. A version
  is used exactly as given, whatever it looks like, so it has to be the image's own name for it. `install.sh`, `install.ps1`,
  `server.sh` and `hostinger.sh` all take it, and it is the way to name a version in every document and example. The setting
  `SQUERYL_VERSION` still works, because the scripts hand the version to each other in it and older commands use it. `--version`
  overrides it.
- **No token or secret, ever, even disguised.** GitHub revokes a token pushed to a public repository. The image's read token
  comes from the license service, for whoever holds a license key.
- **`AI-INSTALL.md` is followed by other people's assistants.** Keep it to installing, and list an assistant under "Tested with" only
  after a real test.
- **Stay readable:** the README invites people to read the script, so a clever line costs more here than a long one.
- **Show the whole of every command.** GitHub doesn't wrap a code block: a long line scrolls sideways, and macOS hides the
  scrollbar, so the page can show less than the copy button copies. Keep each line of a command in a document short, and
  give the part that runs something (`| sh`) and anything a reader must fill in (`--version=…`) a line of their own,
  ending the line before it with `\` or `|`. Then only an address can ever be cut short, which a reader can see.
- **Prove a change** by piping the script into `sh`, using a folder of your own (`SQUERYL_DIR`), an image already on the machine
  (`--version`), a key in a file (`SQUERYL_LICENSE_KEY_FILE`) and a stand-in service (`SQUERYL_LICENSE_SERVICE`), then read what it
  printed as a customer would. `install.ps1` takes the same settings; on a Mac or Linux, in PowerShell 7, it runs only with
  `SQUERYL_PS_ON_UNIX=1`, which is how the tracker's rehearsal runs it (`sh install/rehearse.sh --powershell`).
- **Changes go through a pull request.** People run this script straight from `main`, so a person reviews each change.
