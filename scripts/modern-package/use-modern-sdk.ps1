# Use the modern Azure Kinect build in this PowerShell window (nothing is installed or changed system-wide).
#   . .\use-modern-sdk.ps1              -> puts modern-sdk\bin first on PATH for this window
#   .\use-modern-sdk.ps1 viewer         -> starts the Viewer
#   .\use-modern-sdk.ps1 recorder -l 5 out.mkv   -> runs the recorder with the given arguments
# Plain $args (no param block) so recorder options like -d / -v are passed through untouched.
$Run = if ($args.Count -gt 0) { [string]$args[0] } else { '' }
$Rest = @(if ($args.Count -gt 1) { $args[1..($args.Count - 1)] })
$bin = Join-Path $PSScriptRoot 'bin'
if (($env:PATH -split ';') -notcontains $bin) { $env:PATH = "$bin;$env:PATH" }
$env:K4A_MODERN_SDK = $PSScriptRoot
if (-not (Test-Path "$bin\depthengine_2_0.dll")) { & (Join-Path $PSScriptRoot 'get-depthengine.ps1') }
switch ($Run) {
    'viewer'   { if ($Rest) { Start-Process "$bin\k4aviewer.exe" -ArgumentList $Rest } else { Start-Process "$bin\k4aviewer.exe" } }
    'recorder' { & "$bin\k4arecorder.exe" @Rest }
    ''         { "Modern Azure Kinect build is first on PATH for this window: $bin" }
    default    { Write-Error "Unknown command '$Run'. Use: viewer | recorder <args>" }
}
