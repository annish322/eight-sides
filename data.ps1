# Turns cache/ into $fighters, $events, $rankings, $reigns and $meta, then checks them. Dot-sourced by build.ps1. Keep ASCII.
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
function Read-Json($n) { [IO.File]::ReadAllText("$PSScriptRoot/cache/$n.json") | ConvertFrom-Json }
function Read-Csv($n) { Import-Csv "$PSScriptRoot/cache/$n.csv" -Encoding UTF8 }
$wiki = Read-Json 'wiki'; $people = Read-Json 'people'; $meta = Read-Json 'meta'

# ---- Names
$odd = @{ [char]0x142 = 'l'; [char]0xF8 = 'o'; [char]0x111 = 'd'; [char]0x131 = 'i'; [char]0xDF = 'ss'; [char]0x259 = 'a'; [char]0xE6 = 'ae' }
function Get-Slug([string]$s) {
  $b = New-Object Text.StringBuilder
  foreach ($c in $s.ToLowerInvariant().Normalize('FormD').ToCharArray()) {
    if ($c -cmatch '[a-z0-9]') { [void]$b.Append($c) } elseif ($odd[$c]) { [void]$b.Append($odd[$c]) }
    elseif ($c -cmatch "[\s\-_:/]") { [void]$b.Append('-') }
  }
  ($b.ToString() -replace '-+', '-').Trim('-')
}
$slugOf = @{}   # any known spelling -> fighter slug
function Get-Fighter($name) { $k = Get-Slug $name; if ($slugOf[$k]) { $k = $slugOf[$k] }; $fighters[$k] }

# ---- Wikitext
function Remove-Refs($t) { $t -replace '(?s)<!--.*?-->' -replace '(?si)<ref[^>]*/>|<ref.*?</ref>' }
function Get-Plain([string]$t) {
  $t = [regex]::Replace($t, '\{\{age in days\|(\d+)\|(\d+)\|(\d+)[^}]*\}\}', { param($m) $n = [int][Math]::Floor(([datetime]::UtcNow - (New-Object datetime ([int]$m.Groups[1].Value), ([int]$m.Groups[2].Value), ([int]$m.Groups[3].Value))).TotalDays); "$n days so far" })
  $t = $t -replace '\{\{dts\|(\d+)\|?(\w*)\|?(\d*)[^}]*\}\}', '$2 $3, $1' -replace '\{\{(?:Tooltip|abbr)\|([^|}]*)[^}]*\}\}', '$1'
  do { $was = $t; $t = [regex]::Replace($t, '\{\{([^{}]*)\}\}', { param($m) $p = $m.Groups[1].Value -split '\|'; if ($p[0].Trim() -match '^(small|nowrap|nobr|center|nts)$' -and $p.Count -gt 1) { ($p[1..($p.Count - 1)] -join '|') } else { '' } }) } while ($t -ne $was)
  $t = $t -replace '\[\[(?:[^\]|]*\|)?([^\]]*)\]\]', '$1' -replace '\[https?://\S+ ?([^\]]*)\]', '$1' -replace '<sub>|</sub>' -replace '<[^>]+>', ' ' -replace "'{2,}"
  ([Net.WebUtility]::HtmlDecode($t) -replace '\s+', ' ').Trim()
}
# Rows of the first table after $from, each an array of raw cells. Row and column spans are repeated into the cells they cover.
function Get-Table([string]$t, [int]$from = 0) {
  $a = $t.IndexOf('{|', $from, [StringComparison]::Ordinal); $z = $t.IndexOf("`n|}", $a, [StringComparison]::Ordinal); $rows = New-Object Collections.ArrayList; $span = @{}
  foreach ($chunk in ($t.Substring($a, $z - $a) -split '\n\|-[^\n]*')) {
    $cells = New-Object Collections.ArrayList
    foreach ($line in ($chunk -split "\n")) {
      if ($line -match '^\s*[|!](?![+}])(.*)$') { foreach ($c in ($Matches[1] -split '\|\||!!')) { [void]$cells.Add($c) } }
      elseif ($cells.Count) { $cells[$cells.Count - 1] += "`n$line" }
    }
    if ($line -match '^\{\|' -or -not $cells.Count) { continue }
    $row = New-Object Collections.ArrayList; $i = 0
    while ($i -lt $cells.Count -or $span[$row.Count]) {
      $n = $row.Count
      if ($span[$n]) { [void]$row.Add($span[$n].text); if (--$span[$n].left -le 0) { $span.Remove($n) }; continue }
      $c = $cells[$i++]; $attr = ''
      if ($c -match '^([^|\[{]*?)\|(?!\|)([\s\S]*)$' -or $c -match '^(\s*(?:row|col)span[^{]*)([\s\S]*)$') { $attr = $Matches[1]; $c = $Matches[2] }
      $wide = if ($attr -match 'colspan\D{0,3}(\d+)') { [int]$Matches[1] } else { 1 }
      $tall = if ($attr -match 'rowspan\D{0,3}(\d+)') { [int]$Matches[1] } else { 1 }
      foreach ($w in 1..$wide) { if ($tall -gt 1) { $span[$row.Count] = @{ text = $c; left = $tall - 1 } }; [void]$row.Add($c) }
    }
    [void]$rows.Add($row.ToArray())
  }
  , $rows.ToArray()
}
function Get-Section([string]$t, [string]$pattern) {
  $m = [regex]::Match($t, "(?m)^(=+)\s*$pattern.*$"); if (-not $m.Success) { throw "Heading not found: $pattern" }
  $rest = $t.Substring($m.Index + $m.Length); $n = $m.Groups[1].Length
  $e = [regex]::Match($rest, "(?m)^={2,$n}[^=]"); if ($e.Success) { $rest.Substring(0, $e.Index) } else { $rest }
}
function ConvertTo-Day($s) { $d = [datetime]::MinValue; if ([datetime]::TryParse($s, $inv, 'None', [ref]$d)) { $d } }

# ---- Countries, from the flag codes Wikipedia uses
$country = @{}
foreach ($c in [Globalization.CultureInfo]::GetCultures('SpecificCultures')) { try { $r = New-Object Globalization.RegionInfo $c.Name; $country[$r.ThreeLetterISORegionName] = $r.EnglishName } catch { } }
('IRE=Ireland;DRC=DR Congo;LIT=Lithuania;SER=Serbia;US=United States;ENG=England;SCO=Scotland;WAL=Wales;NIR=Northern Ireland;GER=Germany;NED=Netherlands;NLD=Netherlands;SUI=Switzerland;DEN=Denmark;POR=Portugal;CRO=Croatia;BUL=Bulgaria;GRE=Greece;MYA=Myanmar;PHI=Philippines;INA=Indonesia;RSA=South Africa;' +
  'CHI=Chile;PAR=Paraguay;URU=Uruguay;MGL=Mongolia;UAE=United Arab Emirates;IRI=Iran;KSA=Saudi Arabia;NGR=Nigeria;ALG=Algeria;LAT=Latvia;SLO=Slovenia;PUR=Puerto Rico;ANG=Angola;CGO=Congo;COD=DR Congo;ZIM=Zimbabwe;KOR=South Korea;' +
  'USA=United States;GBR=United Kingdom;UK=United Kingdom;CZE=Czech Republic;CHN=China;TUR=Turkey;BIH=Bosnia and Herzegovina;MDA=Moldova;TWN=Taiwan;HKG=Hong Kong;CMR=Cameroon;SUR=Suriname;ABW=Aruba;ARU=Aruba;TJK=Tajikistan;UGA=Uganda;' +
  'GUM=Guam;GUY=Guyana;KGZ=Kyrgyzstan;TKM=Turkmenistan;MTQ=Martinique;VIE=Vietnam;MAS=Malaysia;GUA=Guatemala;CRC=Costa Rica;HAI=Haiti;SEN=Senegal;CPV=Cape Verde;SVK=Slovakia;GHA=Ghana;TON=Tonga;SAM=Samoa;BLR=Belarus;CUB=Cuba') -split ';' |
  ForEach-Object { $k, $v = $_ -split '='; $country[$k] = $v }
$noFlag = @{}
function Get-Country($cell) {
  if ($cell -match '\{\{(?:flagicon|flag|flagcountry|#invoke:flag\|\w+)\|([^|}]+)') { $k = $Matches[1].Trim(); if ($country[$k]) { $country[$k] } elseif ($k.Length -gt 3) { $k } else { $noFlag[$k] = 1; $null } }
}

# ---- Fighters in the bout data
$fighters = @{}; $byDob = @{}
function Add-Fighter($name) {
  $s = Get-Slug $name
  if (-not $fighters[$s]) { $fighters[$s] = @{ slug = $s; name = $name; bouts = (New-Object Collections.ArrayList); titles = @(); rank = $null; champ = $null; active = $false; views = 0 } }
  $fighters[$s]
}
$nick = @{}; foreach ($r in Read-Csv 'fighter_details') { $nick[$r.URL] = $r.NICKNAME }
$sheets = @{}; foreach ($r in Read-Csv 'fighter_tott') { $k = $r.FIGHTER.Trim() -replace '\s+', ' '; if (-not $sheets[$k]) { $sheets[$k] = @() }; $sheets[$k] += $r }
$lbs = @{ 'Strawweight' = 115; 'Flyweight' = 125; 'Bantamweight' = 135; 'Featherweight' = 145; 'Lightweight' = 155; 'Welterweight' = 170; 'Middleweight' = 185; 'Light Heavyweight' = 205; 'Heavyweight' = 265 }
function Get-Sheet($name, $class) {
  $all = $sheets[$name]; if (-not $all -or $all.Count -eq 1) { return $all }
  # Two people share this name: the bout belongs to whichever one is listed closest to its weight class
  $w = $lbs[$class -replace "^Women's "]; if (-not $w) { return $all[0] }
  $all | Sort-Object { [Math]::Abs([int]($_.WEIGHT -replace '\D') - $w) } | Select-Object -First 1
}
function Get-BoutFighter($name, $class) {
  $name = $name.Trim() -replace '\s+', ' '; $x = Get-Sheet $name $class
  $shared = $sheets[$name] -and $sheets[$name].Count -gt 1
  $f = Add-Fighter $(if ($shared) { "$name $($x.WEIGHT -replace '\D')" } else { $name })
  if (-not $f.src) {
    $f.name = $name; $f.src = 1; $f.shared = $shared
    if ($x) { $f.nick = $nick[$x.URL]; $f.height = $x.HEIGHT -replace '^--$'; $f.reach = $x.REACH -replace '^--$'; $f.stance = $x.STANCE; $f.weight = [int]($x.WEIGHT -replace '\D'); $f.born = ConvertTo-Day $x.DOB }
    if ($f.born) { $k = $f.born.ToString('yyyyMMdd'); if (-not $byDob[$k]) { $byDob[$k] = @() }; $byDob[$k] += $f }
  }
  $f
}

# ---- Statistics: one total per fighter per bout
$pair = New-Object 'Collections.Generic.Dictionary[string,int[]]'   # "7 of 13" -> 7, 13
$rows = Read-Csv 'fight_stats'; $cols = 'SIG.STR.', 'TD', 'HEAD', 'BODY', 'LEG'
foreach ($r in $rows) { foreach ($c in $cols) { $s = $r.$c; if (-not $pair.ContainsKey($s)) { $pair[$s] = if ($s -match '^(\d+) of (\d+)$') { [int[]]($Matches[1], $Matches[2]) } else { [int[]](0, 0) } } } }
$stat = @{}; $seen = New-Object Collections.Generic.HashSet[string]
foreach ($r in $rows) {
  if (-not $r.'SIG.STR.' -or -not $seen.Add("$($r.EVENT)|$($r.BOUT)|$($r.ROUND)|$($r.FIGHTER)")) { continue }
  $k = "$($r.EVENT.Trim())|$($r.BOUT -replace '\s+', ' ')|$($r.FIGHTER.Trim() -replace '\s+', ' ')"
  $s = $stat[$k]; if (-not $s) { $s = $stat[$k] = @{ kd = 0; sl = 0; sa = 0; tl = 0; ta = 0; sub = 0; ctrl = 0; head = 0; body = 0; leg = 0 } }
  $p = $pair[$r.'SIG.STR.']; $s.sl += $p[0]; $s.sa += $p[1]; $p = $pair[$r.TD]; $s.tl += $p[0]; $s.ta += $p[1]
  $s.kd += [int][double]$r.KD; $s.sub += [int][double]$r.'SUB.ATT'
  if ($r.CTRL -match '^(\d+):(\d+)$') { $s.ctrl += 60 * [int]$Matches[1] + [int]$Matches[2] }
  $s.head += $pair[$r.HEAD][0]; $s.body += $pair[$r.BODY][0]; $s.leg += $pair[$r.LEG][0]
}

# ---- Events and bouts
$events = New-Object Collections.ArrayList; $eventBy = @{}
function Add-Event($name, $date, $place) {
  $s = Get-Slug $name; if ($eventBy[$s]) { $s += '-' + $date.ToString('yyyy-MM-dd') }
  $e = @{ slug = $s; name = $name; date = $date; place = $place; bouts = (New-Object Collections.ArrayList); done = $true }
  $eventBy[$s] = $e; [void]$events.Add($e); $e
}
$byName = @{}; $skipped = @()
foreach ($r in Read-Csv 'event_details') { $n = $r.EVENT.Trim(); $byName[$n] = Add-Event $n ([datetime]::Parse($r.DATE, $inv)) (($r.LOCATION -split ', ' | Select-Object -Unique) -join ', ') }
$seen.Clear()
foreach ($r in Read-Csv 'fight_results') {
  if (-not $seen.Add($r.URL)) { continue }
  $e = $byName[$r.EVENT.Trim()]; if (-not $e) { $skipped += $r.EVENT; continue }   # Road to UFC, a separate qualifying series with no dates in the data
  $bout = $r.BOUT -replace '\s+', ' '; $n = $bout -split ' vs\. '; $o = $r.OUTCOME -split '/'
  $class = $r.WEIGHTCLASS.Trim(); $title = $class -match '^UFC .*(Title|Championship) Bout' -and $class -notmatch 'Tournament|BMF'
  $class = $class -replace '^UFC (Interim )?' -replace ' (Title|Championship)? ?Bout$'; if ($class -match 'Tournament') { $class = 'Tournament' } elseif ($class -eq 'BMF') { $class = 'Symbolic BMF belt' } elseif ($class -eq 'Catch Weight') { $class = 'Catchweight' }
  $round = [int]$r.ROUND; $secs = 0; $t = $r.TIME -split ':'
  $len = if ($r.'TIME FORMAT' -match '\(([\d-]+)\)') { $Matches[1] -split '-' } else { @() }
  for ($i = 0; $i -lt $round - 1; $i++) { $secs += 60 * [int]$len[$i] }; $secs += 60 * [int]$t[0] + [int]$t[1]
  $b = @{ event = $e; class = $class; title = $title; interim = $r.WEIGHTCLASS -match 'Interim'; method = ($r.METHOD.Trim() -replace '^Decision - (\w+)', '$1 decision'); detail = $r.DETAILS; round = $round; time = $r.TIME; secs = $secs; ref = $r.REFEREE
    a = (Get-BoutFighter $n[0] $class); b = (Get-BoutFighter $n[1] $class); ra = $o[0]; rb = $o[1]
    sa = $stat["$($r.EVENT.Trim())|$bout|$($n[0].Trim())"]; sb = $stat["$($r.EVENT.Trim())|$bout|$($n[1].Trim())"] }
  if ($b.rb -eq 'W') { $b.a, $b.b = $b.b, $b.a; $b.ra, $b.rb = $b.rb, $b.ra; $b.sa, $b.sb = $b.sb, $b.sa }
  [void]$e.bouts.Add($b)
}

# ---- Current roster
$roster = Remove-Refs $wiki.pages.'List of current UFC fighters'; $unmatched = @()
$joined = @{}; foreach ($f in $fighters.Values) { $joined[$f.slug -replace '-'] = $f }
$other = @{ 'carlos-diego-ferreira' = 'diego-ferreira'; 'zachary-reese' = 'zach-reese'; 'cameron-rowston' = 'cam-rowston'; 'cameron-nelson' = 'cam-nelson'; 'joseph-kropschot' = 'joe-kropschot'; 'thomas-gantt' = 'tommy-gantt'; 'mehemmedeli-osmanli' = 'mahammadali-osmanli'; 'ilimbek-akylbek-uulu' = 'ilimbek-akylbek' }; $slugOf['cris-cyborg'] = 'cristiane-justino'   # names no rule can connect
foreach ($m in [regex]::Matches((Get-Section $roster 'Debuted fighters=='), "(?m)^===\s*([^=(]+?)s? \([^=]*===")) {
  $div = $m.Groups[1].Value.Trim(); $div = $div.Substring(0, 1).ToUpper() + $div.Substring(1).ToLower()
  foreach ($c in (Get-Table (Get-Section $roster 'Debuted fighters==') $m.Index)) {
    if ($c.Count -lt 9 -or $c[2] -notmatch 'age nts') { continue }
    if ($c[1] -match '\{\{sortname\|([^|}]*)\|([^|}]*)(?:\|([^|}=]*))?') { $last = $Matches[2].Trim(); $name = "$($Matches[1].Trim()) $last".Trim(); $page = if ($Matches[3]) { $Matches[3].Trim() } else { $name } }
    else { $name = Get-Plain $c[1]; $page = if ($c[1] -match '\[\[([^\]|]+)') { $Matches[1] } else { $name }; $last = ($name -replace ' (Jr\.|Sr\.|I+)$' -split ' ')[-1] }
    $born = if ($c[2] -match '\|(\d{4})\|(\d+)\|(\d+)') { New-Object datetime ([int]$Matches[1]), ([int]$Matches[2]), ([int]$Matches[3]) }
    $f = $null
    if ($born) { $f = @($byDob[$born.ToString('yyyyMMdd')] | Where-Object { $_ -and -not $_.active -and @((Get-Slug $_.name) -split '-' | Where-Object { $_.Length -gt 2 -and (Get-Slug $name) -split '-' -contains $_ }).Count })[0] }
    if (-not $f) {
      $s = Get-Slug $name; $w = $s -split '-'
      # Same spelling; then the namesake in this division; then "Doo-ho Choi" as "Dooho Choi", either name order; then first and last name only
      foreach ($k in $s, "$s-$($lbs[$div -replace "^Women's "])", ($w -join ''), ((($w | Select-Object -Skip 1) -join '') + $w[0]), ($w[0] + $w[-1]), $other[$s]) {
        if ($f = $joined["$k" -replace '-']) { if ($f.active -or ($f.shared -and $k -notmatch '\d$')) { $f = $null } else { break } }
      }
      if ($f.born -and $born -and [Math]::Abs(($f.born - $born).TotalDays) -gt 31) { $f.born = $born = $null }   # the sources disagree, so show no age
    }
    if (-not $f) { $unmatched += $name; $f = Add-Fighter $name }
    $slugOf[(Get-Slug $name)] = $f.slug; $slugOf[(Get-Slug $page)] = $f.slug
    $f.name = $name; $f.active = $true; $f.last = $last; $f.page = $page; $f.div = $div; $f.from = Get-Country $c[0]
    if ($born) { $f.born = $born }; $k = Get-Plain $c[4]; if ($k) { $f.nick = $k }
    $f.record = (Get-Plain $c[8]) -replace [char]0x2013, '-'
  }
}

# ---- Cards from Wikipedia, for scheduled events and any event the bout data doesn't have yet
function Get-Card($title) {
  $to = $wiki.alias.$title; if (-not $to) { $to = $title }; $text = $wiki.pages.$to; if (-not $text) { return }
  $text = Remove-Refs $text
  foreach ($m in [regex]::Matches($text, '(?s)\{\{MMAevent bout\s*\|(.*?)\n\}\}')) {
    $v = ($m.Groups[1].Value -replace '\[\[([^\]|]*)\|([^\]]*)\]\]', '[[$1^$2]]') -split '\|' | ForEach-Object { $_.Trim() }
    if ($v.Count -lt 4) { continue }
    $x = foreach ($n in $v[1], $v[3]) { ($n -replace '\[\[([^\]^]*)\^([^\]]*)\]\]', '[[$1|$2]]') -replace '\s*\(i?c\)\s*$' }
    , @((Get-Plain $v[0]), $x[0], $x[1], $v[2], (Get-Plain $v[4]), $v[5], $v[6], (Get-Plain ($v[7] -replace '\^', '|')))
  }
  $s = [regex]::Match($text, '(?s)==\s*Announced bouts\s*==(.*?)\n=='); if ($s.Success) {
    foreach ($m in [regex]::Matches($s.Groups[1].Value, '(?m)^\*\s*(.+?) bout:\s*(.+?) vs\. (.+)$')) { , @((Get-Plain $m.Groups[1].Value), $m.Groups[2].Value, $m.Groups[3].Value, 'vs.', '', '', '', '') }
  }
}
function Get-CardFighter($raw) {
  $f = $null; if ($raw -match '\[\[([^\]|]+)') { $f = Get-Fighter $Matches[1] }
  $n = (Get-Plain $raw) -replace '\s*\(i?c\)$'; if (-not $f) { $f = Get-Fighter $n }
  if ($f) { $f } else { @{ name = $n } }
}
$onDay = @{}; foreach ($e in $events) { $onDay[$e.date] = $e }
$list = Remove-Refs $wiki.pages.'List of UFC events'; $newest = $events[0].date; $upcoming = New-Object Collections.ArrayList
foreach ($part in 'Scheduled events', 'Past events') {
  $past = $part -eq 'Past events'
  foreach ($c in (Get-Table (Get-Section $list "$part"))) {
    if ($past) { $c = @($c | Select-Object -Skip 1) }
    if ($c.Count -lt 4) { continue }
    $date = ConvertTo-Day (Get-Plain $c[1]); $name = Get-Plain $c[0]; if (-not $date -or $name -notmatch 'UFC') { continue }
    if ($past -and $date -le $newest) { $e = foreach ($n in 0, 1, -1) { $x = $onDay[$date.AddDays($n)]; if ($x) { $x; break } }; if ($e) { $e.venue = Get-Plain $c[2]; $e.crowd = (Get-Plain $c[4]) -replace '[^\d,]' }; continue }
    $e = Add-Event $name $date (Get-Plain $c[3]); $e.venue = Get-Plain $c[2]; $e.done = $past; $e.wiki = $true
    $title = if ($c[0] -match '\[\[([^\]|]+)') { $Matches[1] }
    if ($title) {
      foreach ($r in (Get-Card $title)) {
        $method = $r[4] -replace '^Decision \((\w+)\).*', '$1 decision'
        $b = @{ event = $e; class = $r[0]; title = $r[7] -match '^For the.*UFC.*Championship'; interim = $r[7] -match 'interim'; note = $r[7]; a = (Get-CardFighter $r[1]); b = (Get-CardFighter $r[2]); method = $method; round = $r[5]; time = $r[6] }
        if ($past) { $b.ra, $b.rb = if ($r[3] -match 'def') { 'W', 'L' } elseif ($method -match '^No contest') { 'NC', 'NC' } else { 'D', 'D' } }
        [void]$e.bouts.Add($b)
      }
    }
    if (-not $past) { [void]$upcoming.Add($e) }
  }
}
$upcoming = @($upcoming | Sort-Object { $_.date }); $completed = @($events | Where-Object { $_.done } | Sort-Object { $_.date } -Descending)
foreach ($e in $completed) { foreach ($b in $e.bouts) {
    if ($b.a.slug) { [void]$b.a.bouts.Add(@{ bout = $b; res = $b.ra; opp = $b.b; me = $b.sa; him = $b.sb }) }
    if ($b.b.slug) { [void]$b.b.bouts.Add(@{ bout = $b; res = $b.rb; opp = $b.a; me = $b.sb; him = $b.sa }) }
  } }
foreach ($e in $upcoming) { foreach ($b in $e.bouts) { foreach ($p in @($b.a, $b.b), @($b.b, $b.a)) { if ($p[0].slug -and -not $p[0].next) { $p[0].next = @{ opp = $p[1]; event = $e } } } } }

# ---- Rankings
$text = Remove-Refs $wiki.pages.'UFC rankings'; $rankings = @(); $ranked = [regex]::Match($text, 'Rankings released on (\w+ \d+, \d{4})').Groups[1].Value
if (-not $ranked) { throw 'No release date on the rankings page' }
foreach ($d in 'Heavyweight', 'Light heavyweight', 'Middleweight', 'Welterweight', 'Lightweight', 'Featherweight', 'Bantamweight', 'Flyweight', "Women's bantamweight", "Women's flyweight", "Women's strawweight") {
  $block = Get-Section $text "(?i)$([regex]::Escape($d))\s*="   # the first match is the current Meta ranking; the older media ranking comes later
  $rows = foreach ($c in (Get-Table $block)) {
    if ($c.Count -lt 6) { continue }
    $pos = Get-Plain $c[0]; if ($pos -notmatch '^(C|IC|\d+)') { continue }
    $name = Get-Plain $c[2]; $f = $null; if ($c[2] -match '\[\[([^\]|]+)') { $f = Get-Fighter $Matches[1] }; if (-not $f) { $f = Get-Fighter $name }
    if (-not $f) { $f = Add-Fighter $name; $unmatched += "$name (ranked)" }
    if (-not $f.from) { $f.from = Get-Country $c[1] }
    $move = if ($c[4] -match '\{\{fluc\|(-?\d+)') { [int]$Matches[1] } elseif ($c[4] -match 'new entry') { 'new' } else { 0 }
    $row = @{ pos = [regex]::Match($pos, '^(IC|C|\d+)').Value; f = $f; record = (Get-Plain $c[3]) -replace [char]0x2013, '-'; move = $move; div = $d }
    if ($pos -match '^C') { $f.champ = $d } elseif ($pos -match '^IC') { $f.interim = $d } elseif (-not $f.rank) { $f.rank = [int]($pos -replace '\D'); $f.rankDiv = $d }
    $f.record = $row.record   # kept more current than the roster table
    $row
  }
  $rankings += , @{ div = $d; rows = @($rows) }
}

# ---- Championship reigns
$champs = Remove-Refs $wiki.pages.'List of UFC champions'; $reigns = @()
foreach ($d in @($rankings.div) + "Women's featherweight") {
  $items = foreach ($c in (Get-Table (Get-Section $champs "(?i)$([regex]::Escape($d)) championship\s*="))) {
    $line = Get-Plain $c[0]; if ($c.Count -lt 5 -or $line -eq 'Name' -or (Get-Plain $c[1]) -eq 'Name') { continue }
    if ($c[0] -eq $c[1]) { @{ note = $line }; continue }
    if ($c[1] -notmatch '\[\[([^\]|]+)') { continue }
    $f = Get-Fighter $Matches[1]; $name = (Get-Plain (($c[1] -split '<br')[0])) -replace '\s*\(\d\)$'; if (-not $f) { $f = Get-Fighter $name }
    if (-not $f) { $f = @{ name = $name } } elseif (-not $f.from) { $f.from = Get-Country $c[1]; if (-not $f.page) { $f.page = $Matches[1]; $c[1] -match '\[\[([^\]|]+)' | Out-Null; $f.page = $Matches[1] } }
    $defs = @([regex]::Matches($c[5], '(?s)\d+\.\s*(def\..*?|drew.*?)(?=<br|\n|$|\}\})') | ForEach-Object { Get-Plain $_.Groups[1].Value })
    $r = @{ div = $d; n = $line; f = $f; how = (Get-Plain ([regex]::Match($c[1], '(?s)<br.*').Value)); event = (Get-Plain (($c[2] -split '<br')[0])); date = (Get-Plain $c[3]); days = (Get-Plain $c[4]) -replace '\s*\(.*' -replace ([char]0x2014); defs = $defs; interim = ($line -notmatch '^\d') }
    if ($f.slug) { $f.titles += , $r }
    $r
  }
  $reigns += , @{ div = $d; items = @($items) }
}

# ---- Portraits and readership
foreach ($f in $fighters.Values) {
  if (-not $f.page) { continue }
  $p = $people.alias.($f.page); if (-not $p) { $p = $f.page }; $b = $people.bio.$p; if (-not $b) { continue }
  $f.views = [int]$b.views; $rest = [int]$b.days - 7; if ($rest -ge 14) { $f.week = [int]$b.week; $f.trend = ($b.week / 7) / [Math]::Max(1, ($b.views - $b.week) / $rest) }; $f.records = @($b.record, $f.record)
  if ($b.thumb -match '^https://(thumb|upload)\.wikimedia\.org/') { $f.thumb = $b.thumb; $f.width = $b.width; $f.credit = $people.credit.('File:' + $b.file.Replace('_', ' ')) }
}

# ---- Career figures. A rate exists only when there are bouts with statistics behind it.
function Get-Rate($a, $b, $times = 1) { if ($b) { $times * $a / $b } }
$axes = 'slpm', 'acc', 'def', 'td15', 'tddef', 'sub15'
foreach ($f in $fighters.Values) {
  $t = @{ n = 0; secs = 0; kd = 0; sl = 0; sa = 0; tl = 0; ta = 0; sub = 0; ctrl = 0; head = 0; body = 0; leg = 0; osl = 0; osa = 0; otl = 0; ota = 0 }
  $w = @{ W = 0; L = 0; D = 0; NC = 0; ko = 0; sub = 0; dec = 0; dq = 0; all = 0 }; $f.cage = 0
  foreach ($x in $f.bouts) {
    $w[$x.res]++; $w.all++; $f.cage += [int]$x.bout.secs
    if ($x.res -eq 'W') { switch -regex ($x.bout.method) { 'KO' { $w.ko++; break } 'ubmission' { $w.sub++; break } 'decision' { $w.dec++; break } default { $w.dq++ } } }
    if ($x.me -and $x.him) {
      $t.n++; $t.secs += $x.bout.secs; foreach ($k in 'kd', 'sl', 'sa', 'tl', 'ta', 'sub', 'ctrl', 'head', 'body', 'leg') { $t[$k] += $x.me[$k] }
      $t.osl += $x.him.sl; $t.osa += $x.him.sa; $t.otl += $x.him.tl; $t.ota += $x.him.ta
    }
  }
  # Career record: the fighter's own article first, then the rankings or roster table. Skip any that is behind the UFC fights we can count.
  $f.record = @($(if ($f.records) { $f.records } else { $f.record }) | Where-Object { $_ -match '^(\d+)-(\d+)' -and [int]$Matches[1] -ge $w.W -and [int]$Matches[2] -ge $w.L })[0]
  $f.ufc = $w; $f.ufcRecord = "$($w.W)-$($w.L)" + $(if ($w.D) { "-$($w.D)" }) + $(if ($w.NC) { " ($($w.NC) NC)" })
  if ($t.n) {
    $min = $t.secs / 60
    $t.slpm = Get-Rate $t.sl $min; $t.sapm = Get-Rate $t.osl $min; $t.acc = Get-Rate $t.sl $t.sa 100; $t.def = if ($t.osa) { 100 - 100 * $t.osl / $t.osa }
    $t.td15 = Get-Rate $t.tl $min 15; $t.tdacc = Get-Rate $t.tl $t.ta 100; $t.tddef = if ($t.ota) { 100 - 100 * $t.otl / $t.ota }
    $t.sub15 = Get-Rate $t.sub $min 15; $t.kd15 = Get-Rate $t.kd $min 15; $t.ctrlpct = Get-Rate $t.ctrl $t.secs 100
    $f.stats = $t
  }
}
# Percentiles against current fighters with at least 3 measured bouts
$pool = @($fighters.Values | Where-Object { $_.active -and $_.stats.n -ge 3 }); $sorted = @{}; $avg = @{}
foreach ($k in $axes + 'tdacc' + 'sapm') { $v = [double[]]@($pool | ForEach-Object { $_.stats[$k] } | Where-Object { $null -ne $_ }); [Array]::Sort($v); $sorted[$k] = $v; $avg[$k] = $v[[int]($v.Count / 2)] }
foreach ($f in $fighters.Values) {
  if ($f.stats.n -lt 3) { continue }
  $f.pct = @(foreach ($k in $axes) { $v = $f.stats[$k]; if ($null -eq $v) { $null } else { $i = [Array]::BinarySearch($sorted[$k], [double]$v); if ($i -lt 0) { $i = -bnot $i }; [int](100 * $i / $sorted[$k].Count) } })
}

# ---- Ranking history: one reading a month from the Wikipedia page, then today's list
$divAll = @($rankings.div) + "Women's featherweight"; $snaps = New-Object Collections.ArrayList; $rankRows = 0; $rankLost = @()
$formerly = @{ 'katlyn-chookagian' = 'katlyn-cerminara'; 'tecia-torres' = 'tecia-pennington'; 'michelle-waterson' = 'michelle-waterson-gomez'; 'yana-kunitskaya' = 'yana-santos'; 'joanne-calderwood' = 'joanne-wood'; 'nina-ansaroff' = 'nina-nunes'; 'alexander-romanov' = 'alexandr-romanov'; 'sergey-spivak' = 'serghei-spivac'; 'jung-chan-sung' = 'chan-sung-jung'; 'magomed-bibulatov' = 'bibulatov-magomed'; 'ronaldo-souza' = 'jacare-souza'; 'bobby-green' = 'king-green'; 'weili-zhang' = 'zhang-weili'; 'ariane-lipski' = 'ariane-da-silva'; 'ulka-sasaki' = 'yuta-sasaki'; 'brianna-van-buren' = 'brianna-fortino'; 'livia-renata-souza' = 'livinha-souza'; 'antonio-rogerio-nogueira' = 'rogerio-nogueira'; 'yadong-song' = 'song-yadong'; 'xiaonan-yan' = 'yan-xiaonan'; 'alex-volkanovski' = 'alexander-volkanovski'; 'alexey-oleynik' = 'aleksei-oleinik'; 'oleksiy-oliynyk' = 'aleksei-oleinik'; 'stephen-erceg' = 'steve-erceg'; 'melissa-dixon' = 'melissa-mullins'; 'jung-chansung' = 'chan-sung-jung'; 'dariya-zheleznyakova' = 'daria-zhelezniakova' }   # maiden names and other spellings
foreach ($p in (Read-Json 'rank-history').PSObject.Properties) {
  $lists = @{}
  foreach ($l in $p.Value.lists.PSObject.Properties) {
    $lists[$l.Name] = @(foreach ($x in $l.Value) {
      $pos, $page, $shown = $x -split '\|'; $f = $null; $rankRows++; if (-not $shown) { $shown = $page }; if ($shown -match '^(Vacant|\W+)$') { continue }
      foreach ($n in $page, $shown, $formerly[(Get-Slug $page)]) { if (-not $f -and $n) { $f = $fighters["$(Get-Slug $n)-$($lbs[$l.Name -replace "^Women's "])"] }; if (-not $f -and $n) { $f = Get-Fighter $n } }
      if (-not $f) { $rankLost += $shown }
      @{ pos = $(switch ($pos) { 'C' { 0 } 'IC' { 0.5 } default { [int]$pos } }); f = $(if ($f) { $f } else { @{ name = $shown } }) }
    })
  }
  [void]$snaps.Add(@{ day = $p.Value.day; meta = [bool]$p.Value.meta; lists = $lists })
}
$rankedDay = (ConvertTo-Day $ranked).ToString('yyyy-MM-dd')
if ($snaps[$snaps.Count - 1].day -ne $rankedDay) {
  $lists = @{}; foreach ($r in $rankings) { $lists[$r.div] = @($r.rows | ForEach-Object { @{ pos = $(switch ($_.pos) { 'C' { 0 } 'IC' { 0.5 } default { [int]$_ } }); f = $_.f } }) }
  [void]$snaps.Add(@{ day = $rankedDay; meta = $true; lists = $lists })
}
foreach ($s in $snaps) { foreach ($d in $s.lists.Keys) { $i = [Array]::IndexOf($divAll, $d); foreach ($x in $s.lists[$d]) { if ($x.f.slug) { if (-not $x.f.ranks) { $x.f.ranks = New-Object Collections.ArrayList }; [void]$x.f.ranks.Add(@($s.day, $i, $x.pos)) } } } }

# ---- Checks. A failed check stops the build and leaves the published site as it was.
$fail = @(); if (@($skipped | Where-Object { $_ -notmatch 'Road to UFC' }).Count) { $fail += "bouts without an event: $($skipped | Select-Object -Unique)" }
function Confirm-That($ok, $what) { if (-not $ok) { $script:fail += $what } }
$now = [datetime]::UtcNow.Date
Confirm-That (@($fighters.Values | Where-Object { $_.active }).Count -gt 450) 'fewer than 450 fighters on the roster'
Confirm-That ($completed.Count -gt 780) 'fewer than 780 completed events'
Confirm-That ($upcoming.Count -ge 1) 'no upcoming events'
Confirm-That (($now - $completed[0].date).TotalDays -lt 45) 'no completed event in the last 45 days'
foreach ($r in $rankings) {
  Confirm-That (@($r.rows | Where-Object { $_.pos -match '^\d' }).Count -ge 10) "$($r.div): fewer than 10 ranked contenders"
  Confirm-That (@($r.rows | Where-Object { $_.pos -eq 'C' }).Count -le 1) "$($r.div): more than one champion"
  Confirm-That (@($r.rows | Where-Object { -not $_.f.bouts.Count }).Count -le 1) "$($r.div): ranked fighters without bouts"
}
foreach ($r in $reigns) { Confirm-That (@($r.items | Where-Object { $_.f }).Count -ge 2) "$($r.div): championship history is empty" }
# Known final careers, to catch a parsing mistake
$k = $fighters['khabib-nurmagomedov']; Confirm-That ($k.ufcRecord -eq '13-0' -and $k.ufc.sub -eq 5) 'Khabib Nurmagomedov should be 13-0 with 5 submissions'
$k = $fighters['georges-st-pierre']; Confirm-That ($k.ufcRecord -eq '20-2') 'Georges St-Pierre should be 20-2'
Confirm-That ([Math]::Abs($fighters['khabib-nurmagomedov'].stats.td15 - 5.32) -lt 0.1) 'Khabib Nurmagomedov should average 5.32 takedowns per 15 minutes'
Confirm-That (@($unmatched | Where-Object { $_ -match 'ranked' }).Count -eq 0) "ranked fighters missing from the roster: $($unmatched -match 'ranked' -join ', ')"
Confirm-That ($snaps.Count -ge 100) 'fewer than 100 months of ranking history'
Confirm-That ($rankLost.Count -lt 0.03 * $rankRows) "ranking history: $($rankLost.Count) of $rankRows names not found, such as $(($rankLost | Group-Object | Sort-Object Count -Descending | Select-Object -First 8 | ForEach-Object { $_.Name }) -join ', ')"
$k = @(@($snaps | Where-Object { $_.day -like '2018-05*' })[-1].lists.Middleweight | Where-Object { $_.pos -eq 0 })[0]; Confirm-That ($k.f.slug -eq 'robert-whittaker') 'Robert Whittaker should be middleweight champion in the May 2018 rankings'
if ($fail) { throw "Data checks failed:`n- $($fail -join "`n- ")" }
