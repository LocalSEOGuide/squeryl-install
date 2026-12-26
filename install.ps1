# Installs Squeryl on this Windows computer. It needs only Docker Desktop and your license key, and it is short on
# purpose, so you can read it.
#
# What it does: looks up the current release, unless you name a version, checks Docker Desktop is installed, running and
# set to Linux containers, asks for your license key, checks that key with Squeryl's license service, makes a folder
# (Squeryl, in your home folder), downloads the Squeryl image, copies the real installer out of that image, and runs it.
# Nothing is installed outside that folder and Docker.
# Your key is kept in that folder and goes nowhere else. Run it in PowerShell, as yourself, not as an administrator:
#
#   irm https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.ps1 | iex
#
# The help below lists its options and settings, with examples. Save this file, then: .\install.ps1 --help
#
# It runs inside your own PowerShell window, so it never closes it: when something is wrong it says so and stops. It is
# written for Windows PowerShell 5.1, which every Windows 11 has, in plain ASCII, which that version reads safely.
& {
  $ErrorActionPreference = 'Stop'
  $ProgressPreference = 'SilentlyContinue'
  Set-StrictMode -Version 2.0

  $Release = ''   # the current release, such as 0.1.0: set here each time one is published. Empty means none yet.
  $Finder = 'https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/getVersionId.ps1'   # looks a version up
  $Dir = if ($env:SQUERYL_DIR) { $env:SQUERYL_DIR } else { Join-Path $HOME 'Squeryl' }
  $Source = if ($env:SQUERYL_IMAGE_SOURCE) { $env:SQUERYL_IMAGE_SOURCE } else { 'ghcr.io/squeryl-ai/squeryl-tracker' }   # where it downloads from
  $Service = if ($env:SQUERYL_LICENSE_SERVICE) { $env:SQUERYL_LICENSE_SERVICE } else { 'https://license.squeryl-ai.cloud/squeryl' }
  $Support = 'support@localseoguide.com'
  $Project = if ($env:SQUERYL_PROJECT) { $env:SQUERYL_PROJECT } else { 'squeryl' }
  $Why = @{ Text = '' }   # why a look-up found no version
  $OnWindows = ($PSVersionTable.PSEdition -eq 'Desktop') -or [bool](Get-Variable -Name IsWindows -ValueOnly -ErrorAction SilentlyContinue)
  $Utf8 = New-Object System.Text.UTF8Encoding $false
  $Arrow = [string][char]0x25B6
  $Cross = [string][char]0x274C
  $Dots = [string][char]0x2026
  try { [Console]::OutputEncoding = $Utf8 } catch { }
  try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }

  function Say([string]$Text) { Write-Host $Text }
  function Show-Help {
    Say @'
Installs Squeryl on this Windows computer.

It needs Docker Desktop and your license key. Run it in PowerShell, as yourself, not as an administrator.

HOW TO RUN IT
  irm https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.ps1 | iex

  Or download install.ps1, read it, and run:
  powershell -ExecutionPolicy Bypass -File .\install.ps1

  It installs the current release, unless you name another version.

OPTIONS
  --version=VERSION              Install this version, such as 1.2.3.
  --version=ADDRESS              Install the version that the Squeryl at this web address runs. Start it with https://
  --status                       Show what is on this computer: Docker and every Squeryl. It changes nothing.
  --dry-run                      Show what this command would do, with the settings you give it, and change nothing. It
                                 fails if the real one would refuse.
  --help                         Show this help.

SETTINGS
  Set any of these first, in the same PowerShell window. All are optional, and last until you close the window.

  $env:SQUERYL_DIR               The folder Squeryl goes in. Usually Squeryl, in your home folder.
                                 [Default: $HOME\Squeryl]
  $env:SQUERYL_PROJECT           Its name in Docker. Usually squeryl. A second Squeryl needs another name and another
                                 folder. Small letters, digits, - and _.
                                 [Default: squeryl]
  $env:SQUERYL_VERSION           The version to install, by its name only. --version overrides it, and takes an
                                 address too.
                                 [Default: the current release]
  $env:SQUERYL_LICENSE_KEY_FILE  A file holding your license key, instead of being asked for it.
                                 [Default: none, so it asks you]

  For testing Squeryl itself:
  $env:SQUERYL_IMAGE_SOURCE      Where Squeryl's image is downloaded from.
                                 [Default: ghcr.io/squeryl-ai/squeryl-tracker]
  $env:SQUERYL_LICENSE_SERVICE   The license service to use.
                                 [Default: https://license.squeryl-ai.cloud/squeryl]

EXAMPLES
  A version you were given, or the version another Squeryl runs:
    $get = 'https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.ps1'
    & ([scriptblock]::Create((irm $get))) --version=1.2.3
    & ([scriptblock]::Create((irm $get))) --version=https://squeryl.example.com

  In a folder of your choice:
    $env:SQUERYL_DIR = 'C:\Squeryl'
    irm https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.ps1 | iex

  A second Squeryl on the same computer, with every choice made:
    $env:SQUERYL_DIR = "$HOME\Squeryl-2"
    $env:SQUERYL_PROJECT = 'squeryl-2'
    $env:SQUERYL_LICENSE_KEY_FILE = "$HOME\squeryl-key.txt"
    $get = 'https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.ps1'
    & ([scriptblock]::Create((irm $get))) --version=1.2.3

  Any other option, without saving the file first (--status, --dry-run or --help):
    & ([scriptblock]::Create((irm https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.ps1))) --status

AFTERWARDS
  cd ~\Squeryl; ./squeryl help     (or the folder you chose)

More: https://github.com/LocalSEOGuide/squeryl-install
'@
  }
  # A stop, not an exit: an exit would close the window this runs in, before anyone could read why.
  function Fail([string]$Text) { throw (New-Object System.OperationCanceledException $Text) }
  function Docker-Quiet {   # docker, its error output dropped; $LASTEXITCODE says how it went
    $ErrorActionPreference = 'Continue'
    & docker @args 2>$null
  }
  function Field($Object, [string]$Name) {
    if ($null -eq $Object -or $Object -is [string]) { return '' }
    $f = $Object.PSObject.Properties[$Name]
    if ($null -eq $f -or $null -eq $f.Value) { return '' }
    return [string]$f.Value
  }
  function Plan([string]$What, [string]$Text) { Say ('{0,-9} {1}' -f $What, $Text) }   # a line of --status or --dry-run
  function Env-Value([string]$File, [string]$Name) {
    foreach ($line in [IO.File]::ReadAllLines($File)) { if ($line.StartsWith("$Name=")) { return $line.Substring($Name.Length + 1) } }
    return ''
  }
  function Find-Docker {   # Docker Desktop's own folder, for a window opened before it was installed
    if ($OnWindows) {
      $bin = Join-Path $env:ProgramFiles 'Docker\Docker\resources\bin'
      if (-not (Get-Command docker -ErrorAction SilentlyContinue) -and (Test-Path -LiteralPath $bin)) { $env:PATH = $env:PATH + ';' + $bin }
    }
    return [bool](Get-Command docker -ErrorAction SilentlyContinue)
  }
  function Show-Status {   # it only looks: Docker is not started, and nothing is written
    if (-not (Find-Docker)) { Plan 'Docker' 'not installed, so there is no Squeryl here'; return }
    Docker-Quiet info | Out-Null
    if ($LASTEXITCODE -ne 0) { Plan 'Docker' "not running, so what is here can't be listed"; return }
    Plan 'Docker' (((Docker-Quiet version --format '{{.Server.Version}}') -join '') + ', running')
    $rows = @()
    foreach ($id in @(Docker-Quiet ps -aq --filter 'label=com.docker.compose.service=web')) {
      if (-not $id) { continue }
      $c = @((Docker-Quiet inspect $id) -join "`n" | ConvertFrom-Json)[0]
      $folder = Field $c.Config.Labels 'com.docker.compose.project.working_dir'
      if (-not $folder -or -not (Test-Path -LiteralPath (Join-Path $folder '.env'))) { continue }
      if ($c.Config.Image -notmatch '/squeryl-tracker:' -and -not (Test-Path -LiteralPath (Join-Path $folder 'squeryl.cmd'))) { continue }
      $file = Join-Path $folder '.env'
      $rows += , @((Field $c.Config.Labels 'com.docker.compose.project'), (Env-Value $file 'PS_IMAGE_TAG'), ('http://localhost:' + (Env-Value $file 'PS_PORT')), $folder, $c.State.Status)
    }
    if (-not $rows.Count) { Plan 'Squeryl' 'none here'; return }
    $rows = @($rows | Sort-Object { $_[0] })
    Plan 'Squeryl' "$($rows.Count) here"
    Say ''
    $lines = @(, @('SQUERYL_PROJECT', 'SQUERYL_VERSION', 'ADDRESS', 'SQUERYL_DIR')) + $rows
    $wide = foreach ($i in 0..2) { ($lines | ForEach-Object { $_[$i].Length } | Measure-Object -Maximum).Maximum }
    foreach ($l in $lines) { Say ('  ' + $l[0].PadRight($wide[0]) + '  ' + $l[1].PadRight($wide[1]) + '  ' + $l[2].PadRight($wide[2]) + '  ' + $l[3]) }
    $stopped = @($rows | Where-Object { $_[4] -ne 'running' })
    if ($stopped.Count) { Say '' }
    foreach ($r in $stopped) { Say "  $($r[0]) is not running." }
    Say ''
    Say 'For more info:'
    Say ''
    foreach ($r in $rows) { Say "  cd `"$($r[3])`"; ./squeryl status" }
  }
  function Look-Up([string]$Asked) {   # --latest or --url=ADDRESS: the version getVersionId.ps1 prints for that, or $null with why in $Why.Text
    $Why.Text = 'Could not look up which version to install. Check that this computer is online and try again.'
    try { $code = [string](Invoke-RestMethod -Uri $Finder -TimeoutSec 15 -UseBasicParsing) } catch { return $null }
    # In a PowerShell session of its own, so nothing it sets or ends reaches this one. It writes a problem to the error output.
    $stderr = [Console]::Error
    $problem = New-Object IO.StringWriter
    $session = [powershell]::Create()
    try {
      [Console]::SetError($problem)
      $found = @($session.AddScript($code).AddArgument($Asked).Invoke())
    } finally { [Console]::SetError($stderr); $session.Dispose() }
    if ($found.Count) { return [string]$found[-1] }
    $said = $problem.ToString().Split("`n")[0].Trim()
    if ($said) { $Why.Text = $said.TrimStart($Cross[0], ' ') }
    return $null
  }
  function Registry-Of([string]$Address) {   # the name a Docker login file uses for the registry in this image address
    $first = $Address.Split('/')[0]
    if ($first -eq 'docker.io' -or $first -eq 'index.docker.io') { return 'https://index.docker.io/v1/' }
    if ($first.Contains('.') -or $first.Contains(':') -or $first -eq 'localhost') { return $first }
    return 'https://index.docker.io/v1/'   # no registry named: Docker Hub
  }

  $pushed = $false
  try {
    $dryRun = $false
    $status = $false
    $wanted = ''
    for ($i = 0; $i -lt $args.Count; $i++) {
      $option = [string]$args[$i]
      $next = if ($i + 1 -lt $args.Count) { [string]$args[$i + 1] } else { '' }
      if (@('-h', '-help', '--help', 'help') -contains $option) { Show-Help; $global:LASTEXITCODE = 0; return }
      elseif ($option -cmatch '^--version=.') {
        $wanted = $option.Substring(10)
        # Run as a file, PowerShell cuts --version=https://NAME in two at the colon, so what follows belongs to it.
        if ($next -and -not $next.StartsWith('-')) { $wanted = $wanted.TrimEnd(':') + ':' + $next; $i++ }
      }
      elseif ($option -ceq '--version' -and $next -and -not $next.StartsWith('-')) { $wanted = $next; $i++ }
      elseif (@('--version', '--version=') -ccontains $option) {
        Fail 'Say which version: --version=1.2.3, or --version=https://squeryl.example.com for the one that Squeryl runs.'
      }
      elseif ($option -eq '--status') { $status = $true }
      elseif ($option -eq '--dry-run') { $dryRun = $true }
      else { Fail "install.ps1 does not understand $option. To see what it can do: .\install.ps1 --help" }
    }
    if ($status) { Show-Status; $global:LASTEXITCODE = 0; return }

    # Which version: the one --version names, else SQUERYL_VERSION, else the current release. This comes before anything
    # else, and before asking for a key, because until the first release there is nothing to install.
    $Version = [string]$env:SQUERYL_VERSION
    if ($wanted -match '[/:]') {   # a web address: no version has either in its name
      $Version = Look-Up "--url=$wanted"
      if (-not $Version) { Fail $Why.Text }
      Say "$Arrow The Squeryl at $wanted runs $Version"
    }
    elseif ($wanted) { $Version = $wanted }   # exactly as given
    if (-not $Version) {
      $Version = Look-Up '--latest'
      if (-not $Version -and $Release) {
        $Version = $Release
        Say "Could not look up the current release, so this is the one this copy of install.ps1 names: $Version."
      }
      if (-not $Version) {
        if ($Why.Text -notmatch 'released yet') { Fail $Why.Text }
        Say "Squeryl isn't ready to install yet, so nothing was changed on this computer."
        Say "Write to $Support and we'll let you know when it is."
        $global:LASTEXITCODE = 1
        return
      }
    }
    $Image = "ghcr.io/localseoguide/squeryl-tracker:$Version"     # what the image is called on this computer, wherever it came from

    # This is the Windows installer. A Mac or Linux has install.sh; only the rehearsal runs this one elsewhere.
    if (-not $OnWindows -and $env:SQUERYL_PS_ON_UNIX -ne '1') {
      Fail 'This installer is for Windows. On a Mac or Linux, follow https://github.com/LocalSEOGuide/squeryl-install instead.'
    }

    # Windows uses Docker Desktop, which runs Squeryl's Linux image in a small Linux of its own.
    if (-not (Find-Docker)) {
      Fail 'Docker Desktop is not installed. Get it from https://www.docker.com/products/docker-desktop/, open it once, then run this again.'
    }
    Docker-Quiet info | Out-Null
    if ($LASTEXITCODE -ne 0) {
      if ($dryRun) {
        Plan 'Docker' "not running. It would be started, and the rest can't be known until it is"
        Say ''
        Say 'Nothing was changed.'
        $global:LASTEXITCODE = 0
        return
      }
      Say "$Arrow Starting Docker Desktop$Dots"
      if ($OnWindows) {
        $app = Join-Path $env:ProgramFiles 'Docker\Docker\Docker Desktop.exe'
        if (Test-Path -LiteralPath $app) { Start-Process -FilePath $app | Out-Null }
      }
      $tries = 0
      while ($true) {
        Docker-Quiet info | Out-Null
        if ($LASTEXITCODE -eq 0) { break }
        $tries++
        if ($tries -gt 90) { Fail 'Docker Desktop did not start within three minutes. Open it, wait until it says it is running, then run this again.' }
        Start-Sleep -Seconds 2
      }
    }
    Docker-Quiet compose version | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail 'Docker Compose is missing. Update Docker Desktop to the current version, then run this again.' }
    if (((Docker-Quiet version --format '{{.Server.Os}}') -join '') -eq 'windows') {
      Fail 'Docker Desktop is set to run Windows containers, and Squeryl needs Linux containers. Right-click the Docker icon near the clock, choose "Switch to Linux containers", then run this again.'
    }
    # Squeryl's image is published for 64-bit Intel or AMD (amd64) and 64-bit ARM (arm64) computers.
    $arch = (Docker-Quiet version --format '{{.Server.Arch}}') -join ''
    if ($arch -and $arch -ne 'amd64' -and $arch -ne 'arm64') { Fail "Squeryl runs on 64-bit Intel, AMD or ARM computers, and Docker here says this one is $arch." }

    if (Test-Path -LiteralPath (Join-Path $Dir '.env')) { Fail "Squeryl is already installed in $Dir. See how it is doing with: cd `"$Dir`"; ./squeryl status" }
    $label = "label=com.docker.compose.project=$Project"
    $ids = @(Docker-Quiet ps -aq --filter $label)
    if (($ids -join '') + ((Docker-Quiet volume ls -q --filter $label) -join '')) {
      # Its containers say which folder it was installed in, wherever that is; once only its data is left, nothing does.
      # Read from docker inspect, because a --format template needs a double quote that Windows PowerShell would split.
      $other = ''
      if ($ids.Count -and $ids[0]) { try { $other = [string](((Docker-Quiet inspect $ids[0]) -join "`n" | ConvertFrom-Json)[0].Config.Labels.'com.docker.compose.project.working_dir') } catch { } }
      if ($other) { Fail "Squeryl is already installed on this computer, in $other, and one computer takes one installation. See how it is doing with: cd `"$other`"; ./squeryl status" }
      Fail 'Squeryl is already installed on this computer, and one computer takes one installation. Run ./squeryl status in its folder to see how it is doing.'
    }

    if ($dryRun) {   # everything above is what the real one checks too, and stops at
      Plan 'Docker' 'already here, nothing to do'
      Plan 'Squeryl' "$Version would be installed in $Dir, as $Project"
      Docker-Quiet image inspect $Image | Out-Null
      if ($LASTEXITCODE -eq 0) { Plan '' 'It is already downloaded' }
      else { Plan '' "It would be downloaded first. Whether that works can't be known until then" }
      if (-not $env:SQUERYL_LICENSE_KEY_FILE) { Plan '' 'It would ask for your license key, and check it' }
      elseif (Test-Path -LiteralPath $env:SQUERYL_LICENSE_KEY_FILE -PathType Leaf) { Plan '' "It would check the license key in $env:SQUERYL_LICENSE_KEY_FILE" }
      else { Fail "Cannot read $env:SQUERYL_LICENSE_KEY_FILE." }
      Say ''
      Say 'Nothing was changed.'
      $global:LASTEXITCODE = 0
      return
    }

    if ($env:SQUERYL_LICENSE_KEY_FILE) {
      if (-not (Test-Path -LiteralPath $env:SQUERYL_LICENSE_KEY_FILE -PathType Leaf)) { Fail "Cannot read $env:SQUERYL_LICENSE_KEY_FILE." }
      $key = (Get-Content -Raw -LiteralPath $env:SQUERYL_LICENSE_KEY_FILE) -replace '\s', ''
    } elseif (-not [Console]::IsInputRedirected) {
      $key = (Read-Host 'Your license key, from the email it came in') -replace '\s', ''
    } else {
      Fail 'There is no window to ask for your license key in. Save it in a file, and run this again with $env:SQUERYL_LICENSE_KEY_FILE set to that file.'
    }
    if ($key -cnotmatch '^[A-Za-z0-9-]+$') { Fail 'That does not look like a license key. Copy it again from the email it came in.' }

    Say "$Arrow Checking your license key$Dots"
    try {
      $body = Invoke-RestMethod -Method Post -Uri "$Service/download" -ContentType 'application/json' -Body ('{"key":"' + $key + '"}') -TimeoutSec 30 -UseBasicParsing
    } catch {
      $response = $null
      if ($_.Exception.PSObject.Properties['Response']) { $response = $_.Exception.Response }
      if ($null -eq $response) { Fail "Could not reach the license service. Check that this computer is online and try again. If it keeps happening, write to $Support." }
      $reason = ''
      if ($_.ErrorDetails -and $_.ErrorDetails.Message) { try { $reason = Field ($_.ErrorDetails.Message | ConvertFrom-Json) 'error' } catch { } }
      if (-not $reason) { $reason = "The license service answered $([int]$response.StatusCode). Please try again shortly, or write to $Support." }
      Fail $reason
    }
    if ($body -is [string] -and $body.Trim()) { $body = $body | ConvertFrom-Json }

    New-Item -ItemType Directory -Force -Path $Dir | Out-Null
    Push-Location -LiteralPath $Dir
    $pushed = $true

    Docker-Quiet image inspect $Image | Out-Null
    if ($LASTEXITCODE -ne 0) {
      Say "$Arrow Downloading Squeryl $Version. The first time, this can take a few minutes$Dots"
      $user = Field $body 'user'
      $token = Field $body 'token'
      # A throwaway Docker login, used for this one download, so the read token stays nowhere on this computer. It
      # starts with no record of which Docker this computer uses, so it is told.
      $login = $null
      $hadHost = Test-Path Env:DOCKER_HOST
      $oldHost = $env:DOCKER_HOST
      if ($token) {
        $dockerHost = (Docker-Quiet context inspect --format '{{.Endpoints.docker.Host}}') -join ''
        $login = Join-Path ([IO.Path]::GetTempPath()) ('squeryl-login-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $login | Out-Null
        $auth = [Convert]::ToBase64String($Utf8.GetBytes($user + ':' + $token))
        [IO.File]::WriteAllText((Join-Path $login 'config.json'), ('{"auths":{"' + (Registry-Of $Source) + '":{"auth":"' + $auth + '"}}}' + "`n"), $Utf8)
        if ($dockerHost) { $env:DOCKER_HOST = $dockerHost }
      }
      $ErrorActionPreference = 'Continue'
      if ($login) { & docker --config $login pull "${Source}:$Version" 2>&1 | ForEach-Object { "$_" } | Out-Host }
      else { & docker pull "${Source}:$Version" 2>&1 | ForEach-Object { "$_" } | Out-Host }
      $pulled = $LASTEXITCODE
      $ErrorActionPreference = 'Stop'
      if ($hadHost) { $env:DOCKER_HOST = $oldHost } else { Remove-Item Env:DOCKER_HOST -ErrorAction SilentlyContinue }
      if ($login) { Remove-Item -LiteralPath $login -Recurse -Force }
      if ($pulled -ne 0) { Fail "Could not download Squeryl $Version. Check that this computer is online. If it keeps happening, write to $Support." }
      # One name on this computer, wherever it came from, so the installer need not know where that was.
      if ("${Source}:$Version" -ne $Image) {
        Docker-Quiet tag "${Source}:$Version" $Image | Out-Null
        Docker-Quiet image rm "${Source}:$Version" | Out-Null
      }
    }

    # The real installer travels inside the image, so it always matches the version it installs. docker cp, so its
    # bytes arrive exactly as they are.
    $container = (Docker-Quiet create $Image) -join ''
    $copied = ($LASTEXITCODE -eq 0) -and [bool]$container
    if ($copied) {
      foreach ($file in @('squeryl-windows.ps1', 'squeryl.cmd', 'compose.yaml', 'README.md')) {
        Docker-Quiet cp "${container}:/app/install/$file" $file | Out-Null
        if ($LASTEXITCODE -ne 0) { $copied = $false }
      }
      Docker-Quiet rm $container | Out-Null
    }
    if (-not $copied) { Fail "Squeryl $Version does not carry its Windows installer, so nothing was installed." }

    Say "$Arrow Installing Squeryl $Version in $Dir"
    $keyFile = Join-Path $Dir '.license-key'
    [IO.File]::WriteAllText($keyFile, "$key`n", $Utf8)
    # The installer runs as a program of its own, in the PowerShell this is, past Windows' policy on running scripts.
    $shell = (Get-Process -Id $PID).Path
    $ErrorActionPreference = 'Continue'
    & $shell -NoLogo -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Dir 'squeryl-windows.ps1') install --version $Version --key-file $keyFile
    $result = $LASTEXITCODE
    Remove-Item -LiteralPath $keyFile -Force -ErrorAction SilentlyContinue
    $global:LASTEXITCODE = $result
  } catch [System.OperationCanceledException] {
    [Console]::Error.WriteLine("$Cross " + $_.Exception.Message)
    $global:LASTEXITCODE = 1
  } finally {
    if ($pushed) { Pop-Location }
  }
} @args
# Saved to a file and run with -File, as an assistant does, the result is this script's exit code too.
if ($PSCommandPath) { exit $global:LASTEXITCODE }
