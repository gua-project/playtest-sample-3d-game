$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$vendor = Join-Path $root 'vendor'
New-Item -ItemType Directory -Force $vendor | Out-Null
Set-Content (Join-Path $vendor '.gdignore') ''
$archive = Join-Path $vendor 'gua-godot-addon-v1.5.4.zip'
if (!(Test-Path $archive)) {
    Invoke-WebRequest 'https://github.com/gua-project/gua/releases/download/gua-v1.5.4/gua-godot-addon-v1.5.4.zip' -OutFile $archive
}
$expected = 'bb5091fe455e6c8c877dba5876451699881b0d310ae518acbd468c6dcea5ed56'
if ((Get-FileHash $archive -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) { throw 'Gua archive SHA256 mismatch' }
$extract = Join-Path $vendor 'gua-1.5.4'
Expand-Archive $archive -DestinationPath $extract -Force
New-Item -ItemType Directory -Force (Join-Path $root 'addons') | Out-Null
Copy-Item (Join-Path $extract 'addons/gua') (Join-Path $root 'addons') -Recurse -Force
Write-Output "Official Gua 1.5.4 Development/remote-ON test SDK archive verified: $expected. This is not a Shipping/OFF or Player-only package."
