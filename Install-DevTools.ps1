[CmdletBinding()]
param(
    [switch]$CheckOnly,
    [switch]$ShowProgress,
    [switch]$UpdateRust
)

$ErrorActionPreference = 'Stop'
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$components = @(
    'Microsoft.VisualStudio.Component.VC.Tools.x86.x64'
    'Microsoft.VisualStudio.Component.Windows11SDK.26100'
)
$displayMode = if ($ShowProgress) { '--passive' } else { '--quiet' }

function Find-BuildTools {
    if (Test-Path $vswhere) {
        $arguments = @('-latest', '-products', '*', '-requires') + $components +
            @('-property', 'installationPath')
        & $vswhere @arguments
    }
}

function Invoke-Checked {
    param([string]$Command, [string[]]$Arguments)
    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Command failed with exit code $LASTEXITCODE."
    }
}

$buildTools = Find-BuildTools
$rustup = Get-Command rustup -ErrorAction SilentlyContinue
if ($CheckOnly) {
    if (-not $buildTools) {
        throw 'MSVC and Windows SDK 10.0.26100 are missing. Run this script without -CheckOnly.'
    }
    if (-not $rustup) {
        throw 'Rustup is missing. Run this script without -CheckOnly.'
    }
    Write-Output "Build Tools: $buildTools"
    Invoke-Checked 'rustc' @('--version')
    Invoke-Checked 'cargo' @('--version')
    Invoke-Checked 'rustup' @('component', 'list', '--installed')
    return
}

if (-not $buildTools -or -not $rustup) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw 'Install Microsoft App Installer (winget), then run this script again.'
    }
}

if (-not $buildTools) {
    $existingTools = if (Test-Path $vswhere) {
        & $vswhere -latest -products Microsoft.VisualStudio.Product.BuildTools -property installationPath
    }
    if ($existingTools) {
        $setup = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\setup.exe"
        $arguments = @(
            'modify', '--installPath', "`"$existingTools`"",
            '--channelId', 'VisualStudio.17.Release', $displayMode, '--norestart'
        )
        foreach ($component in $components) {
            $arguments += @('--add', $component)
        }
        $installer = Start-Process -FilePath $setup -ArgumentList $arguments -WorkingDirectory $PSScriptRoot -Verb RunAs -Wait -PassThru
        if ($installer.ExitCode -notin @(0, 3010)) {
            throw "Build Tools modification failed with exit code $($installer.ExitCode)."
        }
    } else {
        Invoke-Checked 'winget' @(
            'install', '--id', 'Microsoft.VisualStudio.2022.BuildTools', '--exact',
            '--source', 'winget', '--accept-source-agreements', '--accept-package-agreements',
            '--disable-interactivity', '--override',
            "--wait $displayMode --norestart --add Microsoft.VisualStudio.Component.VC.Tools.x86.x64 --add Microsoft.VisualStudio.Component.Windows11SDK.26100"
        )
    }
    $buildTools = Find-BuildTools
    if (-not $buildTools) {
        throw 'The compiler/SDK installation was not detected. If a restart is requested, restart and rerun.'
    }
}

if (-not $rustup) {
    Invoke-Checked 'winget' @(
        'install', '--id', 'Rustlang.Rustup', '--exact', '--source', 'winget',
        '--scope', 'user', '--accept-source-agreements', '--accept-package-agreements',
        '--disable-interactivity', '--silent'
    )
    $env:Path = "$env:USERPROFILE\.cargo\bin;$env:Path"
}

$toolchains = & rustup toolchain list
if ($LASTEXITCODE -ne 0) {
    throw 'Could not list Rust toolchains.'
}
if ($UpdateRust -or -not ($toolchains -match '^stable-')) {
    Invoke-Checked 'rustup' @('toolchain', 'install', 'stable', '--profile', 'minimal', '--no-self-update')
}
Invoke-Checked 'rustup' @('component', 'add', 'rustfmt', 'clippy', '--toolchain', 'stable')
Write-Output "Ready: $buildTools"
Write-Output 'No Visual Studio IDE was installed. Load Automation\Enter-DevShell.ps1 to use the compiler in this terminal.'
