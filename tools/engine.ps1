. "$PSScriptRoot/paths.ps1"
Set-HarborSandbox (Join-Path $base 'Testing/Engine')
Assert-HarborSandbox
& $engine --path $game @args
exit $LASTEXITCODE
