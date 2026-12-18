# Copies Microsoft's depth engine (depthengine_2_0.dll) from YOUR OWN install of the official
# Azure Kinect SDK 1.4.2 into modern-sdk\bin, so the modern tools can compute depth.
#
# The depth engine is closed source and Microsoft's to distribute, so it is NOT included in this
# package. Nothing is installed or changed system-wide; this only copies one file into .\bin.
#   .\get-depthengine.ps1                       -> copy from the default SDK install folder
#   .\get-depthengine.ps1 -From D:\some\folder  -> copy from another folder that has the DLL
param([string]$From = "$env:ProgramFiles\Azure Kinect SDK v1.4.2\sdk\windows-desktop\amd64\release\bin")

$dst = Join-Path $PSScriptRoot 'bin\depthengine_2_0.dll'
if (Test-Path $dst) { "Depth engine already present: $dst"; return }
$src = Join-Path $From 'depthengine_2_0.dll'
if (-not (Test-Path $src)) {
    Write-Error ("depthengine_2_0.dll not found in '$From'. Install the official Azure Kinect SDK 1.4.2 " +
                 "from Microsoft, or pass -From <folder that contains it>.")
    exit 1
}
$sig = Get-AuthenticodeSignature $src
if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') {
    Write-Error "Refusing to copy: $src is not validly signed by Microsoft (status: $($sig.Status))."
    exit 1
}
Copy-Item $src $dst
"Copied depth engine (Microsoft-signed) to $dst. Do not share this file; it is excluded from make-share-zip.ps1."
