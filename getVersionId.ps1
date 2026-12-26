# Prints the current release of Squeryl, or the version an installation runs. It reads one web page and changes nothing.
#
#   & ([scriptblock]::Create((irm <address of this file>))) --url=https://squeryl.example.com
#
# The help below lists its options, with examples. Save this file, then: .\getVersionId.ps1 --help
#
# The Windows twin of getVersionId.sh. It runs inside your own PowerShell window, so it never closes it. It is written for
# Windows PowerShell 5.1, which every Windows 11 has, in plain ASCII, which that version reads safely.
& {
  $ErrorActionPreference = 'Stop'
  $ProgressPreference = 'SilentlyContinue'
  Set-StrictMode -Version 2.0

  $Starter = 'https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/install.sh'   # its RELEASE line names the current release
  try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false } catch { }

  function Show-Help {
    Write-Output @'
Prints the current release of Squeryl, or the version an installation runs, to use where a version is asked for.

It only looks: it changes nothing, here or there, and needs no license key or sign-in.

HOW TO RUN IT
  & ([scriptblock]::Create((irm https://raw.githubusercontent.com/LocalSEOGuide/squeryl-install/main/getVersionId.ps1))) --url=https://squeryl.example.com

  Or download getVersionId.ps1, read it, and run:
  powershell -ExecutionPolicy Bypass -File .\getVersionId.ps1 --url=https://squeryl.example.com

OPTIONS
  With none, it prints the current release.

  --url=ADDRESS             The web address of the Squeryl to ask. Any page's address will do.
  --latest                  The current release: the one install.ps1 installs when you name no version. The same as no option.
  --format=txt|json         txt prints the version alone. json prints it with the address it came from.
                            [Default: txt]
  --help                    Show this help.

EXAMPLES
  The current release:
    .\getVersionId.ps1

  The version a Squeryl runs:
    .\getVersionId.ps1 --url=https://squeryl.example.com

  The same as JSON:
    .\getVersionId.ps1 --url=https://squeryl.example.com --format=json

WHAT TO DO WITH IT
  Update a Squeryl you already have:   cd ~\Squeryl; ./squeryl update --version=VERSION
  Install that version:                .\install.ps1 --version=VERSION

  Both can also take the address themselves, and look the version up:
    cd ~\Squeryl; ./squeryl update --version=https://squeryl.example.com
    .\install.ps1 --version=https://squeryl.example.com

  With no --version, both use the current release.

More: https://github.com/LocalSEOGuide/squeryl-install
'@
  }
  # A stop, not an exit: an exit would close the window this runs in, before anyone could read why.
  function Fail([string]$Text) { throw (New-Object System.OperationCanceledException $Text) }
  # Could this name a version? It came from another computer, so nothing else is passed on.
  function Is-Version([string]$Text) { return ($Text -cmatch '\A[A-Za-z0-9_][A-Za-z0-9_.-]{0,127}\z') }
  function Fetch([string]$Address) {   # what is at a web address, or $null when nothing good answers
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }
    try { return Invoke-RestMethod -Uri $Address -TimeoutSec 15 -UseBasicParsing } catch { return $null }
  }

  try {
    $url = ''; $latest = $false; $format = 'txt'
    for ($i = 0; $i -lt $args.Count; $i++) {
      $option = [string]$args[$i]
      $next = if ($i + 1 -lt $args.Count) { [string]$args[$i + 1] } else { '' }
      if (@('-h', '-help', '--help', 'help') -contains $option) { Show-Help; $global:LASTEXITCODE = 0; return }
      elseif ($option -cmatch '^--url=.') {
        $url = $option.Substring(6)
        # Run as a file, PowerShell cuts --url=https://NAME in two at the colon, so what follows belongs to it.
        if ($next -and -not $next.StartsWith('-')) { $url = $url.TrimEnd(':') + ':' + $next; $i++ }
      }
      elseif ($option -ceq '--url') { if (-not $next) { Fail 'Say which address: --url=https://squeryl.example.com' }; $url = $next; $i++ }
      elseif ($option -ceq '--latest') { $latest = $true }
      elseif (@('--format=txt', '--format=json') -ccontains $option) { $format = $option.Substring(9) }
      elseif ($option -ceq '--format' -and @('txt', 'json') -ccontains $next) { $format = $next; $i++ }
      elseif ($option -clike '--format*') { Fail 'Choose --format=txt or --format=json.' }
      else { Fail "getVersionId.ps1 does not understand $option." }
    }
    if ($url -and $latest) { Fail 'Give --url or --latest, not both.' }
    if (-not $url) { $latest = $true }   # with no address, the current release

    if ($latest) {
      $answer = Fetch $Starter
      if ($null -eq $answer) { Fail 'Could not look up the current release. Check that this computer is online and try again.' }
      $version = [regex]::Match([string]$answer, '(?m)^RELEASE="([^"]*)"').Groups[1].Value
      if (-not $version) { Fail 'No version of Squeryl has been released yet. To get the one another Squeryl runs, use --url=https://squeryl.example.com with its address.' }
      if (-not (Is-Version $version)) { Fail 'Could not read the current release. Write to support@localseoguide.com.' }
    } else {
      if ($url -notmatch '^https?://') { if ($url -match '^(localhost|127\.0\.0\.1)') { $url = "http://$url" } else { $url = "https://$url" } }
      $asked = $url
      $url = $url -replace '^(https?://[^/?#]*).*$', '$1'   # its pages all share one Squeryl
      if ($url -notmatch '\Ahttps?://[A-Za-z0-9.-]+(:[0-9]+)?\z') { Fail "That does not look like a web address: $asked" }
      $answer = Fetch "$url/healthz"
      if ($null -eq $answer) { Fail "No Squeryl answered at $url. Check the address, and that this computer is online." }
      $version = ''
      if ($answer -isnot [string] -and $answer.PSObject.Properties['version']) { $version = [string]$answer.version }
      if (-not (Is-Version $version)) { Fail "$url does not say which version of Squeryl it runs." }
    }

    # Write-Output, not Write-Host, so the version can go into a variable or a pipe.
    if ($format -eq 'txt') { Write-Output $version }
    elseif ($latest) { Write-Output ('{"version": "' + $version + '"}') }
    else { Write-Output ('{"version": "' + $version + '", "url": "' + $url + '"}') }
    $global:LASTEXITCODE = 0
  } catch [System.OperationCanceledException] {
    [Console]::Error.WriteLine([string][char]0x274C + ' ' + $_.Exception.Message)
    # Always where to read how to use this, too.
    if ($PSCommandPath) { [Console]::Error.WriteLine('   For how to use it, with examples: .\getVersionId.ps1 --help') }
    else { [Console]::Error.WriteLine('   For how to use it, with examples, run the same command with --help as its only option.') }
    $global:LASTEXITCODE = 1
  }
} @args
# Saved to a file and run with -File, as an assistant does, the result is this script's exit code too.
if ($PSCommandPath) { exit $global:LASTEXITCODE }
