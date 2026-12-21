. "$PSScriptRoot/paths.ps1"
$project=Get-Content -Raw -LiteralPath "$game/project.godot"
if($project -notmatch 'config/version="(\d+\.\d+\.\d+(?:-[a-z0-9.]+)?)"'){throw 'Missing version'}
$version=$Matches[1]
[void][IO.Directory]::CreateDirectory($output)
$dest=Join-Path $output "Sunbeam-Harbor-v$version-Windows.zip"
if(Test-Path -LiteralPath $dest){throw 'This version already exists. Keep the prior release.'}
& python -B "$PSScriptRoot/verify.py" play "$output/Play"
if($LASTEXITCODE){throw 'Player folder rejected'}
$basePath=$output
$files=@('Play/SunbeamHarbor.exe','Play/Sunbeam Harbor License.txt','Play/Licenses.txt','Play/Parents and updates.txt','Play/How to play.txt','Play/Controller and keyboard guide.html')
foreach($f in $files){
    $item=Get-Item -LiteralPath (Join-Path $basePath $f)
    if($item.LinkType -or $item.PSIsContainer){throw 'Unexpected content'}
}
$z=[IO.Compression.ZipFile]::Open($dest,[IO.Compression.ZipArchiveMode]::Create)
try{
    foreach($f in $files){
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z,(Join-Path $basePath $f),$f,[IO.Compression.CompressionLevel]::Optimal)
    }
}finally{$z.Dispose()}
$z=[IO.Compression.ZipFile]::OpenRead($dest)
try{
    if($z.Entries.Count -ne $files.Count){throw 'Wrong file count'}
    foreach($f in $files){
        $s=$z.GetEntry($f).Open()
        try{$hash=(Get-FileHash -InputStream $s).Hash}finally{$s.Dispose()}
        if($hash -ne (Get-FileHash -LiteralPath (Join-Path $basePath $f)).Hash){throw "Wrong file $f"}
    }
}finally{$z.Dispose()}
"Verified $($files.Count) files in $dest"
Get-FileHash -LiteralPath $dest
& python -B "$PSScriptRoot/verify.py" zip $dest
if($LASTEXITCODE){throw 'Package rejected'}
Copy-Item -LiteralPath "$PSScriptRoot/Playtest.cmd" -Destination $output
