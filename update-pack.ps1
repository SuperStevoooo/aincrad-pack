# Aincrad client pack updater.
# Use: drag one or more of your own mod jars (AincradUI, saojob, ...) onto UPDATE-PACK.bat.
# Or run with no jars to just republish the pack (after you edit or add files under pack\).
#
# What it does:
#  1. uploads each jar to a GitHub Release (big files can't go in git itself)
#  2. writes pack\mods\<modid>.pw.toml pointing at that upload, with its hash
#  3. rebuilds pack\index.toml and pack\pack.toml (packwiz format)
#  4. commits and pushes, so players get it on their next Play
[CmdletBinding(PositionalBinding = $false)]
param(
    [switch]$NoPush,          # build only, don't upload or push (for testing)
    [string]$BaseUrlOverride, # testing only: serve own jars from somewhere else
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$Jars = @()
)

$ErrorActionPreference = 'Stop'
$Repo     = 'SuperStevoooo/aincrad-pack'
$Root     = $PSScriptRoot
$PackDir  = Join-Path $Root 'pack'
$Utf8     = New-Object System.Text.UTF8Encoding($false)
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Write-Text($path, $text) { [IO.File]::WriteAllText($path, $text.Replace("`r`n", "`n"), $Utf8) }
function Sha256($path) { (Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash.ToLower() }

function Get-ModInfo($jar) {
    $zip = [IO.Compression.ZipFile]::OpenRead($jar)
    try {
        $e = $zip.GetEntry('fabric.mod.json')
        if (-not $e) { throw "$jar has no fabric.mod.json, is it a Fabric mod?" }
        $r = New-Object IO.StreamReader($e.Open())
        $json = $r.ReadToEnd() | ConvertFrom-Json
        $r.Close()
        return $json
    } finally { $zip.Dispose() }
}

function Add-OwnJar($jarPath) {
    $jar  = (Resolve-Path -LiteralPath $jarPath).Path
    $info = Get-ModInfo $jar
    $file = Split-Path $jar -Leaf
    $tag  = ($info.id + '-' + $info.version) -replace '[^A-Za-z0-9._-]', '-'
    Write-Host "== $($info.name) $($info.version)  ($file)"

    if ($BaseUrlOverride) {
        $url = $BaseUrlOverride.TrimEnd('/') + '/' + [Uri]::EscapeDataString($file)
    } else {
        $url = "https://github.com/$Repo/releases/download/$tag/" + [Uri]::EscapeDataString($file)
        if (-not $NoPush) {
            $ErrorActionPreference = 'Continue'   # gh writes progress to stderr; don't treat that as a failure
            & cmd /c "gh release view $tag --repo $Repo >nul 2>&1"
            if ($LASTEXITCODE -eq 0) {
                & gh release upload $tag $jar --repo $Repo --clobber
            } else {
                & gh release create $tag $jar --repo $Repo --title "$($info.name) $($info.version)" --notes "Client mod file used by the Aincrad pack."
            }
            if ($LASTEXITCODE -ne 0) { throw "Upload to GitHub failed for $file" }
        }
    }

    $toml = @"
name = "$($info.name)"
filename = "$file"
side = "both"

[download]
url = "$url"
hash-format = "sha256"
hash = "$(Sha256 $jar)"
"@
    Write-Text (Join-Path $PackDir "mods\$($info.id).pw.toml") ($toml + "`n")
}

function Update-Index {
    $skip = @('pack.toml', 'index.toml')
    $lines = @('hash-format = "sha256"', '')
    Get-ChildItem -LiteralPath $PackDir -Recurse -File | Sort-Object FullName | ForEach-Object {
        $rel = $_.FullName.Substring($PackDir.Length + 1).Replace('\', '/')
        if ($skip -contains $rel) { return }
        $lines += '[[files]]'
        $lines += "file = `"$rel`""
        $lines += "hash = `"$(Sha256 $_.FullName)`""
        if ($rel.EndsWith('.pw.toml')) { $lines += 'metafile = true' }
        # Settings files are first-launch defaults only: never overwrite a player's own changes.
        if ($rel -eq 'options.txt' -or $rel.StartsWith('config/')) { $lines += 'preserve = true' }
        $lines += ''
    }
    $indexPath = Join-Path $PackDir 'index.toml'
    Write-Text $indexPath (($lines -join "`n") + "`n")

    $packPath = Join-Path $PackDir 'pack.toml'
    $pack = [IO.File]::ReadAllText($packPath)
    $pack = $pack -replace '(?m)^version = ".*"$', ('version = "' + (Get-Date -Format 'yyyy.MM.dd-HHmm') + '"')
    $pack = $pack -replace '(?ms)(\[index\].*?^hash = ")[0-9a-f]*(")', ('${1}' + (Sha256 $indexPath) + '${2}')
    Write-Text $packPath $pack
}

foreach ($j in $Jars) { Add-OwnJar $j }
Update-Index
Write-Host "Pack rebuilt."

if (-not $NoPush) {
    Push-Location $Root
    $ErrorActionPreference = 'Continue'   # git writes normal progress to stderr
    try {
        & git add -A
        & git commit -m ("Pack update " + (Get-Date -Format 'yyyy-MM-dd HH:mm'))
        & git push
        if ($LASTEXITCODE -ne 0) { throw "git push failed" }
    } finally { Pop-Location }
    Write-Host ""
    Write-Host "Done. Players get it next time they press Play (allow up to 5 minutes)." -ForegroundColor Green
}
