# Checks, tests and builds MicKeys.exe.
#
#   .\build.ps1            check, test, build
#   .\build.ps1 -SkipTests check and build only
param([switch]$SkipTests)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

if (-not (Get-Command blood -ErrorAction SilentlyContinue)) {
    throw 'The Blood toolchain is not on PATH. Install it from https://github.com/anomalyco/blood'
}

# The UI package compiles C sources, and Blood only trusts MSVC headers under Program Files or
# under the folder this variable names. Point it at the build tools wherever they are installed.
if (-not $env:VCToolsInstallDir) {
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (Test-Path $vswhere) {
        $vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
        $msvc = if ($vs) { Join-Path $vs 'VC\Tools\MSVC' }
        if ($msvc -and (Test-Path $msvc)) {
            $newest = Get-ChildItem $msvc -Directory | Sort-Object { [version]$_.Name } | Select-Object -Last 1
            $env:VCToolsInstallDir = $newest.FullName + '\'
        }
    }
}

function Invoke-Blood {
    blood @args
    if ($LASTEXITCODE -ne 0) { throw "blood $($args -join ' ') failed" }
}

Invoke-Blood check
if (-not $SkipTests) { Invoke-Blood test }

# Windows keeps a running program's file locked, so stop a running copy before building over it.
$exe = Join-Path $PSScriptRoot 'MicKeys.exe'
$running = Get-Process MicKeys -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }
if ($running) { throw 'MicKeys.exe is running from this folder. Quit it from its tray icon, then build again.' }

Invoke-Blood build mickeys.main -o MicKeys.exe
"Built $exe"
