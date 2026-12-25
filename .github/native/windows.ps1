# Run only on a clean disposable VM, once per installer. No downloads or user accounts needed.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('x86','x64')][string]$Arch,
    [Parameter(Mandatory)][ValidateSet('msi','exe')][string]$Format,
    [switch]$RequireNative32
)
$ErrorActionPreference = 'Stop'
$os64 = [Environment]::Is64BitOperatingSystem
if ($RequireNative32 -and $os64) { throw 'A native 32-bit operating system is required.' }
if (!$os64 -and $Arch -ne 'x86') { throw 'This system requires an x86 installer.' }
if ($os64 -and ![Environment]::Is64BitProcess) { throw 'Run this test using a native PowerShell process.' }
if (!(New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Administrator required on a clean VM.' }
Write-Output ("Windows {0} / OS {1} bits / package {2} {3}" -f [Environment]::OSVersion.Version, ([IntPtr]::Size*8), $Arch, $Format)
$setup = (Resolve-Path -LiteralPath "./midan.$Format").Path
$python = (Get-Command python.exe -CommandType Application | Select-Object -First 1).Source
$smoke = (Resolve-Path -LiteralPath './smoke.py').Path
$dataDir = Join-Path ([Environment]::GetFolderPath('CommonApplicationData')) 'Midan'
$baseDir = if ($Arch -eq 'x86' -and $os64) {[Environment]::GetFolderPath('ProgramFilesX86')} else {[Environment]::GetFolderPath('ProgramFiles')}
$appDir = Join-Path $baseDir 'Midan'
$launcher = Join-Path $appDir 'Midan.exe'
$runtime = Join-Path $appDir 'node.exe'
$links = @(
    (Join-Path ([Environment]::GetFolderPath('CommonDesktopDirectory')) 'Midan.lnk'),
    (Join-Path ([Environment]::GetFolderPath('CommonPrograms')) 'Midan.lnk')
)
if (Get-Service -Name Midan -ErrorAction SilentlyContinue) { throw 'Existing Midan service. Refusing to test on this system.' }
foreach ($entry in @($dataDir,$appDir)+$links) {
    if (Test-Path -LiteralPath $entry) { throw 'Existing Midan files. Refusing to test on this system.' }
}

function Invoke-MidanSetup([switch]$Remove) {
    $action = if ($Remove) {'uninstall'} else {'install'}
    $log = Join-Path (Get-Location) "setup-$action.log"
    if ($Format -eq 'msi') {
        $program = Join-Path $env:SystemRoot 'System32\msiexec.exe'
        $op = if ($Remove) {'/x'} else {'/i'}
        $arguments = "$op ""$setup"" /qn /norestart /L*v ""$log"""
    } else {
        $program = $setup
        $arguments = "/$action /quiet /norestart /log ""$log"""
    }
    $job = Start-Process -FilePath $program -ArgumentList $arguments -PassThru -Wait -WindowStyle Hidden
    if ($job.ExitCode -ne 0) {
        Get-ChildItem -File -Filter "setup-$action*.log" | ForEach-Object {
            Select-String -LiteralPath $_.FullName -Pattern 'Error [0-9]|Return value 3|failed to start|Midan requires|Another Midan|existing Midan service' |
                Select-Object -Last 10 | ForEach-Object { Write-Output $_.Line }
        }
        throw "Midan $action failed, exit $($job.ExitCode)"
    }
    Write-Output "Midan $action succeeded"
}

function Confirm-MidanReady {
    $service = Get-CimInstance -ClassName Win32_Service -Filter "Name='Midan'"
    if ($service.State -ne 'Running' -or $service.StartMode -ne 'Auto' -or $service.PathName.Trim('"') -ne $launcher -or $service.StartName -ne 'NT AUTHORITY\LocalService') {
        throw 'Unexpected service state, startup mode, path or account.'
    }
    $child = Get-CimInstance -ClassName Win32_Process -Filter "ParentProcessId=$($service.ProcessId) AND Name='node.exe'"
    if ($child.ExecutablePath -ne $runtime) { throw 'Missing or unexpected service runtime.' }
    for ($attempt=0; $attempt -lt 45; $attempt++) {
        try {
            $r = Invoke-WebRequest -Uri 'http://127.0.0.1:8341/' -TimeoutSec 3 -UseBasicParsing
            if ($r.StatusCode -eq 200) { return }
        } catch { Start-Sleep -Seconds 1 }
    }
    throw 'Installed service never became ready.'
}

Invoke-MidanSetup
Confirm-MidanReady
$machine = if ($Arch -eq 'x86') {0x014c} else {0x8664}
foreach ($binary in $launcher,$runtime) {
    $reader = [IO.BinaryReader]::new([IO.File]::OpenRead($binary))
    try {
        $reader.BaseStream.Position = 60
        $reader.BaseStream.Position = $reader.ReadInt32()
        if ($reader.ReadUInt32() -ne 0x4550 -or $reader.ReadUInt16() -ne $machine) { throw 'Unexpected installed PE architecture.' }
    } finally { $reader.Dispose() }
}
$ws = New-Object -ComObject WScript.Shell
foreach ($link in $links) {
    $item = Get-Item -LiteralPath $link -Force
    if ($item.Attributes -band [IO.FileAttributes]::Hidden) { throw 'Hidden Midan shortcut.' }
    $shortcut = $ws.CreateShortcut($link)
    if ($shortcut.Arguments -ne '--open') { throw 'Invalid shortcut action.' }
    $icon = [Environment]::ExpandEnvironmentVariables(($shortcut.IconLocation -replace ',\s*0$','').Trim('"'))
    if (!$icon -or !(Test-Path -LiteralPath $icon -PathType Leaf)) { throw 'Missing shortcut icon.' }
    if ((Get-FileHash -LiteralPath $icon -Algorithm SHA256).Hash -ne '7B58B1E28BB66D39E12B12BEF82B691B3A6DD3C322FDCEEF940DEC88CC25472E') { throw 'Shortcut icon does not match the Midan brand.' }
}
Write-Output 'Verified service, architecture, desktop and Start menu shortcuts and icons.'
& $python $smoke create
if ($LASTEXITCODE -ne 0) { throw 'Setup and project creation failed.' }
Restart-Service -Name Midan
Confirm-MidanReady
& $python $smoke verify
if ($LASTEXITCODE -ne 0) { throw 'Project persistence check failed.' }
Stop-Service -Name Midan
$before = @{}
foreach ($name in 'company.sqlite','identity\installation.sqlite','recovery.json') {
    $before[$name] = (Get-FileHash -LiteralPath (Join-Path $dataDir $name) -Algorithm SHA256).Hash
}
Invoke-MidanSetup -Remove
if (Get-Service -Name Midan -ErrorAction SilentlyContinue) { throw 'Uninstall left a service.' }
foreach ($path in @($launcher,$runtime)+$links) {
    if (Test-Path -LiteralPath $path) { throw 'Uninstall left a shortcut or executable.' }
}
foreach ($name in $before.Keys) {
    if ((Get-FileHash -LiteralPath (Join-Path $dataDir $name) -Algorithm SHA256).Hash -ne $before[$name]) { throw 'Stored customer state changed on uninstall.' }
}
Write-Output 'Removal preserved the company database, installation identity and recovery settings.'

Invoke-MidanSetup
Confirm-MidanReady
& $python $smoke verify
if ($LASTEXITCODE -ne 0) {throw 'Reinstallation did not preserve state'}
Write-Output 'Reinstall retained login, license and project.'
Invoke-MidanSetup -Remove
