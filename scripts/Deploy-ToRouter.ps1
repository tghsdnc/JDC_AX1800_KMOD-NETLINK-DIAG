<#
.SYNOPSIS
  Install the cloud-built kmod-netlink-diag .apk on the router over SSH (key auth).

.EXAMPLE
  .\scripts\Deploy-ToRouter.ps1                          # latest Release of this repo via gh
  .\scripts\Deploy-ToRouter.ps1 -ApkPath .\kmod-netlink-diag-6.12.103-r1.apk
#>
param(
    [string]$Router       = 'root@192.168.0.1',
    [string]$Repo         = '',   # owner/name; empty = detect from git remote
    [string]$ApkPath      = '',   # local .apk; empty = download from latest Release
    [string]$IdentityFile = ''    # optional private key; empty = ssh default / agent
)

$ErrorActionPreference = 'Stop'

$sshOpts = @('-o', 'BatchMode=yes', '-o', 'ConnectTimeout=8')
if ($IdentityFile) { $sshOpts += @('-i', $IdentityFile) }

if (-not $ApkPath) {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
        throw 'gh not found. Install GitHub CLI or pass -ApkPath.'
    }
    $dl = Join-Path $env:TEMP 'kmod-netlink-diag'
    Remove-Item $dl -Recurse -Force -ErrorAction SilentlyContinue
    New-Item $dl -ItemType Directory | Out-Null
    $ghArgs = @('release', 'download', '--pattern', 'kmod-netlink-diag*.apk', '--dir', $dl)
    if ($Repo) { $ghArgs += @('--repo', $Repo) }
    & gh @ghArgs
    $ApkPath = (Get-ChildItem $dl -Filter *.apk | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
}
if (-not (Test-Path $ApkPath)) { throw "apk not found: $ApkPath" }
$apkName = Split-Path $ApkPath -Leaf
Write-Host "Package : $apkName"

# ssh -n keeps ssh from reading the console's stdin
Write-Host "Kernel on router:"
& ssh -n @sshOpts $Router 'uname -r; for m in /lib/modules/*/inet_diag.ko; do strings "$m" | grep ^vermagic=; done'

Write-Host "Uploading..."
& scp @sshOpts $ApkPath "${Router}:/tmp/$apkName"
if ($LASTEXITCODE) { throw 'scp failed' }

Write-Host "Installing..."
& ssh -n @sshOpts $Router "apk add --allow-untrusted /tmp/$apkName && rm -f /tmp/$apkName && modprobe netlink_diag && lsmod | grep netlink_diag"
if ($LASTEXITCODE) { throw 'install / modprobe failed (check: dmesg | tail)' }

Write-Host 'Done.'
