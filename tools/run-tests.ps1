# Test only private disposable copies. A normal engine exit on --quit-after
# is not sufficient evidence that a suite completed, so require its summary.
param([string[]]$Only = @())
$ErrorActionPreference='Stop'
. "$PSScriptRoot/paths.ps1"
$destination=Join-Path $base "Testing/Suites"
Set-HarborSandbox $destination
Assert-HarborSandbox
$game=Join-Path $root 'game'
$suites=[ordered]@{
  'foundation' = 'Foundation \d+ checks, 0 failures'
  'question_check'     = 'problems\. Failures: 0'
  'learning_check'     = 'Adaptive learning checks: \d+, failures: 0'
  'props/save_check'   = 'PROGRESS CHECKS: \d+, FAILURES: 0'
  'parent_check'       = 'Parent test failures 0'
  'parent_integration' = 'Integration failures 0'
  'first_trip'           = 'Mail, pet, home and reload \d+ checks, 0 failures'
  'free_play'            = 'Independent free-play adventure \d+ checks, 0 failures'
  'bridge'           = 'Bridge: \d+ checks / 0 failures'
  'story_check'           = 'PASS  .*physics steps'
  'decorating'            = 'Home tests: \d+ checks, 0 failures'
  'pets_check'            = 'Pet regression \d+ checks, 0 failures'
  'outings'          = 'Outings \d+ checks / 0 failures'
  'outing_routes'     = 'Outing walk PASS'
  'dashboard'           = 'Profile dashboard \d+ checks, 0 failures'
  'portable'       = 'Portable save checks \d+, failures 0'
  'save_recovery'      = 'Migration and recovery PASS'
  'profile_lifecycle'           = 'Profile gameplay \d+ checks, 0 failures'
  'pad_story'          = 'Controller story \d+ checks, 0 failures'
  'pad_math'           = 'Controller math \d+ checks, 0 failures'
  'pad_play'           = 'Controller free play \d+ checks, 0 failures'
  'controls'       = 'Controls \d+ checks, 0 failures'
  'input_recovery'          = 'Input recovery \d+ checks, 0 failures'
  'pad_parents'        = 'Controller parents \d+ checks, 0 failures'
  'keyboard'       = 'Keyboard and mouse \d+ checks, 0 failures'
}
if(!$Only.Count){$Only=@($suites.Keys)}
foreach($name in $Only){
  if(!$suites.Contains($name)){throw "Unknown suite $name"}
  $path=Join-Path $destination (($name.Replace('/','-'))+'.log')
  $lines = & $engine --path $game --headless --fixed-fps 60 --quit-after 17000 --script "../tests/$name.gd" 2>&1
  $code=$LASTEXITCODE
  $lines | Out-File -LiteralPath $path -Encoding utf8
  $problems = $lines | Where-Object { "$_" -match 'FAIL |SCRIPT ERROR|^ERROR:' -and "$_" -notmatch 'Failed to read the root certificate store' }
  $summary = $lines | Select-String -Pattern $suites[$name]
  if($problems -or $code -ne 0 -or !$summary) {
      $problems | Select-Object -First 8
      $lines | Select-Object -Last 3
      throw "$name failed or did not complete, see $path"
  }
  $result=$summary[0].Line -replace 'Profile [A-Z]:[\\/].*$',''
  Write-Output "$name (exit $code) $result"
}
Write-Output "$($Only.Count) suites passed."
