# Install the verified local package for the current account. No network access.
param([switch]$Silent)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/paths.ps1"
$project=Get-Content -Raw -LiteralPath "$game/project.godot"
if($project -notmatch 'config/version="(\d+\.\d+\.\d+-alpha\.\d+)"'){throw 'Missing version'}
$version=$Matches[1]
$setupName="Sunbeam-Harbor-v$version-Setup.exe"
$installer=Join-Path $output $setupName
$expected=Get-Content -LiteralPath "$output/SHA256SUMS.txt" | Where-Object { $_.EndsWith("  $setupName") }
if(!$expected -or $expected -ne "$((Get-FileHash -LiteralPath $installer).Hash)  $setupName"){throw 'Verify the installer digest first'}
if(Get-Process -Name SunbeamHarbor -ErrorAction SilentlyContinue){throw 'Close the game first'}
$options=@{FilePath=$installer;Wait=$true;PassThru=$true}
if($Silent){$options.ArgumentList='/S';$options.WindowStyle='Hidden'}
$task=Start-Process @options
if($task.ExitCode){throw "Setup returned $($task.ExitCode)"}
$key=Get-ItemProperty -LiteralPath 'HKCU:/Software/Microsoft/Windows/CurrentVersion/Uninstall/SunbeamHarbor'
$exe=Join-Path $key.InstallLocation 'SunbeamHarbor.exe'
if($key.DisplayVersion -ne $version -or (Get-FileHash -LiteralPath $exe).Hash -ne (Get-FileHash -LiteralPath "$output/Play/SunbeamHarbor.exe").Hash){throw 'Installed game differs from the verified export'}
Write-Output "Verified Sunbeam Harbor $version for the current Windows account"
