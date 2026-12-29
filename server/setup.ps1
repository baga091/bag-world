# Puts the Baga World server on Fly.io, from Windows. Paste this into PowerShell:
#   irm https://raw.githubusercontent.com/baga091/bag-world/main/server/setup.ps1 | iex
# Running it again is safe: the world, the players and the codes stay. It never sees your Fly.io password: you sign in on their page.
function Install-BagWorld {
    $ErrorActionPreference = 'Continue'; $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $from = if ($env:BAG_FROM) { $env:BAG_FROM } else { 'https://raw.githubusercontent.com/baga091/bag-world/main/server' }
    $keep = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Baga World codes.txt'
    function Say($t) { Write-Host ''; Write-Host $t -ForegroundColor Cyan }
    function Oops($t) { Write-Host ''; Write-Host $t -ForegroundColor Yellow; Write-Host 'Nothing is broken. You can paste the same line again to carry on from here.' -ForegroundColor Yellow }
    function New-Code($n) {
        $abc = 'abcdefghjkmnpqrstuvwxyz23456789'; $r = [Security.Cryptography.RandomNumberGenerator]::Create(); $b = New-Object byte[] 1; $out = ''
        while ($out.Length -lt $n) { $r.GetBytes($b); if ($b[0] -lt 248) { $out += $abc[$b[0] % $abc.Length] } }
        $out
    }

    Say '1 of 5  Getting the Fly.io program'
    if (-not (Get-Command flyctl -ErrorAction SilentlyContinue)) {
        $bin = Join-Path $HOME '.fly\bin'
        if (Test-Path (Join-Path $bin 'flyctl.exe')) { $env:Path += ";$bin" }
        else { Invoke-RestMethod 'https://fly.io/install.ps1' | Invoke-Expression; $ErrorActionPreference = 'Continue' }
    }
    if (-not (Get-Command flyctl -ErrorAction SilentlyContinue)) { Oops 'The Fly.io program did not install. Send Claude a picture of this window.'; return }

    Say '2 of 5  Signing in (your browser opens if you are not signed in yet)'
    flyctl auth whoami | Out-Null
    if ($LASTEXITCODE -ne 0) { flyctl auth login; if ($LASTEXITCODE -ne 0) { Oops 'The sign-in did not finish.'; return } }

    Say '3 of 5  Making a place for the world'
    $had = @{}
    if (Test-Path $keep) { foreach ($l in Get-Content $keep) { if ($l -match '^(App|Invite code|Owner code): (\S+)$') { $had[$Matches[1]] = $Matches[2] } } }
    $invite = if ($had['Invite code']) { $had['Invite code'] } else { New-Code 8 }
    $owner = if ($had['Owner code']) { $had['Owner code'] } else { New-Code 16 }
    $app = $had['App']
    if (-not $app) {
        foreach ($try in 'bagaworld', ('bagaworld-' + (New-Code 4))) {
            flyctl apps create $try -o personal --yes
            if ($LASTEXITCODE -eq 0) { $app = $try; break }
            Write-Host "The name $try did not work, trying another way..."
        }
        if (-not $app) { Oops 'Fly.io did not make the app. The reason is in the lines above. If it asks for a credit card, add it at https://fly.io/dashboard under Billing.'; return }
    }
    $text = "Baga World: keep this file to yourself`r`n`r`nInvite code: $invite`r`nOwner code: $owner`r`nApp: $app`r`n`r`nFriends get the invite code. The owner code is only for you.`r`n"
    [IO.File]::WriteAllText($keep, $text)
    flyctl secrets set "BAG_INVITE=$invite" "BAG_OWNER=$owner" -a $app --stage | Out-Null
    if ($LASTEXITCODE -ne 0) { Oops 'The codes could not be stored at Fly.io.'; return }

    Say '4 of 5  Starting the world (this takes a few minutes)'
    $dir = Join-Path ([IO.Path]::GetTempPath()) 'bag-world-server'; New-Item -ItemType Directory -Force $dir | Out-Null
    foreach ($f in 'Dockerfile', 'fly.toml', 'run.sh') {
        $t = $null; $t = (Invoke-WebRequest "$from/$f" -UseBasicParsing).Content
        if ($t -is [byte[]]) { $t = [Text.Encoding]::UTF8.GetString($t) }
        if (-not $t) { Oops "The file $f could not be downloaded."; return }
        [IO.File]::WriteAllText((Join-Path $dir $f), $t.Replace('APP_NAME', $app).Replace("`r`n", "`n"))
    }
    flyctl deploy $dir -a $app -c (Join-Path $dir 'fly.toml') --ha=false --yes
    if ($LASTEXITCODE -ne 0) { Oops 'The world did not start. The reason is in the lines above.'; return }

    Say '5 of 5  Getting its address'
    function Get-Ips { ((flyctl ips list -a $app --json) -join "`n") }
    $ips = Get-Ips
    if ($ips -notmatch '"\d+\.\d+\.\d+\.\d+"') { flyctl ips allocate-v4 --shared -a $app --yes | Out-Null; $ips = Get-Ips }
    if ($ips -notmatch '"[0-9a-fA-F]*:[0-9a-fA-F:]+"') { flyctl ips allocate-v6 -a $app | Out-Null; $ips = Get-Ips }
    $v4 = if ($ips -match '"(\d+\.\d+\.\d+\.\d+)"') { $Matches[1] }; $v6 = if ($ips -match '"([0-9a-fA-F]*:[0-9a-fA-F:]+)"') { $Matches[1] }
    flyctl certs add play.bagaworld.com -a $app | Out-Null
    if (-not $v4 -or -not $v6) { Oops 'The world runs, but its address could not be read.'; return }

    Write-Host ''; Write-Host 'The world is running.' -ForegroundColor Green
    Write-Host ''; Write-Host 'Add these two records in GoDaddy, under DNS for bagaworld.com:'
    Write-Host "  Type A      Name play   Value $v4"
    Write-Host "  Type AAAA   Name play   Value $v6"
    Write-Host ''; Write-Host 'Your two codes are saved on your Desktop, in "Baga World codes.txt". Keep the owner code to yourself.'
}
Install-BagWorld
