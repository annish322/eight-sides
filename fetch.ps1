# Downloads every source into cache/. No credentials needed. Any failure stops the run, so a broken source never replaces a good site.
# Works in Windows PowerShell 5.1 and PowerShell 7. Keep this file ASCII: 5.1 misreads anything else.
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'
$cache = "$PSScriptRoot/cache"; New-Item -ItemType Directory -Force $cache | Out-Null
$ua = 'EightSidesFanSite/1.0 (https://github.com/annish322/eight-sides)'

function Get-Url($url, $file) {
  foreach ($try in 1..3) {
    try {
      if ($file) { Invoke-WebRequest $url -OutFile $file -UserAgent $ua -UseBasicParsing -TimeoutSec 60; return }
      $r = Invoke-RestMethod $url -UserAgent $ua -TimeoutSec 60
      if ($r.error) { throw "$($r.error.code): $($r.error.info)" }
      return $r
    } catch { if ($try -eq 3) { throw "Could not fetch $url : $_" }; Start-Sleep (10 * $try) }
  }
}
function Save-Json($name, $data) { [IO.File]::WriteAllText("$cache/$name.json", (ConvertTo-Json $data -Depth 6 -Compress)) }

# Runs one Wikipedia query over any number of titles, 50 at a time, and follows "continue". Calls $each for every page.
function Invoke-Wiki($titles, $query, $each) {
  $names = @{}
  for ($i = 0; $i -lt $titles.Count; $i += 50) {
    $batch = $titles[$i..([Math]::Min($i + 49, $titles.Count - 1))]
    $more = ''
    do {
      $r = Get-Url "https://en.wikipedia.org/w/api.php?action=query&format=json&formatversion=2&redirects=1&$query$more&titles=$([uri]::EscapeDataString($batch -join '|'))"
      foreach ($m in @($r.query.normalized) + @($r.query.redirects)) { if ($m) { $names[$m.from] = $m.to } }
      foreach ($p in $r.query.pages) { & $each $p }
      $more = ''
      if ($r.continue) { foreach ($c in $r.continue.PSObject.Properties) { $more += "&$($c.Name)=$([uri]::EscapeDataString($c.Value))" } }
      Start-Sleep -Milliseconds 500
    } while ($more)
  }
  $names
}

# 1. Every UFC bout with its statistics
$repo = 'Greco1899/scrape_ufc_stats'
foreach ($f in 'event_details', 'fight_results', 'fight_stats', 'fighter_details', 'fighter_tott') {
  Get-Url "https://raw.githubusercontent.com/$repo/main/ufc_$f.csv" "$cache/$f.csv"
}

# 2. Wikipedia: rankings, champions, schedule, roster
$pages = @{}; $dates = @{}
$keep = { param($p) if ($p.revisions) { $pages[$p.title] = $p.revisions[0].slots.main.content; $dates[$p.title] = $p.revisions[0].timestamp } }
$rev = 'prop=revisions&rvprop=content|timestamp&rvslots=main'
[void](Invoke-Wiki @('UFC rankings', 'List of UFC champions', 'List of UFC events', 'List of current UFC fighters') $rev $keep)

# 3. Cards for scheduled events, and for events too recent to be in the bout data
$events = $pages['List of UFC events']; $past = $events.IndexOf('==Past events==', [StringComparison]::Ordinal)
if ($past -lt 0) { throw 'The events page changed: no "Past events" heading' }
$rows = $events.Substring(0, $past) + (($events.Substring($past) -split '\n\|-')[1..12] -join "`n")
$titles = @([regex]::Matches($rows, '(?m)^\|\s*\[\[([^\]|]+)') | ForEach-Object { $_.Groups[1].Value } | Where-Object { $_ -match '^UFC' -and $_ -notmatch 'Apex' } | Select-Object -Unique)
$alias = Invoke-Wiki $titles $rev $keep

# 4. Portraits, licences and readership for everyone on the roster or on the champions page
$people = New-Object Collections.Generic.HashSet[string]
foreach ($m in [regex]::Matches($pages['List of current UFC fighters'], '\{\{sortname\|([^|}]*)\|([^|}]*)(?:\|([^|}=]*))?([^}]*)\}\}')) {
  if ($m.Groups[4].Value -match 'nolink') { continue }
  $t = $m.Groups[3].Value.Trim(); if (-not $t) { $t = "$($m.Groups[1].Value.Trim()) $($m.Groups[2].Value.Trim())" }
  [void]$people.Add($t)
}
foreach ($m in [regex]::Matches($pages['List of current UFC fighters'], '(?m)^\|\{\{#invoke:flag[^\n]*\n\|\s*\[\[([^\]|]+)')) { [void]$people.Add($m.Groups[1].Value.Trim()) }
foreach ($m in [regex]::Matches($pages['List of UFC champions'], '\}\}\s*\[\[([^\]|#:]+)')) { [void]$people.Add($m.Groups[1].Value.Trim()) }
$bio = @{}
$names = Invoke-Wiki @($people) 'prop=pageimages|pageviews&piprop=thumbnail|name|original&pithumbsize=500&pilicense=free&pilimit=50&pvipdays=30' {
  param($p)
  if ($p.missing) { return }
  if (-not $bio[$p.title]) { $bio[$p.title] = @{ views = 0 } }
  $b = $bio[$p.title]
  if ($p.pageimage) { $b.file = $p.pageimage; $b.thumb = $p.thumbnail.source -replace '\?.*'; $b.width = $p.original.width }
  if ($p.pageviews) { $b.views = [int]($p.pageviews.PSObject.Properties | Measure-Object Value -Sum).Sum }
}
# The infobox at the top of each article has the best-kept career record
[void](Invoke-Wiki @($bio.Keys) 'prop=revisions&rvprop=content&rvslots=main&rvsection=0' {
  param($p)
  if (-not $p.revisions) { return }
  $n = @{ win = 0; loss = 0; draw = 0; nc = 0 }; $any = $false
  foreach ($m in [regex]::Matches($p.revisions[0].slots.main.content, '(?m)\|\s*mma_?(?:ko|sub|dec|dq|other)?_?(win|loss|draw|nc)(?:e?s)?\s*=[ \t]*(\d+)')) { $n[$m.Groups[1].Value] += [int]$m.Groups[2].Value; $any = $true }
  if ($any -and $bio[$p.title]) { $bio[$p.title].record = "$($n.win)-$($n.loss)" + $(if ($n.draw) { "-$($n.draw)" }) + $(if ($n.nc) { " ($($n.nc) NC)" }) }
})
$files = @($bio.Values | Where-Object { $_.file } | ForEach-Object { 'File:' + $_.file.Replace('_', ' ') } | Select-Object -Unique)
$credit = @{}
[void](Invoke-Wiki $files 'prop=imageinfo&iiprop=extmetadata|url&iiextmetadatafilter=Artist|LicenseShortName|LicenseUrl' {
  param($p)
  if (-not $p.imageinfo) { return }
  $x = $p.imageinfo[0].extmetadata
  $credit[$p.title] = @{ by = $x.Artist.value; lic = $x.LicenseShortName.value; licurl = $x.LicenseUrl.value; page = $p.imageinfo[0].descriptionurl }
})

Save-Json 'wiki' @{ pages = $pages; dates = $dates; alias = $alias }
Save-Json 'people' @{ bio = $bio; alias = $names; credit = $credit }
Save-Json 'meta' @{ fetched = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); bouts = (Get-Url "https://api.github.com/repos/$repo").pushed_at }
"Fetched $($pages.Count) pages, $($bio.Count) people, $($files.Count) portraits, $($credit.Count) credits"
