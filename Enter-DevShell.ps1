[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if (-not (Test-Path $vswhere)) {
    throw 'Build Tools discovery is unavailable. Run Install-DevTools.ps1 first.'
}
$installation = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $installation) {
    throw 'The MSVC compiler was not found. Run Install-DevTools.ps1 first.'
}
$devCmd = Join-Path $installation 'Common7\Tools\VsDevCmd.bat'
if (-not (Test-Path $devCmd)) {
    throw "Developer environment script not found: $devCmd"
}

$discoveryDirectory = Split-Path $vswhere -Parent
if (($env:Path -split ';') -notcontains $discoveryDirectory) {
    $env:Path = "$discoveryDirectory;$env:Path"
}
$command = "call `"$devCmd`" -no_logo -arch=x64 -host_arch=x64 >nul && set"
$environment = & $env:ComSpec /d /s /c $command
if ($LASTEXITCODE -ne 0) {
    throw "Could not initialize the MSVC environment (exit code $LASTEXITCODE)."
}
foreach ($line in $environment) {
    if ($line -match '^([^=]+)=(.*)$') {
        [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process')
    }
}
$cargoBin = Join-Path $env:USERPROFILE '.cargo\bin'
if ((Test-Path $cargoBin) -and ($env:Path -split ';') -notcontains $cargoBin) {
    $env:Path = "$cargoBin;$env:Path"
}
Get-Command cl.exe, link.exe -ErrorAction Stop | Out-Null
if (-not $env:WindowsSdkDir -or -not $env:WindowsSDKVersion) {
    throw 'The compiler was loaded, but the Windows SDK environment is missing.'
}
Write-Output "Loaded x64 compiler and SDK environment from $installation"
Write-Output 'PATH, INCLUDE, and LIB were changed only for this PowerShell process. No restart or permanent PATH edit is needed.'
