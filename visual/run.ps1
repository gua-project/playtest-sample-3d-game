param([string]$Qa = 'gua-qa')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$game = Get-Item -LiteralPath (Join-Path $root 'dist/FacilityEscape.exe')
$work = [IO.Directory]::CreateDirectory((Join-Path $root 'artifacts/visual-qa')).FullName
$profile = Join-Path $work 'gua-qa.json'
dotnet build "$PSScriptRoot/Visual.csproj" -c Release
if ($LASTEXITCODE) { throw 'Visual adapter build failed' }
$previous = @{}
foreach ($key in 'GUA_BRIDGE_PORT','APPDATA') {
    $previous[$key] = [Environment]::GetEnvironmentVariable($key)
}
try {
    $socket = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
    $socket.Start()
    try { $port = $socket.LocalEndpoint.Port } finally { $socket.Stop() }
    $env:GUA_BRIDGE_PORT = "$port"
    $env:APPDATA = [IO.Directory]::CreateDirectory("$work/user-$([guid]::NewGuid())").FullName
    $config = @{
        schemaVersion = 1
        productRoot = $game.DirectoryName
        stateDirectory = "$work/state"
        profiles = @{ desktop = @{
            source = @{ provider = 'existing'; productPath = $game.Name; entryPoint = $game.Name; sha256 = (Get-FileHash $game.FullName).Hash }
            deviceId = [guid]::NewGuid().ToString()
            gameArguments = @('--rendering-method', 'gl_compatibility', '--resolution', '1280x800', '--position', '0,0', '--time-scale', '0.001')
            test = @{
                type = 'visual'
                executable = (Get-Command dotnet -CommandType Application | Select-Object -First 1).Source
                arguments = @("$PSScriptRoot/bin/Release/net10.0/Visual.dll", "$port")
                scenario = @{
                    environment = 'windows-gl'
                    width = 1280
                    height = 800
                    checkpoints = @(@{ id = 'title' }, @{ id = 'crouch' }, @{ id = 'pause' })
                }
            }
            output = 'local'
        } }
    }
    $test = $config.profiles.desktop.test
    $scenario = $test.scenario
    $pins = Get-Content "$PSScriptRoot/baselines/sha256.json" -Raw | ConvertFrom-Json -AsHashtable
    # Seed only this local QA cache from reviewed repository images, never from run output.
    $seed = Join-Path $work 'baseline.json'
    $test.Remove('scenario')
    foreach ($point in $scenario.checkpoints) {
        $png = Join-Path $PSScriptRoot "baselines/$($point.id).png"
        $point.sha256 = $pins[$point.id]
        if ((Get-FileHash $png).Hash -ne $point.sha256) { throw "Baseline hash mismatch for $($point.id)" }
        $test.baseline = @{
            name = $point.id
            environment = $scenario.environment
            width = $scenario.width
            height = $scenario.height
        }
        $config | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $seed
        & $Qa baseline approve --config $seed --profile desktop --png $png --reviewed-sha256 $point.sha256
        if ($LASTEXITCODE) { throw "Cannot prepare baseline for $($point.id)" }
    }
    $test.Remove('baseline')
    $test.scenario = $scenario
    $config | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $profile
    & $Qa run --config $profile --profile desktop
    exit $LASTEXITCODE
} finally {
    foreach ($key in $previous.Keys) { [Environment]::SetEnvironmentVariable($key, $previous[$key]) }
}
