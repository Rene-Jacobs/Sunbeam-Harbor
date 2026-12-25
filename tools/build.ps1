. "$PSScriptRoot/paths.ps1"
Set-HarborSandbox (Join-Path $base 'Testing/Engine')
Assert-HarborSandbox
function Invoke-PrivacyCheck([string]$Mode,[string]$Path) {
    & python -B "$PSScriptRoot/verify.py" $Mode $Path
    if($LASTEXITCODE){throw 'Privacy check failed'}
}
if(Test-Path -LiteralPath $output){throw 'Select a new SUNBEAM_OUTPUT folder.'}
Invoke-PrivacyCheck source $game
$stage=Join-Path $base ('Temporary/Assembly-'+[Guid]::NewGuid().ToString('N'))
$play=Join-Path $output 'Play'
$project=Join-Path $stage game
$localTools=Join-Path $stage tools
New-Item -ItemType Directory -Path $project,$localTools,$play | Out-Null
$approved=Get-Content -LiteralPath "$PSScriptRoot/approved.json" -Raw | ConvertFrom-Json -AsHashtable
foreach($path in $approved.game.Keys){
    Copy-Item -LiteralPath (Join-Path $game $path) -Destination $project
}
Copy-Item -LiteralPath $template -Destination $localTools
Copy-Item -LiteralPath "$PSScriptRoot/credits.gd" -Destination $localTools
Invoke-PrivacyCheck source $project
$env:SUNBEAM_PLAY_DIR=$play
Copy-Item -LiteralPath "$root/LICENSE" -Destination "$play/Sunbeam Harbor License.txt"
foreach($n in 'How to play.txt','Parents and updates.txt'){
    Copy-Item -LiteralPath (Join-Path "$root/Play" $n) -Destination $play
}
& "$PSScriptRoot/guide.ps1" -Play $play
& $engine --headless --path $project --import
if($LASTEXITCODE){throw 'Staging import failed'}
Invoke-PrivacyCheck source $project
$env:SUNBEAM_ICON_DIR=$localTools
& $engine --headless --path $project --script "$PSScriptRoot/harbor_icon.gd"
if($LASTEXITCODE -or !(Test-Path "$localTools/Harbor.ico")){throw 'Icon generation failed'}
Copy-Item -LiteralPath "$localTools/Harbor.ico","$localTools/Harbor.png" -Destination $output
& $engine --headless --path $project --script ../tools/credits.gd
if($LASTEXITCODE){throw 'Credits failed'}
$out=Join-Path $play 'SunbeamHarbor.exe'
& $engine --headless --path $project --export-release 'Windows Desktop' $out
if($LASTEXITCODE){throw 'Windows export failed'}
Invoke-PrivacyCheck play $play
& "$PSScriptRoot/package-windows.ps1"
