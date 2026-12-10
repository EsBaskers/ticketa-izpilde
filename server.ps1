# Tiešsaistes zāle. Viens process raksta rezultātus, pārējie tikai lasa līderu sarakstu.
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$dataDir = Join-Path $root "data"
$dataFile = Join-Path $dataDir "hall.json"
New-Item -ItemType Directory -Force -Path $dataDir | Out-Null

$seasons = @(
    @{ id = 1; name = "Vēsturiskā sezona"; start = "2026-09-01"; end = "2026-11-30" }
    @{ id = 2; name = "Ziema 2026"; start = "2026-12-01"; end = "2027-02-28" }
)

function New-Seed {
    [pscustomobject]@{
        players = @(
            [pscustomobject]@{ id = 1; nickname = "anna"; created_at = "2026-10-03T16:00:00"; is_active = $true }
            [pscustomobject]@{ id = 2; nickname = "markus"; created_at = "2026-10-04T10:50:00"; is_active = $true }
            [pscustomobject]@{ id = 3; nickname = "liga"; created_at = "2026-10-12T15:30:00"; is_active = $true }
            [pscustomobject]@{ id = 4; nickname = "roberts"; created_at = "2026-11-18T12:55:00"; is_active = $true }
        )
        results = @(
            [pscustomobject]@{ id = 1; player_id = 1; game_id = 1; score = 12500; duration_seconds = 186; played_at = "2026-10-03T16:12:00"; season_id = 1 }
            [pscustomobject]@{ id = 2; player_id = 2; game_id = 1; score = 9800; duration_seconds = 154; played_at = "2026-10-04T11:05:00"; season_id = 1 }
            [pscustomobject]@{ id = 3; player_id = 3; game_id = 2; score = 4300; duration_seconds = 97; played_at = "2026-10-12T15:40:00"; season_id = 1 }
            [pscustomobject]@{ id = 4; player_id = 1; game_id = 3; score = 2100; duration_seconds = 64; played_at = "2026-11-02T18:20:00"; season_id = 1 }
            [pscustomobject]@{ id = 5; player_id = 4; game_id = 2; score = 7600; duration_seconds = 121; played_at = "2026-11-18T13:08:00"; season_id = 1 }
        )
    }
}

function Read-Hall {
    if (-not (Test-Path $dataFile)) {
        $seed = New-Seed
        Write-Hall $seed
        return $seed
    }
    $raw = [System.IO.File]::ReadAllText($dataFile, [System.Text.Encoding]::UTF8)
    return ($raw | ConvertFrom-Json)
}

function Write-Hall($db) {
    $json = $db | ConvertTo-Json -Depth 8
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($dataFile, $json, $utf8)
}

function Get-CurrentSeason {
    $today = Get-Date -Format "yyyy-MM-dd"
    $started = @($seasons | Where-Object { $_.start -le $today } | Sort-Object start -Descending)
    if ($started.Count -gt 0) { return $started[0] }
    return $seasons[0]
}

function Get-NextId($rows) {
    $max = 0
    foreach ($row in @($rows)) {
        $id = [int]$row.id
        if ($id -gt $max) { $max = $id }
    }
    return $max + 1
}

function Get-BoardRows($db, $seasonId) {
    $names = @{}
    $active = @{}
    foreach ($player in @($db.players)) {
        $names[[int]$player.id] = [string]$player.nickname
        $active[[int]$player.id] = [bool]$player.is_active
    }
    $rows = @()
    foreach ($result in @($db.results)) {
        $playerId = [int]$result.player_id
        if ($seasonId -and [int]$result.season_id -ne [int]$seasonId) { continue }
        if (-not $names.ContainsKey($playerId)) { continue }
        if ($active.ContainsKey($playerId) -and -not $active[$playerId]) { continue }
        $rows += [pscustomobject]@{
            game_id = [int]$result.game_id
            nickname = $names[$playerId]
            score = [int]$result.score
            duration_seconds = [int]$result.duration_seconds
        }
    }
    return @($rows | Sort-Object game_id, @{ Expression = "score"; Descending = $true }, duration_seconds)
}

function Add-Result($nickname, $gameId, $score, $duration) {
    $db = Read-Hall
    $season = Get-CurrentSeason
    $player = $null
    foreach ($item in @($db.players)) {
        if ([string]$item.nickname.ToLower() -eq $nickname.ToLower()) {
            $player = $item
            break
        }
    }
    if (-not $player) {
        $player = [pscustomobject]@{
            id = Get-NextId $db.players
            nickname = $nickname
            created_at = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss")
            is_active = $true
        }
        $db.players = @(@($db.players) + $player)
    }
    $result = [pscustomobject]@{
        id = Get-NextId $db.results
        player_id = [int]$player.id
        game_id = [int]$gameId
        score = [int]$score
        duration_seconds = [int]$duration
        played_at = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss")
        season_id = [int]$season.id
    }
    $db.results = @(@($db.results) + $result)
    Write-Hall $db

    $place = 1
    foreach ($row in @($db.results)) {
        if ([int]$row.game_id -ne [int]$gameId) { continue }
        if ([int]$row.season_id -ne [int]$season.id) { continue }
        if ([int]$row.id -eq [int]$result.id) { continue }
        if ([int]$row.score -gt [int]$score) { $place += 1 }
    }
    return [pscustomobject]@{
        ok = $true
        season = $season.name
        place = $place
        score = [int]$score
    }
}

function To-JsonArray($items) {
    $list = @($items)
    if ($list.Count -eq 0) { return "[]" }
    $parts = foreach ($item in $list) { $item | ConvertTo-Json -Depth 6 -Compress }
    return "[" + ($parts -join ",") + "]"
}

function Send-Text($ctx, $text, $code, $type) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($text)
    $ctx.Response.StatusCode = $code
    $ctx.Response.ContentType = $type
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $ctx.Response.Close()
}

function Send-Json($ctx, $obj, $code) {
    $json = $obj | ConvertTo-Json -Depth 8 -Compress
    Send-Text $ctx $json $code "application/json; charset=utf-8"
}

function Send-File($ctx, $file) {
    $bytes = [System.IO.File]::ReadAllBytes($file)
    $ext = [System.IO.Path]::GetExtension($file).ToLower()
    $types = @{
        ".html" = "text/html; charset=utf-8"
        ".css"  = "text/css; charset=utf-8"
        ".js"   = "text/javascript; charset=utf-8"
    }
    $ctx.Response.StatusCode = 200
    $ctx.Response.ContentType = $(if ($types.ContainsKey($ext)) { $types[$ext] } else { "application/octet-stream" })
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $ctx.Response.Close()
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://127.0.0.1:8765/")
$listener.Start()
Write-Output "LISTENING http://127.0.0.1:8765/"

while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    try {
        $path = $ctx.Request.Url.LocalPath
        if ($path -eq "/api/leaderboard" -and $ctx.Request.HttpMethod -eq "GET") {
            $db = Read-Hall
            $season = Get-CurrentSeason
            $seasonJson = ([pscustomobject]$season | ConvertTo-Json -Compress)
            $body = '{"online":true,"season":' + $seasonJson + ',"season_rows":' + (To-JsonArray (Get-BoardRows $db $season.id)) + ',"all_rows":' + (To-JsonArray (Get-BoardRows $db $null)) + '}'
            Send-Text $ctx $body 200 "application/json; charset=utf-8"
            continue
        }
        if ($path -eq "/api/results" -and $ctx.Request.HttpMethod -eq "POST") {
            $reader = New-Object System.IO.StreamReader($ctx.Request.InputStream, [System.Text.Encoding]::UTF8)
            $payload = $reader.ReadToEnd() | ConvertFrom-Json
            $name = ([string]$payload.nickname).Trim()
            $gameId = [int]$payload.game_id
            $score = [int]$payload.score
            $duration = [int]$payload.duration_seconds
            $bad = $name.Length -lt 2 -or $name.Length -gt 16 -or $name -match '[^\p{L}\p{N}_]'
            $bad = $bad -or $gameId -lt 1 -or $gameId -gt 3
            $bad = $bad -or $score -lt 0 -or $score -gt 9999999
            $bad = $bad -or $duration -lt 1 -or $duration -gt 86400
            if ($bad) {
                Send-Json $ctx ([pscustomobject]@{ ok = $false; error = "bad result" }) 400
                continue
            }
            Send-Json $ctx (Add-Result $name $gameId $score $duration) 200
            continue
        }
        if ($ctx.Request.HttpMethod -eq "GET") {
            if ($path -eq "/") { $path = "/index.html" }
            $rel = $path.TrimStart("/").Replace("/", "\")
            $file = Join-Path $root $rel
            $rootFull = [System.IO.Path]::GetFullPath($root)
            if (-not $rootFull.EndsWith("\")) { $rootFull = $rootFull + "\" }
            $full = [System.IO.Path]::GetFullPath($file)
            if ($full.StartsWith($rootFull, [System.StringComparison]::OrdinalIgnoreCase) -and (Test-Path $full -PathType Leaf)) {
                Send-File $ctx $full
                continue
            }
        }
        $ctx.Response.StatusCode = 404
        $ctx.Response.Close()
    } catch {
        try {
            Send-Json $ctx ([pscustomobject]@{ ok = $false; error = $_.Exception.Message }) 500
        } catch { }
    }
}
