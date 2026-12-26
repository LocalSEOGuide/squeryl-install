# Squeryl

Squeryl tracks how AI answers talk about your brands. It runs on your own computer or server, and you need a license
to use it. Your license key came by email, and installing sends a code to that same address.

- [Install](#install): [on a Mac](#on-a-mac) · [choosing a version](#choosing-a-version) ·
  [with an AI assistant](#with-an-ai-assistant) ·
  [on Linux](#on-linux) · [on Windows 11](#on-windows-11) ·
  [on a Hostinger server](#on-a-hostinger-server) ·
  [on another server](#on-another-server)
- [Update](#update)
- [Uninstall](#uninstall)
- [Need help?](#need-help)

## Install

### On a Mac
1. Install [Docker Desktop](https://www.docker.com/products/docker-desktop/) and open it once.
2. Open **Terminal** (press Command + Space and type Terminal), then run:

   ```sh
   curl -fsSL \
     https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh |
     sh
   ```

   This installs the newest release. If you were given another version, see [Choosing a version](#choosing-a-version).

3. Paste your license key when it asks.
4. Open the link it prints. It walks you through the terms, your email code and the rest of setup.

This puts everything in a `Squeryl` folder in your home folder, and the guide is in there as `README.md`. Prefer to read
a script before running it? [install.sh](install.sh) is short.

To put it in another folder, name that folder on the line that runs the installer:

```sh
curl -fsSL \
  https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh |
  SQUERYL_DIR="$HOME/Documents/Squeryl" sh
```

Every command below then runs in that folder, in place of `~/Squeryl`. `./squeryl status` says which folder it is in.

### Choosing a version
You only need this if someone gave you a version of Squeryl to install, or the web address of a Squeryl that already runs the
version you want. Otherwise, the commands above and below install the newest release by themselves.

Put what you were given in place of `<version-or-address>`: a version, such as `1.2.3` or a private image tag, or an address,
such as `https://squeryl.example.com`. Given an address, the installer asks that Squeryl which version it runs, and
installs the same one. Include the `https://`.

- **On a Mac or Linux:**

  ```sh
  curl -fsSL \
    https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh |
    sh -s -- \
    --version=<version-or-address>
  ```

- **On Windows, in PowerShell:**

  ```powershell
  $get = 'https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.ps1'
  & ([scriptblock]::Create((irm $get))) `
    --version=<version-or-address>
  ```

For a server, `hostinger.sh` and `server.sh` take `--version` in the same way: use the Mac or Linux command, with that script's
name in place of `install.sh`.

### With an AI assistant
If you use an AI assistant that can run commands on your computer, you can give it this prompt instead:

> Install Squeryl on this computer by following
> https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/AI-INSTALL.md

Your assistant works from [AI-INSTALL.md](AI-INSTALL.md), and you still finish setup yourself in your browser, so your passwords
never go through it. Assistants we have tested are listed there.

### On Linux
1. Install [Docker Engine](https://docs.docker.com/engine/install/) with its Compose plugin, or
   [Docker Desktop](https://docs.docker.com/desktop/setup/install/linux/), and start it. To use Docker without `sudo`,
   your account needs to be in the `docker` group: the installer tells you if it isn't, and how to add it.
2. In a terminal, run the same command as on a Mac (step 2 above), as yourself rather than with `sudo`.
3. Paste your license key when it asks, and open the link it prints.

Squeryl answers only on the computer it is installed on, at `http://localhost`. On a server you reach over SSH, the
installer prints one more command to run on your own computer, which opens a private tunnel to it, so the link works
in your own browser. Squeryl keeps collecting while the server and Docker run; it does not need the tunnel for that.

To give an installation on a server its own web address, or put it behind a proxy you already run, see "A web address on a
server" in the `README.md` in your Squeryl folder. The same guide says how to run more than one
installation on a server, each with its own folder (`SQUERYL_DIR`) and name (`SQUERYL_PROJECT`), under "More than one
installation on a server".

### On Windows 11
1. Install [Docker Desktop](https://www.docker.com/products/docker-desktop/) and open it once.
2. Open **PowerShell** (press the Windows key, type PowerShell and press Enter), as yourself rather than as an
   administrator, then run:

   ```powershell
   irm https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.ps1 |
     iex
   ```

   This installs the newest release. If you were given another version, see [Choosing a version](#choosing-a-version).

3. Paste your license key when it asks, and open the link it prints.

This puts everything in a `Squeryl` folder in your user folder, with the guide in it as `README.md`. Prefer to read the
script first? [install.ps1](install.ps1) is short. To put it in another folder, run
`$env:SQUERYL_DIR = 'C:\Path\To\Squeryl'` first, with the folder you want; every command below then runs there.

### On a Hostinger server
On a remote server, Squeryl runs day and night without your own computer, at an `https://` address you open from anywhere. One
command on your Mac or Linux computer sets up the server and installs Squeryl on it. Any Squeryl license works, for one
person or for several, and you need no domain name.

1. Buy a [VPS from Hostinger](https://www.hostinger.com/vps-hosting). Leave out what to install. After you pay, Hostinger asks
   again, on a page called **Choose what to install**: close it.
2. Open **Terminal** and run:

   ```sh
   curl -fsSL \
     https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/hostinger.sh |
     sh
   ```

   It offers the newest release. If you were given another version, see [Choosing a version](#choosing-a-version).
3. Your browser opens at Hostinger. Sign in and press **Allow**.
4. Answer its questions: which server, where it should be, the account and folder for Squeryl, its web address, the
   version, and your license key. All but the place and the key have an answer ready: press Return to take it.
5. After about 10 minutes it prints a link. Open it to finish setup.

**Your own domain:** type it when asked for the web address. If Hostinger looks after that domain's DNS, the script adds the record.
If another company does, it shows you the record to add, and waits.

**What you have:** end the command with `sh -s -- --status` in place of `sh`. It lists your servers and every Squeryl on them, with
its web address. To look inside a server it puts an SSH key there for a moment, and changes nothing else.

- **For one server,** put `SQUERYL_VPS=<server>` before `sh`, with its name, such as `srv1234567`, in place of `<server>`.
- **For a program to read,** add `--format=json`. It prints nothing but the JSON, which also has every domain's DNS records.

**Running it again is safe,** also after it stopped halfway: it adds what is missing. It is also how you put a second Squeryl on
the server.

**What it may do.** Hostinger's approval covers your whole account, so the script keeps a short list of what it asks for.
Buying, reinstalling and deleting a server are not on it. It uses an SSH key made for that one run, takes it off the server
when it ends, and signs out. Prefer to read it first? See [hostinger.sh](hostinger.sh), or end the command with
`sh -s -- --help` in place of `sh` for every setting.

The server's root password is one nobody has seen. To sign in to the server yourself later, set your own first, at Hostinger:
**VPS → Manage → Settings → Main settings → Change Root Password**.

### On another server
This is for a server from any provider, or for doing it by hand on Hostinger's. You need a server running Ubuntu, and any
Squeryl license, for one person or for several. On a Hostinger server you need no domain name. On any other, first point one at
the server ([below](#an-address-of-your-own)).

1. Sign in to the server as `root`, with SSH or your provider's browser terminal, and run:

   ```sh
   curl -fsSL \
     https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/server.sh |
     sh
   ```

   This installs the newest release. If you were given another version, see [Choosing a version](#choosing-a-version).
2. Paste your license key when it asks. If the server isn't Hostinger's, it asks for the web address too.
3. Open the link it prints, in your own browser.

It installs Docker if the server has none, and **Traefik**, which looks after the server's web addresses and their https
certificates. Prefer to read it first? [server.sh](server.sh) says what it does at the top.

#### An address of your own
A Hostinger server already has a name, and Squeryl uses it with its own in front, such as
`https://squeryl.srvNNNNNNN.hstgr.cloud`. The name goes with the server. To use your own domain instead, there or on any other
server:

1. Where you manage your domain's DNS, add an **A record** for the name you want, such as `squeryl`, with the server's IP
   address.
2. Put `SQUERYL_ADDRESS=<your-address>` before `sh`, with the whole name, such as `squeryl.example.com`, in place of
   `<your-address>`. If Squeryl is already there, running the command
   again this way changes its address.

#### Look first
Neither of these changes anything on the server:

- **What is here:** end the command with `sh -s -- --status` in place of `sh`. It lists Docker, Traefik and every Squeryl, with
  each one's settings and the command that says more about it.
- **What a command would do:** end it with `sh -s -- --dry-run`, with the same settings before `sh` and the same `--version`
  after it. It says what each step would do, and fails if the real command would refuse.

`install.sh` has both too, and so does `install.ps1`, whose `--help` shows how to give it an option.

#### Good to know
- **Running it again is safe.** It adds what is missing and leaves the rest alone. An address or a version that you name, and
  that differs from what is there, is changed to match. It backs up before a new version, and refuses an older one that it
  can tell is older.
- **The account:** Squeryl runs under an account called `squeryl`. For another name, put `SQUERYL_ACCOUNT=<name>` before `sh`.
- **A second Squeryl on the same server:** run the same command with another account name. On a Hostinger server
  it gets an address of its own; on another, give it one.
- **Every setting, with commands to copy:** end the command with `sh -s -- --help` in place of `sh`. `install.sh` has the same.
- **Other programs on the same server** can have addresses too, through the same Traefik. To set up only Docker and Traefik,
  end the command with `sh -s -- --prepare-only` in place of `sh`.

#### What `server.sh` gives your server
- **Room for several programs.** One Traefik holds the web ports and sends each address to the program it belongs to, so
  Squeryl can share the server with a second Squeryl or with something else.
- **https without any work.** Each address gets its own certificate, and Traefik renews it.
- **Nothing public by accident.** Traefik serves only a program that asks for an address.
- **A check that it works.** It starts a small test container and opens it through Traefik, rather than trusting that Traefik
  is running.
- **Your changes are kept.** Traefik's settings are brought up to date when you run it again, unless you have edited them.
- **Test certificates, if you are practising.** With `SQUERYL_STAGING=1` before `sh`, every address on the server gets a test
  certificate. Browsers warn about those, but they don't use up the weekly limit on real ones.

**As a post-install script.** Many hosting providers can run a script as they make a server. Give them this one, under any
name you like, and the server is ready when you first sign in. With nobody there to answer questions, it sets up Docker and
Traefik and stops. Never put a license key or a password in such a script.

**What it leaves to you:** the DNS record for a domain of your own, your provider's firewall, the server's own updates, and
copies of your backups somewhere else.

## Update
Squeryl does not update by itself. When there is a new version, open **Terminal** (on Windows, **PowerShell**; on
Linux, a terminal) and run this, with the new version's number in place of `<version>`, and your Squeryl folder in
place of `~/Squeryl` if you chose another:

```sh
cd ~/Squeryl
./squeryl update <version>
```

If you were given a private version of Squeryl, run this instead, with the version you were given in place of
`<private-image-tag>`:

```sh
cd ~/Squeryl
./squeryl update <private-image-tag>
```

If someone gives you the web address of a Squeryl that already runs the version you want, your own Squeryl can look it up
and move to it, with that address in place of `https://squeryl.example.com`:

```sh
cd ~/Squeryl
./squeryl update \
  --url https://squeryl.example.com
```

(In PowerShell, put it all on one line, without the `\`.) `./squeryl update --latest` moves to the newest release instead.

If it answers that it could not download Squeryl `--url`, your Squeryl is from before it could do this, and nothing was
changed. Then [find the version](#finding-the-version) and give it to `./squeryl update` yourself.

Squeryl needs to be running (`./squeryl start` if it isn't). It backs up first, then moves to the new version, and your
data, settings and license carry over. `./squeryl status` shows which version you are on.

### Finding the version
To see which version a Squeryl runs, without updating anything, run this with its web address in place of
`https://squeryl.example.com`:

- **On a Mac or Linux:**

  ```sh
  curl -fsSL \
    https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/getVersionId.sh |
    sh -s -- \
    --url=https://squeryl.example.com
  ```

- **On Windows, in PowerShell:**

  ```powershell
  $get = 'https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/getVersionId.ps1'
  & ([scriptblock]::Create((irm $get))) `
    --url=https://squeryl.example.com
  ```

Without `--url=…`, either one prints the newest release. `--format=json` prints JSON, and `--help`
lists everything. They only look: nothing is changed.

### Going back
If the new version does not start, or you would rather stay on the one before, run:

```sh
cd ~/Squeryl
./squeryl rollback
```

This returns to the version you had before the last update. If that update changed how your data is stored, the data
goes back to the backup taken just before it, and anything added since is set aside.

## Uninstall
Open **Terminal** (on Windows, **PowerShell**; on Linux, a terminal) and run this, with your Squeryl folder in place of
`~/Squeryl` if you chose another:

```sh
cd ~/Squeryl
./squeryl uninstall
```

This stops Squeryl and removes it, but keeps all of its data, so `./squeryl start` brings it back just as it was.

### Deleting your data too
To delete Squeryl's data from this computer as well, run this instead, and type `delete` when it asks:

```sh
cd ~/Squeryl
./squeryl uninstall --delete-data
```

Your Brands, Campaigns, prompts, answers and sign-ins are deleted. The `backups` folder in your Squeryl folder stays, and your settings are
saved into it, so you can restore a backup on a new installation later; the uninstall prints the two commands for that.
Your license key keeps working: installing again sends a new code to your email.

To remove every last trace, after `--delete-data`:

1. Move your Squeryl folder (the `Squeryl` folder in your home folder, unless you chose another) to the Trash (on
   Windows, delete it in File Explorer), or on Linux run `rm -rf ~/Squeryl`. This deletes your backups too, so copy any
   you want to keep somewhere else first.
2. Delete Squeryl's image: in Docker Desktop, open **Images** and delete `ghcr.io/localseoguide/squeryl-tracker`. Or,
   on a Mac or Linux, run:

   ```sh
   docker images --format '{{.Repository}}:{{.Tag}}' \
     ghcr.io/localseoguide/squeryl-tracker |
     xargs docker image rm
   ```

Delete the folder only after `--delete-data`. Without it, Squeryl's data stays inside Docker, and the folder holds the
command that removes it.

## Need help?
Write to support@localseoguide.com.
