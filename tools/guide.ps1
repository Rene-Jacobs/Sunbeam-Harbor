param([Parameter(Mandatory)][string]$Play)
# Embed the three default layout captures in one offline, printable page.
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$page=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'controls.html') -Encoding utf8 -Raw
foreach($family in 'Xbox','PlayStation','Nintendo'){
    $bytes=[IO.File]::ReadAllBytes((Join-Path $root "media/controls/Guide-$family.png"))
    $page=$page.Replace("{{$family}}",[Convert]::ToBase64String($bytes))
}
if($page.Contains('{{') -or ([regex]::Matches($page,'data:image/png;base64,')).Count -ne 3){throw 'Invalid guide'}
[IO.File]::WriteAllText((Join-Path $Play 'Controller and keyboard guide.html'),$page,[Text.UTF8Encoding]::new($false))
