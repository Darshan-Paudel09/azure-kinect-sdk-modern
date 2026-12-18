# Builds a zip of this modern SDK package that is safe to share: it always leaves out Microsoft's
# closed-source depth engine (depthengine*.dll), even if get-depthengine.ps1 copied it into bin.
#   .\make-share-zip.ps1   -> writes ..\dist\azure-kinect-modern-sdk.zip and checks it
$out = Join-Path (Split-Path $PSScriptRoot -Parent) 'dist'
New-Item -ItemType Directory -Force $out | Out-Null
$zip = Join-Path $out 'azure-kinect-modern-sdk.zip'
$stage = Join-Path ([IO.Path]::GetTempPath()) ("k4a-share-" + [guid]::NewGuid())
Copy-Item $PSScriptRoot $stage -Recurse
Get-ChildItem $stage -Recurse -Filter 'depthengine*.dll' | Remove-Item -Force
if (Test-Path $zip) { Remove-Item $zip }
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip
Remove-Item $stage -Recurse -Force

# Check: no depth engine anywhere, including inside the Python wheel.
Add-Type -AssemblyName System.IO.Compression.FileSystem
$bad = @()
$z = [IO.Compression.ZipFile]::OpenRead($zip)
foreach ($e in $z.Entries) {
    if ($e.FullName -match 'depthengine[^\/]*\.dll$') { $bad += $e.FullName }
    if ($e.FullName -like '*.whl') {
        $ms = New-Object IO.MemoryStream; $s = $e.Open(); $s.CopyTo($ms); $s.Close()
        $w = New-Object IO.Compression.ZipArchive($ms)
        $bad += $w.Entries | Where-Object FullName -match 'depthengine[^\/]*\.dll$' | ForEach-Object { "$($e.FullName)!$($_.FullName)" }
        $w.Dispose()
    }
}
$z.Dispose()
if ($bad) { Remove-Item $zip; Write-Error "Depth engine found, zip deleted: $($bad -join ', ')"; exit 1 }
"OK: $zip ($([math]::Round((Get-Item $zip).Length / 1MB, 1)) MB), no depth engine inside."
