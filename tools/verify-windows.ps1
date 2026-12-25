# Each launch uses a private, disposable folder, never a live Windows profile.
param([ValidatePattern('^session-\d+-\d+$')][string]$PreviousFixture)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root=Split-Path -Parent $PSScriptRoot
. "$PSScriptRoot/paths.ps1"
$test=Join-Path $base 'Testing/Suites/SunbeamHarborGame/fixtures/profiles'
$trial=Join-Path $base ('Testing/windows-'+[Guid]::NewGuid().ToString('N'))
$env:APPDATA=$trial
$env:LOCALAPPDATA=$trial
$project=Get-Content -Raw -LiteralPath (Join-Path $root 'game/project.godot')
if($project -notmatch 'config/version="(\d+\.\d+\.\d+(?:-[a-z0-9.]+)?)"'){throw 'Missing game version'}
$version=$Matches[1]
# 0.2.0B uses numeric Windows resources. Compare both fields exactly.
$windowsVersion=if($version -ceq '0.2.0-alpha.8'){'0.2.0.8'}else{"$version.0"}

$zip=Join-Path $output "Sunbeam-Harbor-v$version-Windows.zip"
& python -B "$PSScriptRoot/verify.py" zip $zip
if($LASTEXITCODE){throw 'Windows package verification failed'}
$hash=(Get-FileHash -LiteralPath (Join-Path $output 'Play/SunbeamHarbor.exe')).Hash
$info=(Get-Item -LiteralPath (Join-Path $output 'Play/SunbeamHarbor.exe')).VersionInfo
if($info.ProductName -ne 'Sunbeam Harbor' -or $info.FileDescription -ne 'Sunbeam Harbor' -or
   $info.FileVersion -ne $windowsVersion -or $info.ProductVersion -ne $windowsVersion){throw 'Wrong Windows metadata'}
Write-Output 'Verified Windows product name, description and version'
$expected=@('Play/How to play.txt','Play/Controller and keyboard guide.html','Play/Sunbeam Harbor License.txt','Play/Licenses.txt','Play/Parents and updates.txt','Play/SunbeamHarbor.exe')
$z=[IO.Compression.ZipFile]::OpenRead($zip)
try{ if(Compare-Object -ReferenceObject $expected -DifferenceObject @($z.Entries.FullName)){throw 'Unexpected package contents'} }finally{$z.Dispose()}
$rich=Get-ChildItem -LiteralPath $test -Directory -Filter 'session-*' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if($PreviousFixture){ $rich=Get-Item -LiteralPath (Join-Path $test $PreviousFixture) }
if(!$rich){throw 'Run run-tests.ps1 first for the disposable player fixtures.'}

$synthetic=Get-ChildItem -Path (Join-Path $test 'migration-*/synthetic29') -Directory | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if(!$synthetic){throw 'Run the migration test to create the synthetic 29-star save.'}
$checkpoint=$synthetic.FullName
function Read-ExplorerState([string]$folder){
  $info=Get-Content -Raw -LiteralPath (Join-Path $folder 'Profiles/index1.json') | ConvertFrom-Json
  return ($info.body | ConvertFrom-Json)
}
function Read-ExplorerPlayer([string]$folder, [string]$id){
  $map=Read-ExplorerState $folder
  $dir=Join-Path $folder ("Profiles/"+$id+"/"+$map.$id)
  return (Get-ChildItem -LiteralPath $dir -File -Filter 'island*.json' | ForEach-Object {Get-Content -Raw -LiteralPath $_.FullName | ConvertFrom-Json} | Sort-Object revision -Descending | Select-Object -First 1)
}
function Get-ExplorerChecksums([string]$folder){
  (Get-ChildItem -LiteralPath $folder -File -Recurse | Where-Object {$_.Extension -in '.json','.jsonl','.island'} | Sort-Object FullName | Get-FileHash).Hash
}
function Invoke-ExplorerLaunch([string]$dir,[string]$log,[bool]$controls){
    $exe=Join-Path $dir 'SunbeamHarbor.exe'
    if((Get-FileHash -LiteralPath $exe).Hash -ne $hash){throw 'Wrong build'}
    $opts="--verbose --log-file $log --quit-after 90 -- --check-launch"
    if($controls){$opts="--verbose --log-file $log --quit-after 480 -- --check-launch --check-controls"}
    $proc=Start-Process -FilePath $exe -WorkingDirectory $dir -ArgumentList $opts -WindowStyle Hidden -PassThru
    if(-not $proc.WaitForExit(35000)){throw 'Game did not exit in time'}
    $out=Get-Content -LiteralPath (Join-Path $dir $log)
    if($proc.ExitCode -or ($out | Select-String 'SCRIPT ERROR|^ERROR:|^WARNING:')){throw "Standalone error in $dir/$log"}
    if($controls){
      $report=Get-Content -Raw -LiteralPath (Join-Path $dir 'launch-test/checks.json') | ConvertFrom-Json
      if(-not ($report.title -and $report.title_ms -gt 0 -and $report.pid -eq $proc.Id -and $report.version -eq $version -and $report.controls -and $report.pad -and $report.speech -and $report.heard -and $report.voice -and $report.mode -eq 'play')){throw 'Control or recorded speech check failed'}
      Write-Output "Keyboard, mouse, simulated gamepad and speech confirmed. Hear text = $($report.heard)"
    }
}
foreach($stage in 'clean','unassigned','update'){
    $work=Join-Path $trial $stage
    [IO.Compression.ZipFile]::ExtractToDirectory($zip,$work)
    $dir=Join-Path $work 'Play'
    $data=Join-Path $dir 'launch-test'
    if($stage -eq 'unassigned'){
		Copy-Item -LiteralPath $checkpoint -Destination $data -Recurse
    } elseif($stage -eq 'update'){
        Copy-Item -LiteralPath (Join-Path $rich.FullName 'original') -Destination $data -Recurse
        $previous=Get-ExplorerChecksums $data
    }
    Invoke-ExplorerLaunch $dir 'first.log' ($stage -eq 'clean')
    $map=Read-ExplorerState $data
    $a=Read-ExplorerPlayer $data 'player'
    $b=Read-ExplorerPlayer $data 'testing'
    if($map.app -ne "harbor-v4" -or !$map.guest -or !$map.player -or !$map.testing -or !$a -or !$b){throw 'Missing player'}
    if($stage -eq 'unassigned'){
        if($map.owner -ne 'pending' -or $map.stars -ne 29 -or $a.stars -or $b.stars){throw 'Assigned without parent'}
        foreach($n in 'learning.jsonl','island1.json','island2.json'){
            $original=(Get-FileHash -LiteralPath (Join-Path $checkpoint $n)).Hash
            foreach($file in $n,"Backups/Unassigned/$n"){
                if((Get-FileHash -LiteralPath (Join-Path $data $file)).Hash -ne $original){throw "Changed original $file"}
            }
        }
    } elseif($stage -eq 'clean'){
        if($map.owner -ne 'none' -or $a.settings.goal -ne 15 -or $b.settings.goal -ne 15 -or $a.stars -or $b.stars -or $a.skills.gear.level -ne 3){throw 'Clean defaults changed'}
    } else {
        if((Compare-Object $previous (Get-ExplorerChecksums $data)) -or $a.pets.kind -ne 'kitten' -or $a.coins -ne 5 -or !$a.home.placed.bed -or !$map.pin){throw 'Existing profiles changed'}
    }
    $check=Get-ExplorerChecksums $data
    Invoke-ExplorerLaunch $dir 'second.log' $false
    if(Compare-Object $check (Get-ExplorerChecksums $data)){throw "Unexpected rewrite after $stage"}
    Write-Output "PASS $stage two launches, profiles preserved. Explorer $($a.stars) stars, $($a.coins) coins. Testing $($b.stars) stars."
}
Write-Output "PASS extracted executable SHA-256 $hash"
# Start without any game arguments in a redirected, probed Windows environment.
$profileRoot=Join-Path $trial 'normal'
[void][IO.Directory]::CreateDirectory($profileRoot)
$env:APPDATA=$profileRoot
$env:LOCALAPPDATA=$profileRoot
$env:SUNBEAM_EXPECTED_USER=Join-Path $profileRoot 'SunbeamHarborGame'
Assert-HarborSandbox
$normal=Join-Path $trial 'standalone'
[IO.Compression.ZipFile]::ExtractToDirectory($zip,$normal)
$exe=Join-Path $normal 'Play/SunbeamHarbor.exe'
$p=Start-Process -FilePath $exe -WorkingDirectory (Split-Path $exe) -ArgumentList '--quit-after 90 --log-file normal.log' -WindowStyle Hidden -PassThru
if(!$p.WaitForExit(35000) -or $p.ExitCode){throw 'Normal application launch failed'}
if((Get-Content "$normal/Play/normal.log") -match 'SCRIPT ERROR|^ERROR:'){throw 'Normal mode error'}
$index=Read-ExplorerState $env:SUNBEAM_EXPECTED_USER
if($index.app -ne 'harbor-v4' -or $index.pin -or @($index.names.psobject.Properties).Count -gt 0){throw 'Unexpected installation state'}
foreach($slot in 'player','guest','testing'){
    $fresh=Read-ExplorerPlayer $env:SUNBEAM_EXPECTED_USER $slot
    if(!$fresh -or $fresh.coins -or $fresh.stars -or $fresh.daily.count){throw 'Dirty start'}
}
if(Get-ChildItem -LiteralPath $env:SUNBEAM_EXPECTED_USER -Filter 'learning.jsonl' -File -Recurse | Where-Object Length){throw 'Unexpected initial learning history'}
Write-Output 'PASS normal launch, isolated Windows data path and three fresh profiles'
