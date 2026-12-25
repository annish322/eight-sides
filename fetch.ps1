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
  if ($p.pageviews) { $d = @($p.pageviews.PSObject.Properties | Sort-Object Name | Where-Object { $null -ne $_.Value }); $b.views = [int]($d | Measure-Object Value -Sum).Sum; $b.week = [int]($d | Select-Object -Last 7 | Measure-Object Value -Sum).Sum; $b.days = $d.Count }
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

# 5. Ranking history: how the Wikipedia rankings page stood at the start of each month since it was created in August 2017.
# rank-history.json in the repository holds the months already read, so a run only asks for newer ones.
# shortcut: one more request a month until cache/rank-history.json is copied over the committed file; do that about once a year.
$old = "$PSScriptRoot/rank-history.json"; $snaps = [ordered]@{}
if (Test-Path $old) { foreach ($p in ([IO.File]::ReadAllText($old) | ConvertFrom-Json).PSObject.Properties) { $snaps[$p.Name] = $p.Value } }
$divisions = 'Heavyweight', 'Light heavyweight', 'Middleweight', 'Welterweight', 'Lightweight', 'Featherweight', 'Bantamweight', 'Flyweight', "Women's featherweight", "Women's bantamweight", "Women's flyweight", "Women's strawweight"
for ($m = [datetime]'2017-09-01'; $m -le [datetime]::UtcNow.Date; $m = $m.AddMonths(1)) {
  $k = $m.ToString('yyyy-MM'); if ($snaps[$k]) { continue }
  $r = Get-Url "https://en.wikipedia.org/w/api.php?action=query&format=json&formatversion=2&redirects=1&titles=UFC_rankings&prop=revisions&rvprop=content|timestamp&rvslots=main&rvlimit=1&rvdir=older&rvstart=$($k)-01T00:00:00Z"
  $v = $r.query.pages[0].revisions; if (-not $v) { continue }
  $text = $v[0].slots.main.content -replace '(?s)<!--.*?-->' -replace '(?si)<ref[^>]*/>|<ref.*?</ref>'
  $text = $text -replace '(?m)^\|\+\{\{big\|([^}]+)\}\}.*$', ('~== $1 ==' -replace '~', "`n")   # in 2019 the division was a table caption
  $text = [regex]::Replace($text, '(?m)^=.*=\s*$', { param($m) $m.Value -replace '\[\[(?:[^\]|]*\|)?([^\]]*)\]\]', '$1' })   # some headings were links
  $day = if ($text -match '(?:released|updated)(?: on)? ([A-Z]\w+ \d+, \d{4})') { [datetime]::Parse($Matches[1], [Globalization.CultureInfo]::InvariantCulture) } else { [datetime]$v[0].timestamp }
  $lists = [ordered]@{}
  foreach ($d in $divisions) {
    $h = [regex]::Match($text, "(?mi)^=+\s*$d\s*=+\s*$"); if (-not $h.Success) { continue }
    $s = $text.Substring($h.Index + $h.Length); $e = [regex]::Match($s, '(?m)^=='); if ($e.Success) { $s = $s.Substring(0, $e.Index) }
    $list = New-Object Collections.ArrayList; $used = @{}
    # Older layouts name the champion above the table, newer ones in its first row
    foreach ($c in [regex]::Matches($s, "(?i)(Interim )?Champion:[^\n\[]*\[\[([^\]|]+)(?:\|([^\]]+))?\]\]")) { [void]$list.Add(@($(if ($c.Groups[1].Success) { 'IC' } else { 'C' }), $c.Groups[2].Value, $c.Groups[3].Value)) }
    foreach ($row in ($s -split '\n\|-[^\n]*' | Select-Object -Skip 1)) {
      $first, $rest = $row.TrimStart() -split '\n', 2
      $pos = if ($first -match '\|\s*(IC|C)\s*\|') { $Matches[1] } elseif ($first -match "^[|!](?:[^|\[\n]*\|)?[\s']*(?:\{\{\w+\|)?T?(\d{1,2})\b") { $Matches[1] }
      if (-not $pos) { continue }
      $cell = @("$rest" -replace '\{\{[^{}]*\}\}' -replace '\[\[(?:File|Image):[^\]]*\]\]' -split '\n[|!]' | ForEach-Object { ($_ -replace '^[|!]').Trim(" '`n") } | Where-Object { $_ -match '[a-z]{2}' })[0]   # a fighter without an article is plain text
      if ("$cell" -match '\[\[|^$' -and "$rest" -match '\[\[(?!UFC |File:|Image:|List )([^\]|]+)(?:\|([^\]]+))?\]\]') { [void]$list.Add(@($pos, $Matches[1], $Matches[2])) }
      elseif ($cell -and $cell -notmatch '\[\[|Vacant') { [void]$list.Add(@($pos, $cell, '')) }
    }
    $lists[$d] = @(foreach ($x in $list) {
      $page = ($x[1] -replace '\s*\([^)]*\)$').Trim(); $shown = "$($x[2])".Trim(" '"); $key = "$($x[0])$page"
      if ($used[$key]) { continue }; $used[$key] = 1
      "$($x[0])|$page" + $(if ($shown -and $shown -ne $page) { "|$shown" })
    })
  }
  # Leave out a month whose page was half-edited or vandalised at the time
  if (@($lists.Keys | Where-Object { $lists[$_].Count -ge 10 }).Count -ge 10) { $snaps[$k] = @{ day = $day.ToString('yyyy-MM-dd'); meta = $text -match '(?m)^=+.*Meta rankings'; lists = $lists } } else { "No usable rankings page for $k" }
  Start-Sleep -Milliseconds 300
}
Save-Json 'rank-history' $snaps
Save-Json 'wiki' @{ pages = $pages; dates = $dates; alias = $alias }
Save-Json 'people' @{ bio = $bio; alias = $names; credit = $credit }
Save-Json 'meta' @{ fetched = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); bouts = (Get-Url "https://api.github.com/repos/$repo").pushed_at }
"Fetched $($pages.Count) pages, $($bio.Count) people, $($files.Count) portraits, $($credit.Count) credits"
