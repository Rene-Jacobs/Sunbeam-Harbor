# Shared by the editor launcher, test runner and packagers. Run in PowerShell 7.
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$game=Join-Path $root game
$base=if($env:SUNBEAM_LOCAL){$env:SUNBEAM_LOCAL}else{Join-Path (Split-Path -Parent $root) 'Sunbeam-Harbor-Local'}
$toolchain=if($env:SUNBEAM_TOOLCHAIN){$env:SUNBEAM_TOOLCHAIN}else{Join-Path $base 'Toolchain/Godot-4.8'}
$output=if($env:SUNBEAM_OUTPUT){$env:SUNBEAM_OUTPUT}else{Join-Path $base 'Builds/0.2.0B.1D.1/Windows'}
foreach($p in $base,$output,$toolchain){
    if(![IO.Path]::IsPathFullyQualified($p) -or ([IO.Path]::GetFullPath($p).TrimEnd('\')+'\').StartsWith($root+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Choose absolute tool and build folders outside the checkout.'}
}
$engine=Join-Path $toolchain 'Godot_v4.8-stable_win64_console.exe'
$template=Join-Path $toolchain 'windows_release_x86_64.exe'
function Set-HarborSandbox([string]$Folder){
    $folder=[IO.Path]::GetFullPath($Folder)
    if(!$folder.StartsWith([IO.Path]::GetFullPath((Join-Path $base 'Testing'))+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Unsafe sandbox path'}
    [void][IO.Directory]::CreateDirectory($folder)
    $env:APPDATA=$folder
    $env:LOCALAPPDATA=$folder
    $env:SUNBEAM_EXPECTED_USER=Join-Path $folder 'SunbeamHarborGame'
}
function Assert-HarborSandbox {
    $check=& $engine --headless --path $game --script ../tools/path_probe.gd 2>&1
    if($LASTEXITCODE -or !($check -match 'ISOLATED_PATH_OK')){throw 'Godot user-data check failed. Refusing launch.'}
    $check | Select-String 'ISOLATED_PATH_OK' | ForEach-Object Line
}
