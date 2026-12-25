# Build from the reviewed six-file Windows package. Never package a developer folder.
param([string]$Compiler=$env:SUNBEAM_NSIS)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/paths.ps1"
if(!$Compiler){$Compiler=(Get-Command makensis.exe -ErrorAction Stop).Source}
$Compiler=(Resolve-Path -LiteralPath $Compiler).Path
$nsisVersion=(& $Compiler /VERSION | Out-String).Trim()
if($nsisVersion -notlike 'v3.13*'){throw 'Use the reviewed NSIS 3.13 toolchain.'}
$project=Get-Content -Raw -LiteralPath "$game/project.godot"
if($project -notmatch 'config/version="(\d+\.\d+\.\d+-alpha\.(\d+))"'){throw 'Expected prerelease version'}
$version=$Matches[1]
$buildNumber=[int]$Matches[2]
$winver=$version.Replace('-alpha.','.')
$payload=Join-Path $output Play
$art=Join-Path $output Harbor.ico
$exe=Get-Item -LiteralPath "$payload/SunbeamHarbor.exe"
if($exe.VersionInfo.FileVersion -ne $winver -or $exe.VersionInfo.ProductVersion -ne $winver){throw 'Wrong build'}
$archive="$output/Sunbeam-Harbor-v$version-Windows.zip"
$dest="$output/Sunbeam-Harbor-v$version-Setup.exe"
if(Test-Path -LiteralPath $dest){throw 'Choose a new output. This version is already packaged.'}
& python -B "$PSScriptRoot/verify.py" zip $archive
if($LASTEXITCODE){throw 'Package failed validation'}
& $Compiler /V3 /INPUTCHARSET UTF8 "/DVERSION=$version" "/DWINVER=$winver" "/DBUILD=$buildNumber" "/DDEST=$dest" "/DART=$art" "/DPAYLOAD=$payload" "$PSScriptRoot/setup.nsi"
if($LASTEXITCODE -or !(Test-Path -LiteralPath $dest)){throw 'Installer build failed'}
$meta=(Get-Item -LiteralPath $dest).VersionInfo
if($meta.ProductName -ne 'Sunbeam Harbor' -or $meta.ProductVersion -ne $version -or $meta.FileVersion -ne $winver){throw 'Wrong installer version'}
$digests=foreach($p in $dest,$archive){
    $hash=(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLowerInvariant()
    "$hash  $(Split-Path -Leaf $p)"
}
$digests | Set-Content -LiteralPath "$output/SHA256SUMS.txt" -Encoding ascii
$digests
