# Writes the whole site to _site/ from cache/. Run fetch.ps1 first. Keep this file ASCII: Windows PowerShell 5.1 misreads anything else.
. "$PSScriptRoot/data.ps1"; . "$PSScriptRoot/figure.ps1"
$site = 'https://annish322.github.io/eight-sides/'
$watch = ''   # your Paramount+ referral link; while empty, no referral text appears
$out = "$PSScriptRoot/_site"; $utf8 = New-Object Text.UTF8Encoding $false
if (Test-Path $out) { Remove-Item $out -Recurse -Force }
foreach ($d in 'fighters', 'events', 'data', 'figures') { New-Item -ItemType Directory -Force "$out/$d" | Out-Null }
$bios = Read-Json '../bios'; $how = @{}; $urls = New-Object Collections.ArrayList
foreach ($p in $bios.PSObject.Properties) { $f = Get-Fighter $p.Value.name; if ($f) { $f.how = $p.Value.how; $f.id = $p.Name } }

# ---- Helpers
function Format-Html($s) { [Net.WebUtility]::HtmlEncode([string]$s) }; Set-Alias H Format-Html -Force -Option AllScope   # H is Get-History otherwise
function Join-Json($items) { '[' + ($items -join ',') + ']' }
function ConvertTo-Text($s) { '"' + ([string]$s).Replace('\', '\\').Replace('"', '\"') + '"' }   # ConvertTo-Json is too slow for 17,000 fights
function Format-Day($d) { $d.ToString('MMM d, yyyy', $inv) }
function Format-Clock($s) { '{0}:{1:00}' -f [Math]::Floor($s / 60), [int]($s % 60) }
function Format-Num($v, $digits = 1) { ([double]$v).ToString("0.$('0' * $digits)", $inv) }
function Get-Link($f, $up) { if ($f.slug) { "<a href='${up}fighters/$($f.slug).html'>$(H $f.name)</a>" } else { H $f.name } }
function Get-Record($f) { if ($f.record) { $f.record } elseif ($f.ufc.all) { "$($f.ufcRecord) in the UFC" } else { 'Record not available' } }
function Get-Tag($f) { if ($f.champ) { "<span class='tag champ'>Champion</span>" } elseif ($f.interim) { "<span class='tag champ'>Interim champion</span>" } elseif ($f.rank) { "<span class='tag'>No. $($f.rank)$(if ($f.rankDiv -ne $f.div) { " at $(H $f.rankDiv.ToLower())" })</span>" } }
# Who the drawing is for: listed measurements, then the usual ones for the weight class. Nothing is drawn when even the class is unknown.
$classLb = 115, 125, 135, 145, 155, 170, 185, 205, 265; $usual = @{}; $drawn = @{}
function Get-ClassLb($lb) { $classLb | Sort-Object { [Math]::Abs($_ - $lb) } | Select-Object -First 1 }
function Get-Inches($s) { if ($s -match "^(\d+)' ?(\d+)") { [int]$Matches[1] * 12 + [int]$Matches[2] } }
function Test-Woman($f) { [bool]("$($f.div) $($f.class)" -match "Women" -or @($f.bouts | Where-Object { $_ -and $_.bout.class -match "Women" }).Count) }
foreach ($e in $upcoming) { foreach ($b in $e.bouts) { foreach ($f in $b.a, $b.b) { if ($f -and -not $f.div) { $f.class = $b.class } } } }
$tall = @{}; foreach ($f in $fighters.Values) { $h = Get-Inches $f.height; if ($h -and $f.weight) { $k = "$(Test-Woman $f)$(Get-ClassLb $f.weight)"; if (-not $tall[$k]) { $tall[$k] = @() }; $tall[$k] += $h } }
foreach ($k in $tall.Keys) { $usual[$k] = @($tall[$k] | Sort-Object)[[int][Math]::Floor($tall[$k].Count / 2)] }
function Get-Drawing($f) {   # file name of the drawing, or nothing
  if ($null -ne $f.fig) { return $f.fig }; $f.fig = ''
  $lb = if ($f.weight) { $f.weight } else { $lbs["$($f.div)$(if (-not $f.div) { $f.class })" -replace "^Women's "] }; if (-not $lb) { return '' }
  $woman = Test-Woman $f; $h = Get-Inches $f.height; $miss = @(); if (-not $h) { $h = $usual["$woman$(Get-ClassLb $lb)"]; $miss += 'height' }; if (-not $h) { return '' }
  $reach = [double][regex]::Match([string]$f.reach, '^[\d.]+').Value; if (-not $reach) { $reach = [Math]::Round($h * 1.02); $miss += 'reach' } else { $reach = [Math]::Round($reach) }
  if (-not $f.weight) { $miss += 'weight' }; $s = switch ($f.stance) { 'Orthodox' { 'o' } 'Southpaw' { 's' } default { 'n' } }; 
  $f.fig = "$(if ($woman) { 'w' } else { 'm' })-$h-$reach-$lb-$s.svg"; $f.figMiss = $miss
  if (-not $drawn[$f.fig]) { $drawn[$f.fig] = 1; [IO.File]::WriteAllText("$out/figures/$($f.fig)", (New-Outline $woman $h $reach $lb $s), $utf8) }
  $f.fig
}
function Get-Photo($f, $px = 330, [switch]$Eager) {
  if ($f.thumb) {
    $src = if ($px -eq 960 -and $f.width -le 960) { $f.thumb } else { $f.thumb -replace '/500px-', "/${px}px-" }
    return "<img class='ph' src='$(H $src)' alt='$(H $f.name)'$(if (-not $Eager) { ' loading="lazy"' }) decoding='async'>"
  }
  if (Get-Drawing $f) { return "<img class='ph fig' src='@fig/$($f.fig)' alt='$(H $f.name), outline drawing'$(if (-not $Eager) { ' loading="lazy"' }) decoding='async'>" }   # Write-Page fills in the path
  $w = @($f.name -split '[\s-]+' | Where-Object { $_ }); $i = $w[0][0]; if ($w.Count -gt 1) { $i = "$i$($w[-1][0])" }
  "<span class='ph mono' role='img' aria-label='$(H $f.name), no free photo available'>$(H $i)</span>"
}
$watchNote = if ($watch) { "<p>In the US, watch on <a href='$(H $watch)' rel='sponsored'>Paramount+</a> (paid link: we earn a commission if you subscribe).</p>" }
$stamp = [datetime]::Parse($meta.fetched, $inv, 'AdjustToUniversal'); $today = Format-Day $stamp
$last = $completed[0]; $through = "$(H $last.name), $(Format-Day $last.date)"
$menu = @(
  @('Home', 'index.html'),
  @('Fighters', 'fighters.html', @(@('Fighter directory', 'fighters.html'), @('Popular fighters', 'popular.html'), @('Past fighters', 'past-fighters.html'))),
  @('Rankings', 'rankings.html', @(@('Men&#8217;s divisions', 'rankings.html#men'), @('Women&#8217;s divisions', 'rankings.html#women'), @('Champions', 'rankings.html#champions'))),
  @('Events', 'events.html', @(@('Upcoming events', 'events.html#upcoming'), @('Previous events', 'events.html#previous'), @('Every event since 1993', 'archive.html'))),
  @('Compare', 'compare.html'),
  @('The Lab', 'lab.html'),
  @('History', 'history.html', @(@('Previous champions', 'history.html'), @('Title fights', 'title-fights.html'), @('Historical records', 'records.html'))),
  @('About', 'about.html'),
  @('Search', 'search.html'))
$navs = @{}
function Get-Nav($up, $cur) {
  $k = "$up|$cur"; if ($navs[$k]) { return $navs[$k] }
  $h = foreach ($m in $menu) {
    $c = if ($m[0] -eq $cur) { ' class="on"' }
    "<li$c><a href='$up$($m[1])'>$($m[0])</a>" + $(if ($m[2]) { '<ul>' + (-join ($m[2] | ForEach-Object { "<li><a href='$up$($_[1])'>$($_[0])</a></li>" })) + '</ul>' }) + '</li>'
  }
  $navs[$k] = -join $h; $navs[$k]
}
function Write-Page($path, $title, $desc, $cur, $body, $class) {
  $up = if ($path -match '/') { '../' } else { '' }; $url = $site + ($path -replace '^index\.html$'); [void]$urls.Add($url)
  $t = H $title; $d = H $desc; $body = $body.Replace('@fig/', "${up}figures/")
  [IO.File]::WriteAllText("$out/$path", @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>$t</title>
<meta name="description" content="$d">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="theme-color" content="#111318">
<link rel="canonical" href="$url">
<meta property="og:title" content="$t"><meta property="og:description" content="$d"><meta property="og:url" content="$url"><meta property="og:type" content="website">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Inter:wght@400..800&amp;display=swap">
<link rel="stylesheet" href="${up}site.css">
<script src="${up}app.js" defer></script>
</head>
<body class="$class">
<a class="skip" href="#main">Skip to content</a>
<header class="top"><div class="in"><a class="logo" href="${up}index.html">Eight Sides</a>
<button type="button" id="burger" aria-expanded="false" aria-controls="nav">Menu</button>
<nav id="nav" aria-label="Main"><ul>$(Get-Nav $up $cur)</ul></nav></div></header>
<main id="main">
$body
</main>
<footer><div class="in"><div><a class="logo" href="${up}index.html">Eight Sides</a><p>An independent fan site. Not affiliated with or endorsed by the UFC or any fighter.</p></div>
<div><p>Updated <time id="stamp" datetime="$($stamp.ToString('yyyy-MM-ddTHH:mm:ssZ', $inv))">$today</time>. Fight statistics run through $through. Rankings released $ranked.</p><p>Fight data: UFC Stats, through the scrape_ufc_stats dataset. Rankings, schedule and records: Wikipedia, CC BY-SA 4.0.</p><p id="stale" hidden>This page has not refreshed for several days. Check UFC.com before relying on dates or rankings.</p></div>
<ul><li><a href="${up}lab.html">The Lab</a></li><li><a href="${up}about.html">Sources and limits</a></li><li><a href="${up}credits.html">Photo credits</a></li><li><a href="${up}rules.html">Rules and terms</a></li><li><a href="${up}companies.html">Data for companies</a></li></ul></div></footer>
</body>
</html>
"@, $utf8)
}
function Get-Head($title, $text) { "<div class='in head'><h1>$title</h1><p>$text</p></div>" }

# Two fighters' figures side by side. The better one is bold; $low marks measures where less is better.
function Get-Versus($label, $x, $y, $digits, $unit, [switch]$Low) {
  $side = { param($v, $o) if ($null -eq $v) { '<b class="dim">n/a</b>' } else { $lead = $null -ne $o -and [Math]::Round($v, $digits) -ne [Math]::Round($o, $digits) -and (($v -gt $o) -ne [bool]$Low); "<b$(if ($lead) { ' class="lead"' })>$(([double]$v).ToString("F$digits", $inv))$unit</b>" } }
  $top = if ($unit) { 100 } else { [Math]::Max(0.01, [Math]::Max([double]$x, [double]$y)) }
  "<div class='vs'>$(& $side $x $y)<span>$label</span>$(& $side $y $x)<div class='l'><i class='c1' style='width:$(Format-Num (100 * [double]$x / $top))%'></i></div><div class='r'><i class='c2' style='width:$(Format-Num (100 * [double]$y / $top))%'></i></div></div>"
}
# A poster made from the main event's licensed portraits. Official posters are not free to use.
function Get-EventCard($e, $up) {
  $b = $e.bouts | Select-Object -First 1; $where = (@($e.venue, $e.place) | Where-Object { $_ } | ForEach-Object { H $_ }) -join ', '
  $next = @($e.bouts | Select-Object -Skip 1 -First 3 | ForEach-Object { "<li>$(Get-Link $_.a $up) <span class='dim'>$(if ($_.ra -eq 'W') { 'beat' } else { 'vs.' })</span> $(Get-Link $_.b $up)</li>" })
  "<article class='event'><a class='poster$(if (-not $b) { ' bare' })' href='${up}events/$($e.slug).html' tabindex='-1' aria-hidden='true'>$(if ($b) { "$(Get-Photo $b.a 330)$(Get-Photo $b.b 330)" })<time datetime='$($e.date.ToString('yyyy-MM-dd'))'><b>$($e.date.Day)</b>$($e.date.ToString('MMM yyyy', $inv))</time></a><div><h3><a href='${up}events/$($e.slug).html'>$(H $e.name)</a></h3><p class='dim'>$(if ($where) { $where } else { 'Venue not confirmed' })</p>$(if ($b) { "<p>$(Get-Link $b.a $up) <span class='dim'>$(if ($b.ra -eq 'W') { 'beat' } else { 'vs.' })</span> $(Get-Link $b.b $up)$(if ($b.title) { ' <span class="tag">Title fight</span>' })</p>" })$(if ($next) { "<ul>$(-join $next)</ul>" })<p class='dim'>$(if ($e.bouts.Count) { "$($e.bouts.Count) fights $(if ($e.done) { 'on the card' } else { 'announced' })" } else { 'Card not announced' })</p></div></article>"
}

# One bout as a face-off. $big shows large portraits.
function Get-Matchup($b, $up, [switch]$Big) {
  $label = "$(H $b.class)$(if ($b.title) { if ($b.interim) { ', interim title' } else { ', title fight' } })"
  $side = foreach ($p in @($b.a, $b.ra), @($b.b, $b.rb)) {
    $f = $p[0]; $r = switch ($p[1]) { 'W' { '<span class="res w">Won</span>' } 'L' { '<span class="res">Lost</span>' } 'D' { '<span class="res">Draw</span>' } 'NC' { '<span class="res">No contest</span>' } }
    "<div class='side$(if ($p[1] -eq 'W') { ' won' })'>$(Get-Photo $f $(if ($Big) { 500 } else { 330 }))<div><b>$(Get-Link $f $up)</b>$(Get-Tag $f)<span class='dim'>$(if ($f.slug) { H (Get-Record $f) } else { 'No UFC bouts yet' })</span>$r</div></div>"
  }
  $mid = if ($b.method) { "<b>$(H $b.method)</b><span>Round $(H $b.round), $(H $b.time)</span>" } else { "<b class='versus'>vs.</b>$(if ($b.a.slug -and $b.b.slug) { "<a href='${up}compare.html?a=$($b.a.slug)&amp;b=$($b.b.slug)'>Compare</a>" })" }
  $st = if ($b.sa -and $b.sb) { "<dl class='pair'><div><dd>$($b.sa.sl)</dd><dt>Significant strikes</dt><dd>$($b.sb.sl)</dd></div><div><dd>$($b.sa.tl)</dd><dt>Takedowns</dt><dd>$($b.sb.tl)</dd></div><div><dd>$($b.sa.kd)</dd><dt>Knockdowns</dt><dd>$($b.sb.kd)</dd></div><div><dd>$(Format-Clock $b.sa.ctrl)</dd><dt>Control time</dt><dd>$(Format-Clock $b.sb.ctrl)</dd></div></dl>" }
  elseif ($b.method) { '<p class="dim none">Statistics not available for this fight.</p>' }
  "<li class='bout$(if ($Big) { ' big' })'><p class='cls'>$label</p>$($side[0])<div class='mid'>$mid</div>$($side[1])$st</li>"
}

# ---- Fighter pages
function Get-Meter($key, $label, $v, $med, $note) {   # fighter.js rewrites the figures when the years change
  "<div class='meter' data-m='$key'><span>$label</span><b>$(if ($null -eq $v) { 'n/a' } else { "$(Format-Num $v 0)%" })</b><div class='trk'><i style='width:$(Format-Num $v)%'></i><u style='left:$(Format-Num $med)%'></u></div><small>$(if ($null -eq $v) { 'No attempts recorded' } else { $note })</small></div>"
}
function Get-Figure($key, $label, $v, $digits, $unit) { "<div><dt>$label</dt><dd data-k='$key' data-d='$digits' data-u='$unit'>$(if ($null -eq $v) { 'n/a' } else { "$(([double]$v).ToString("N$digits", $inv))$unit" })</dd></div>" }
$word = @{ W = 'Win'; L = 'Loss'; D = 'Draw'; NC = 'No contest' }
function Get-Place($p) { if ($p -eq 0) { 'Champion' } elseif ($p -eq 0.5) { 'Interim champion' } else { "No. $p" } }
$med = @{}; foreach ($k in 'slpm', 'sapm', 'acc', 'def', 'td15', 'tddef') { $med[$k] = [Math]::Round($avg[$k], 2) }
foreach ($f in $fighters.Values) {
  $w = $f.ufc; $s = $f.stats; $n = H $f.name; $first = if ($w.all) { $f.bouts[$w.all - 1].bout.event }
  $divs = @($f.bouts | ForEach-Object { $_.bout.class } | Where-Object { $_ -notmatch 'Catch|Open|Tournament|BMF|Superfight|^$' } | Group-Object | Sort-Object Count -Descending | ForEach-Object { $_.Name })
  if (-not $f.div) { $f.div = if ($divs) { $divs[0].Substring(0, 1) + $divs[0].Substring(1).ToLower() } }
  $age = if ($f.born) { $a = $stamp.Year - $f.born.Year; if ($f.born.AddYears($a) -gt $stamp) { $a-- }; $a }
  $facts = @(@('UFC record', $(if ($w.all) { $f.ufcRecord })), @('Division', $f.div), @('Nationality', $f.from), @('Born', $(if ($f.born) { "$(Format-Day $f.born)$(if ($f.active) { " (age $age)" })" })), @('Height', $f.height), @('Reach', $f.reach), @('Stance', $f.stance), @('First UFC fight', $(if ($first) { Format-Day $first.date })))
  $over = @()
  if ($w.all) {
    $over += "$n $(if ($f.active) { 'has fought' } else { 'fought' }) $($w.all) $(if ($w.all -eq 1) { 'time' } else { 'times' }) in the UFC$(if ($divs.Count -gt 1) { ", across $($divs.Count) divisions" }), starting at $(H $first.name) in $($first.date.ToString('MMMM yyyy', $inv))."
    if ($w.W) { $over += "Of $($w.W) UFC $(if ($w.W -eq 1) { 'win' } else { 'wins' }), $($w.ko) came by knockout, $($w.sub) by submission and $($w.dec) by decision." }
    $run = 0; foreach ($x in $f.bouts) { if ($x.res -eq 'W') { $run++ } else { break } }; if ($run -ge 3) { $over += "$(if ($f.active) { 'The current winning run stands at' } else { 'The UFC career ended on a winning run of' }) $run fights." }
    $x = $f.bouts[0]; $over += "Most recent result: a $($word[$x.res].ToLower()) $(if ($x.res -eq 'W') { 'over' } else { 'against' }) $(Get-Link $x.opp '../') at <a href='../events/$($x.bout.event.slug).html'>$(H $x.bout.event.name)</a>."
  } else { $over += "$n is on the UFC roster, but our bout data has no UFC fights under this name yet." }

  # Career timeline: debut, first ranking, titles, latest fight
  $line = @(); if ($first) { $x = $f.bouts[$w.all - 1]; $line += @{ d = $first.date; t = 'UFC debut'; s = "$($word[$x.res]) $(if ($x.res -eq 'W') { 'over' } else { 'against' }) $(Get-Link $x.opp '../')" } }
  if ($f.ranks) {
    $x = $f.ranks[0]; $rk = (Get-Place $x[2]).ToLower() -replace '^no', 'No'
    if ($x[0] -ne $snaps[0].day) { $line += @{ d = [datetime]$x[0]; t = 'First seen in the rankings'; s = "$rk at $(H $divAll[$x[1]].ToLower())" } }
    $x = @($f.ranks | Sort-Object { $_[2] }, { $_[0] })[0]; if ($x[2] -ge 1 -and $f.ranks.Count -gt 1) { $line += @{ d = [datetime]$x[0]; t = 'Highest ranking'; s = "No. $($x[2]) at $(H $divAll[$x[1]].ToLower())" } }
  }
  foreach ($x in $f.titles) { $d = ConvertTo-Day $x.date; if ($d) { $line += @{ d = $d; t = "Won the $(if ($x.interim) { 'interim ' })$(H $x.div.ToLower()) title"; s = "$(H $x.event)$(if ($x.defs) { ", then $($x.defs.Count) $(if ($x.defs.Count -eq 1) { 'defense' } else { 'defenses' })" })" } } }
  if ($w.all -gt 1) { $x = $f.bouts[0]; $line += @{ d = $x.bout.event.date; t = 'Latest fight'; s = "$($word[$x.res]) $(if ($x.res -eq 'W') { 'over' } else { 'against' }) $(Get-Link $x.opp '../')" } }
  $timeline = if ($line) { "<ol class='timeline'>$(-join ($line | Sort-Object { $_.d } | ForEach-Object { "<li><time datetime='$($_.d.ToString('yyyy-MM-dd'))'>$($_.d.ToString('MMM yyyy', $inv))</time><b>$($_.t)</b><span>$($_.s)</span></li>" }))</ol>" }

  $statsPart = if ($s) {
    "<p id='span'>From $($s.n) UFC $(if ($s.n -eq 1) { 'fight' } else { 'fights' }) with recorded statistics$(if ($s.n -lt 3) { ', too few to draw conclusions' }).</p><div class='cards2'>
<section class='box'><h3>Striking</h3><dl class='nums'>$(Get-Figure 'slpm' 'Significant strikes landed per minute' $s.slpm 2)$(Get-Figure 'sapm' 'Absorbed per minute' $s.sapm 2)$(Get-Figure 'kd' 'Knockdowns scored' $s.kd 0)</dl>
$(Get-Meter 'acc' 'Striking accuracy' $s.acc $avg.acc "$($s.sl.ToString('N0', $inv)) landed of $($s.sa.ToString('N0', $inv)) thrown")
$(Get-Meter 'def' 'Strikes avoided' $s.def $avg.def "$(($s.osa - $s.osl).ToString('N0', $inv)) avoided of $($s.osa.ToString('N0', $inv)) faced")
<h4>Where strikes landed</h4><div id='targets'><p>Head $($s.head), body $($s.body), legs $($s.leg).</p></div></section>
<section class='box'><h3>Grappling</h3><dl class='nums'>$(Get-Figure 'td15' 'Takedowns per 15 minutes' $s.td15 2)$(Get-Figure 'sub15' 'Submission attempts per 15 minutes' $s.sub15 2)$(Get-Figure 'ctrlpct' 'Share of fight time in control' $s.ctrlpct 0 '%')</dl>
$(Get-Meter 'tdacc' 'Takedown accuracy' $s.tdacc $avg.tdacc "$($s.tl) landed of $($s.ta) attempted")
$(Get-Meter 'tddef' 'Takedowns defended' $s.tddef $avg.tddef "$($s.ota - $s.otl) stopped of $($s.ota) faced")
<p class='dim'>The white line on each bar marks the median for current UFC fighters.</p></section></div>"
  } else { "<p id='span'></p><p>No fight statistics are available for this fighter yet.</p>" }
  $charts = if ($w.all) { "<div id='charts' hidden><div class='seg' role='group' aria-label='Scale for strikes and takedowns'><button type='button' data-unit='min' aria-pressed='true'>By fight time</button><button type='button' data-unit='all' aria-pressed='false'>Totals</button></div><div class='cards2'>
<section class='box'><h3>Striking output</h3><p class='dim'>Significant strikes in each fight, <span id='stunit'>per minute</span></p><div class='legend'><span><i class='c1'></i>Landed</span><span><i class='c2'></i>Absorbed</span></div><div class='plot' id='c-strikes'></div></section>
<section class='box'><h3>Takedowns</h3><p class='dim'>In each fight, <span id='tdunit'>per 15 minutes</span></p><div class='legend'><span><i class='c1'></i>Landed</span><span><i class='c2'></i>Conceded</span></div><div class='plot' id='c-td'></div></section>
<section class='box'><h3>Performance trend</h3><label class='inline'>Measure<select id='trend'></select></label><p class='dim' id='trendnote'></p><div class='plot' id='c-trend'></div></section>
<section class='box'><h3>Career progression</h3><p class='dim'>UFC wins minus losses, fight by fight</p><div class='plot' id='c-career'></div></section>
<section class='box'><h3>Fight activity</h3><p class='dim'>UFC fights each year</p><div class='legend'><span><i class='c1'></i>Wins</span><span><i class='c4'></i>Everything else</span></div><div class='plot' id='c-active'></div></section>
<section class='box'><h3>How fights ended</h3><h4>Wins</h4><div id='methods'></div><h4>Losses</h4><div id='losses'></div></section></div></div>" }
  $rankPart = if ($f.ranks) {
    $step = @(); $was = @{}; foreach ($x in $f.ranks) { if ($was[$x[1]] -ne $x[2]) { $step += , $x }; $was[$x[1]] = $x[2] }; [array]::Reverse($step)
    "<div class='in sec' id='ranking'><h2>Ranking history</h2><section class='box'><p class='dim'>One reading a month since September 2017, from Wikipedia&#8217;s record of the official rankings. C is champion. Gaps mean unranked or no reading. In June 2026 a computer model replaced the media panel, so positions before and after are not measured the same way.</p><div class='plot' id='rankchart'></div><details><summary>Show every change as a table</summary><table><thead><tr><th>Reading</th><th>Division</th><th>Position</th></tr></thead><tbody>$(-join ($step | ForEach-Object { "<tr><td>$(Format-Day ([datetime]$_[0]))</td><td>$(H $divAll[$_[1]])</td><td>$(Get-Place $_[2])</td></tr>" }))</tbody></table></details></section></div>" }
  $ach = if ($f.titles) { "<div class='in sec' id='titles'><h2>Championships</h2><ul class='belts'>" + (-join ($f.titles | ForEach-Object { "<li class='box'><b>$(if ($_.interim) { 'Interim ' })$(H $_.div) champion</b><span>Won $(H $_.date) at $(H $_.event)</span><span class='dim'>$(if ($_.days) { H $_.days } elseif ($_.interim) { 'Interim title' } else { 'Length not listed' })$(if ($_.defs) { ", $($_.defs.Count) $(if ($_.defs.Count -eq 1) { 'title defense' } else { 'title defenses' })" })</span></li>" })) + '</ul></div>' }
  $rows = -join ($f.bouts | ForEach-Object { $b = $_.bout; "<tr data-y='$($b.event.date.Year)'><td><span class='r $($_.res)'>$($word[$_.res])</span></td><td>$(Get-Link $_.opp '../')$(if ($b.title) { ' <span class="tag">Title</span>' })</td><td>$(H $b.method)</td><td>$(H $b.round), $(H $b.time)</td><td>$(if ($_.me -and $_.him) { "$($_.me.sl)&#8211;$($_.him.sl)" } else { '<span class="dim">n/a</span>' })</td><td>$(if ($_.me -and $_.him) { "$($_.me.tl)&#8211;$($_.him.tl)" } else { '<span class="dim">n/a</span>' })</td><td><a href='../events/$($b.event.slug).html'>$(H $b.event.name)</a></td><td>$(Format-Day $b.event.date)</td></tr>" })
  $fights = if ($rows) { "<div class='in sec' id='fights'><h2>UFC fights</h2><div class='form' aria-label='Last five results, newest first'>$(-join ($f.bouts | Select-Object -First 5 | ForEach-Object { "<span class='r $($_.res)'>$($word[$_.res])</span>" }))<span class='dim'>Last five, newest first</span></div><div class='wide box' tabindex='0' role='region' aria-label='UFC fights'><table><thead><tr><th>Result</th><th>Opponent</th><th>Method</th><th>Round, time</th><th>Sig. strikes</th><th>Takedowns</th><th>Event</th><th>Date</th></tr></thead><tbody>$rows</tbody></table></div><p class='dim'>UFC fights only. Strikes and takedowns show $n first, then the opponent.</p></div>" }
  $tagText = [string]((Get-Tag $f) -replace '<[^>]+>')
  $json = ConvertTo-Json -Compress -Depth 6 @{ name = $f.name; slug = $f.slug; record = $(if ($f.record) { $f.record } else { $null }); ufc = $f.ufcRecord; thumb = $(if ($f.thumb) { $f.thumb } elseif (Get-Drawing $f) { "figures/$($f.fig)" } else { $null }); div = $f.div; tag = $tagText; from = $f.from; h = $f.height; reach = $f.reach; stance = $f.stance; born = $(if ($f.born) { $f.born.ToString('yyyy-MM-dd') } else { $null }); med = $med; divs = $divAll
    titles = @($f.titles | ForEach-Object { "$(if ($_.interim) { "Interim $($_.div.ToLower())" } else { $_.div })" }); defs = [int]($f.titles | ForEach-Object { $_.defs.Count } | Measure-Object -Sum).Sum }
  $list = foreach ($x in $f.bouts) { $b = $x.bout; $pairs = if ($x.me -and $x.him) { foreach ($q in $x.me, $x.him) { "[$($q.kd),$($q.sl),$($q.sa),$($q.tl),$($q.ta),$($q.sub),$($q.ctrl),$($q.head),$($q.body),$($q.leg)]" } } else { 'null', 'null' }; "[`"$($word[$x.res])`",$(ConvertTo-Text $x.opp.name),$(ConvertTo-Text $x.opp.slug),$(ConvertTo-Text $b.method),$(ConvertTo-Text $b.event.name),`"$($b.event.slug)`",`"$($b.event.date.ToString('yyyy-MM-dd'))`",$(ConvertTo-Text $b.class),$([int][bool]$b.title),$([int]$b.secs),`"$($b.round), $($b.time)`",$($pairs -join ',')]" }
  $json = $json.Substring(0, $json.Length - 1) + ',"ranks":' + (Join-Json @(foreach ($x in $f.ranks) { "[`"$($x[0])`",$($x[1]),$($x[2])]" })) + ',"fights":' + (Join-Json $list) + '}'
  $c = $f.credit; $credit = if ($f.thumb -and $c) { "<p class='photo dim'>Photo: $(H (Get-Plain $c.by)), $(if ($c.licurl -match '^https?://') { "<a href='$(H $c.licurl)'>$(H $c.lic)</a>" } else { H $c.lic }), via <a href='$(H $c.page)'>Wikimedia Commons</a>.</p>" } elseif (Get-Drawing $f) { "<p class='photo dim'>No freely licensed photo is available. This outline $(if ($f.figMiss.Count -eq 3) { "shows a typical build for the weight class, because no measurements are listed" } else { "is drawn from listed measurements" }). It isn&#8217;t a likeness.$(if ($f.figMiss.Count -in 1, 2) { " Not listed, so typical for the weight class: $($f.figMiss -join ' and ')." })</p>" } elseif (-not $f.thumb) { '<p class="photo dim">No freely licensed photo is available.</p>' }
  $next = if ($f.next) { "<p class='next'><b>Next fight</b> $(Get-Link $f.next.opp '../') at <a href='../events/$($f.next.event.slug).html'>$(H $f.next.event.name)</a>, $(Format-Day $f.next.event.date)</p>" }
  $f.desc = "$($f.name)$(if ($f.nick) { " ($($f.nick))" }): $(if ($f.record) { "$($f.record), " })$(if ($f.div) { "UFC $($f.div.ToLower())" } else { 'UFC fighter' }). UFC record $($f.ufcRecord), striking and grappling statistics, titles and every UFC fight."
  $jump = -join (@(@('overview', 'Overview'), @('statistics', 'Statistics'), $(if ($f.ranks) { , @('ranking', 'Ranking history') }), $(if ($f.titles) { , @('titles', 'Championships') }), $(if ($rows) { , @('fights', 'Fights') })) | Where-Object { $_ } | ForEach-Object { "<a href='#$($_[0])'>$($_[1])</a>" })
  Write-Page "fighters/$($f.slug).html" "$($f.name)$(if ($f.shared) { " ($(if ($f.div) { $f.div.ToLower() }))" }): record, stats and UFC fights | Eight Sides" $f.desc 'Fighters' @"
<div class="prof" id="profile"><div class="in"><div class="pic">$(Get-Photo $f 960 -Eager)</div><div class="who">$(Get-Tag $f)<h1>$n</h1>$(if ($f.nick) { "<p class='nick'>&#8220;$(H $f.nick)&#8221;</p>" })
<p class="record">$(if ($f.record) { "<b>$(H $f.record)</b> <span class='dim'>professional record</span>" } else { "<b>$($f.ufcRecord)</b> <span class='dim'>UFC record. Full career record not available.</span>" })</p>
<dl class="facts">$(-join ($facts | ForEach-Object { "<div><dt>$($_[0])</dt><dd>$(if ($_[1]) { H $_[1] } else { '<span class="dim">Not available</span>' })</dd></div>" }))</dl>$next<p><a class="btn" href="../compare.html?a=$($f.slug)">Compare with another fighter</a></p>$credit</div></div></div>
<nav class="jump" aria-label="On this page"><div class="in">$jump</div></nav>
<div class="in sec over" id="overview"><h2>Career overview</h2><div><p>$($over -join ' ')</p>$(if ($f.how) { "<h3>How they reached the UFC</h3><p>$(H $f.how)</p>" })$(if ($f.shared) { '<p class="dim">Two UFC fighters share this name. Fights were separated by weight class.</p>' })$timeline</div></div>
<div class="in sec" id="statistics"><h2>Statistics</h2><div class="tools years" id="years" hidden><label>From<select id="from"></select></label><label>To<select id="to"></select></label><button type="button" class="btn line" id="reset" hidden>Whole career</button></div>
$statsPart
$charts</div>
$rankPart
$ach
$fights
<script type="application/json" id="data">$($json.Replace('<', '\u003c'))</script>
<script src="../stats.js" defer></script><script src="../fighter.js" defer></script>
"@
}

# ---- Event pages
foreach ($e in @($completed) + @($upcoming)) {
  $n = H $e.name; $main = $e.bouts | Select-Object -First 1; $where = (@($e.venue, $e.place) | Where-Object { $_ } | ForEach-Object { H $_ }) -join ', '
  $list = if ($e.bouts.Count) { $i = 0; '<ol class="card">' + (-join ($e.bouts | ForEach-Object { Get-Matchup $_ '../' -Big:($i++ -eq 0) })) + '</ol>' } else { '<p>No fights have been announced for this event.</p>' }
  $ends = @($e.bouts | Where-Object { $_.ra -eq 'W' }); $tally = if ($e.done -and $ends) { "<dl class='tally'><div><dd>$($e.bouts.Count)</dd><dt>Fights</dt></div><div><dd>$(@($ends | Where-Object { $_.method -match 'KO' }).Count)</dd><dt>Knockouts</dt></div><div><dd>$(@($ends | Where-Object { $_.method -match 'ubmission' }).Count)</dd><dt>Submissions</dt></div><div><dd>$(@($ends | Where-Object { $_.method -match 'decision' }).Count)</dd><dt>Decisions</dt></div>$(if ($e.crowd -match '\d') { "<div><dd>$($e.crowd)</dd><dt>Attendance</dt></div>" })</dl>" }
  $extra = if (-not $e.done) { 'Fights can still change. Confirm on <a href="https://www.ufc.com/events">UFC.com</a> before you make plans.' }
  Write-Page "events/$($e.slug).html" "$($e.name): $(if ($e.done) { 'results and fight statistics' } else { 'fight card, date and venue' }) | Eight Sides" "$($e.name), $(Format-Day $e.date)$(if ($e.place) { ", $($e.place.TrimEnd('.'))" }). $(if ($main) { "$($main.a.name) vs. $($main.b.name) heads a card of $($e.bouts.Count) fights." })" 'Events' @"
<div class="in head"><p class="when">$(Format-Day $e.date)$(if (-not $e.done) { ' <span class="tag">Upcoming</span>' })</p><h1>$n</h1><p>$(if ($where) { $where.TrimEnd('.') } else { 'Venue not confirmed' }). $extra</p>$(if (-not $e.done) { $watchNote })$tally</div>
<div class="in sec"><h2>$(if ($e.done) { 'Results' } else { 'Fight card' })</h2>$list</div>
"@
}

# ---- Lists used on several pages
$active = @($fighters.Values | Where-Object { $_.active }); $popular = @($active | Where-Object { $_.views } | Sort-Object { $_.views } -Descending | Select-Object -First 24)
function Get-EventRow($e) { "<li><time datetime='$($e.date.ToString('yyyy-MM-dd'))'><b>$($e.date.ToString('MMM d', $inv))</b> $($e.date.Year)</time><div><h3><a href='events/$($e.slug).html'>$(H $e.name)</a></h3><span class='dim'>$((@($e.venue, $e.place) | Where-Object { $_ } | ForEach-Object { H $_ }) -join ', ')</span></div><span class='dim'>$(if ($e.bouts.Count) { "$($e.bouts.Count) fights" } else { 'Card not announced' })</span></li>" }
function Get-Leaders($title, $unit, $list, $value, $digits = 0) {   # top ten as labelled bars
  $top = [double](& $value $list[0])
  "<div class='box lead'><h3>$title</h3><p class='dim'>$unit</p><ol>" + (-join ($list | ForEach-Object { $v = & $value $_; "<li><span>$(Get-Link $_ '')</span><b>$(if ($digits) { Format-Num $v $digits } else { ([int]$v).ToString('N0', $inv) })</b><i style='width:$(Format-Num (100 * $v / $top))%'></i></li>" })) + '</ol></div>'
}
function Get-Top($from, $value, $count = 10) { @($from | Sort-Object { [double](& $value $_) } -Descending | Select-Object -First $count) }

function Get-Move($m) { if ($m -eq 'new') { '<span class="mv up">New entry</span>' } elseif ($m -gt 0) { "<span class='mv up'>Up $m</span>" } elseif ($m -lt 0) { "<span class='mv down'>Down $(-$m)</span>" } else { '<span class="mv dim">No change</span>' } }
$meas = @($pool | Where-Object { $_.stats.n -ge 5 })

# ---- Directory
$divNames = @($rankings.div); $order = @{}; for ($i = 0; $i -lt $divNames.Count; $i++) { $order[$divNames[$i]] = $i }
$cards = foreach ($f in ($active | Sort-Object { Get-Slug $_.last }, { $_.slug })) {
  $rk = if ($f.champ -or $f.interim) { 0 } elseif ($f.rank) { $f.rank } else { 99 }; $days = if ($f.ufc.all) { $f.bouts[0].bout.event.date.ToString('yyyyMMdd') } else { 0 }
  "<li data-q='$($f.slug -replace '-', ' ') $(H (Get-Slug $f.nick) ) $(H ([string]$f.from).ToLower())' data-d='$($order[$f.div])' data-l='$((Get-Slug $f.last)[0])' data-r='$rk' data-w='$([int]([regex]::Match([string]$f.record, '^\d+').Value))' data-t='$days' data-n='$(if ($f.ufc.all) { $f.bouts[$f.ufc.all - 1].bout.event.date.ToString('yyyyMMdd') } else { 0 })'>$(Get-Photo $f)<div><b>$(Get-Link $f '')</b>$(Get-Tag $f)<span>$(H $f.div)</span><span class='dim'>$(if ($f.from) { H $f.from } else { 'Nationality not available' })</span><span class='rec'>$(H (Get-Record $f))</span></div></li>"
}
Write-Page 'fighters.html' 'UFC fighter directory: every current fighter | Eight Sides' "All $($active.Count) fighters on the UFC roster. Search by name, nickname or country, filter by division and sort by ranking, wins or most recent fight." 'Fighters' @"
$(Get-Head 'Fighter directory' "All $($active.Count) fighters on the current roster. Looking for someone who has left? Try <a href='past-fighters.html'>past fighters</a>.")
<div class="in sec"><form class="tools" id="tools" role="search"><label>Search by name, nickname or country<input id="q" type="search" autocomplete="off"></label><label>Division<select id="d"><option value="">All divisions</option>$(-join ($divNames | ForEach-Object { "<option value='$($order[$_])'>$(H $_)</option>" }))</select></label><label>Sort by<select id="s"><option value="l">Last name</option><option value="r">Ranking</option><option value="w">Most wins</option><option value="t">Most recent fight</option><option value="n">Newest to the UFC</option></select></label></form>
<div class="az" id="az" role="group" aria-label="Last name starts with">$(-join ('abcdefghijklmnopqrstuvwxyz'.ToCharArray() | ForEach-Object { "<button type='button' data-l='$_' aria-pressed='false'>$("$_".ToUpper())</button>" }))</div>
<p id="n" aria-live="polite">$($active.Count) fighters</p><ul class="dir" id="dir">$(-join $cards)</ul></div>
"@
$gone = @($fighters.Values | Where-Object { -not $_.active -and $_.ufc.all } | Sort-Object { $_.slug })
Write-Page 'past-fighters.html' 'Past UFC fighters: every former fighter since 1993 | Eight Sides' "Records and fight histories for $($gone.Count) former UFC fighters." 'Fighters' @"
$(Get-Head 'Past fighters' "The $($gone.Count) fighters who have competed in the UFC and are no longer on the roster, with their UFC records.")
<div class="in sec"><form class="tools" id="tools" role="search"><label>Search by name<input id="q" type="search" autocomplete="off"></label></form><p id="n" aria-live="polite">$($gone.Count) fighters</p>
<ul class="names" id="dir">$(-join ($gone | ForEach-Object { "<li data-q='$($_.slug -replace '-', ' ')'>$(Get-Link $_ '')<span class='dim'>$($_.ufcRecord)$(if ($_.titles) { ', former champion' })</span></li>" }))</ul></div>
"@
Write-Page 'popular.html' 'Popular UFC fighters this month | Eight Sides' 'The UFC fighters people looked up most in the past 30 days, measured by Wikipedia readership.' 'Fighters' @"
$(Get-Head 'Popular fighters' 'Current fighters ranked by how many times their Wikipedia page was read in the past 30 days. A spike often follows a big win, a loss or news outside the cage.')
<div class="in sec"><ol class="pop">$(-join ($popular | ForEach-Object { "<li>$(Get-Photo $_)<div><b>$(Get-Link $_ '')</b>$(Get-Tag $_)<span>$(H $_.div)</span><span class='dim'>$($_.views.ToString('N0', $inv)) page views</span></div></li>" }))</ol></div>
"@

# ---- Rankings
$chips = { param($first) "<nav class='chips' aria-label='Divisions'>$first$(-join ($divNames | ForEach-Object { "<a href='#$(Get-Slug $_)'>$(H $_)</a>" }))</nav>" }
$blocks = foreach ($r in $rankings) {
  $c = $r.rows | Where-Object { $_.pos -match 'C' }; $sex = if ($r.div -match '^Women') { 'women' } else { 'men' }
  $top = if ($c) { -join ($c | ForEach-Object { $q = $_; $t = @($q.f.titles | Where-Object { $_.div -eq $q.div })[-1]; "<div class='holder'>$(Get-Photo $q.f 500)<div><span class='tag champ'>$(if ($q.pos -eq 'IC') { 'Interim champion' } else { 'Champion' })</span><h3>$(Get-Link $q.f '')</h3><span>$(H $q.record)</span><span class='dim'>$(if ($t) { "Champion since $(H $t.date)$(if ($t.defs.Count) { ", $($t.defs.Count) $(if ($t.defs.Count -eq 1) { 'defense' } else { 'defenses' })" })" })</span></div></div>" }) } else { '<div class="holder"><div><span class="tag">Vacant</span><p>This title has no champion.</p></div></div>' }
  "<section class='rank' id='$(Get-Slug $r.div)' data-g='$sex'><h2>$(H $r.div)</h2><div class='split2'>$top<ol class='conts'>$(-join ($r.rows | Where-Object { $_.pos -match '^\d' } | ForEach-Object { "<li><b class='no'>$($_.pos)</b>$(Get-Photo $_.f)<div><b>$(Get-Link $_.f '')</b><span class='dim'>$(H $_.record)$(if ($_.f.champ) { ", $(H $_.f.champ.ToLower()) champion" })</span></div><div class='chg'>$(Get-Move $_.move)$(if ($_.move -is [int] -and $_.move) { "<small>was No. $([int]$_.pos + $_.move)</small>" })<a href='fighters/$($_.f.slug).html#ranking' aria-label='Ranking history for $(H $_.f.name)'>History</a></div></li>" }))</ol></div></section>"
}
$whenOpts = -join (@(for ($i = $snaps.Count - 2; $i -ge 0; $i--) { "<option value='$i'>$(Format-Day ([datetime]$snaps[$i].day))</option>" }))
Write-Page 'rankings.html' 'UFC rankings by division: champions, contenders and history | Eight Sides' "Current UFC champions and the top 15 contenders in all 11 divisions, released $ranked, with monthly rankings back to 2017." 'Rankings' @"
$(Get-Head 'Rankings' "Champions and top contenders in every division, with monthly rankings back to September 2017.")
<div class="in sec"><div class="tools"><label>Rankings as of<select id="when"><option value="">$ranked, the latest release</option>$whenOpts</select></label></div>
$(& $chips '<a href="#all">All</a><a href="#men">Men</a><a href="#women">Women</a><a href="#champions">Champions only</a>')
<p id="today">Released <b>$ranked</b> by the UFC, read from Wikipedia on $today. These are the Meta UFC Rankings, the computer model that began replacing the media panel in June 2026.</p>
<div id="filter">$(-join $blocks)</div><div id="past" hidden></div></div>
"@

# ---- Events
$prev = @($completed | Select-Object -First 12)
Write-Page 'events.html' 'UFC events: upcoming cards and recent results | Eight Sides' "Dates, venues and fight cards for $($upcoming.Count) upcoming UFC events, plus recent results." 'Events' @"
$(Get-Head 'Events' 'Dates are local to the venue. Cards change often, so confirm on <a href="https://www.ufc.com/events">UFC.com</a> before you make plans.')
<div class="in sec" id="upcoming"><h2>Upcoming events</h2><div class="events">$(-join ($upcoming | ForEach-Object { Get-EventCard $_ '' }))</div></div>
<div class="in sec" id="previous"><h2>Latest results</h2><div class="events">$(-join ($prev | ForEach-Object { Get-EventCard $_ '' }))</div><p class="mt"><a class="btn line" href="archive.html">Every event since 1993</a></p></div>
"@
$years = $completed | Group-Object { $_.date.Year } | Sort-Object { [int]$_.Name } -Descending
Write-Page 'archive.html' 'Every UFC event since 1993, with results | Eight Sides' "Results and fight statistics for all $($completed.Count) completed UFC events, back to UFC 1 in November 1993." 'Events' @"
$(Get-Head 'Every event since 1993' "$($completed.Count) completed events, back to UFC 1 in Denver.")
<div class="in sec"><form class="tools" id="tools" role="search"><label>Search by event, fighter in the title, city or year<input id="q" type="search" autocomplete="off"></label></form><nav class="chips yearnav" aria-label="Years">$(-join ($years | ForEach-Object { "<a href='#y$($_.Name)'>$($_.Name)</a>" }))</nav><p id="n" aria-live="polite">$($completed.Count) events</p>
<div id="dir">$(-join ($years | ForEach-Object { "<section class='yr' id='y$($_.Name)'><h2>$($_.Name) <span class='dim'>$($_.Count) events</span></h2><ul class='names ev'>$(-join ($_.Group | ForEach-Object { "<li data-q='$((Get-Slug "$($_.name) $($_.place) $($_.date.Year)") -replace '-', ' ')'><a href='events/$($_.slug).html'>$(H $_.name)</a><span class='dim'>$($_.date.ToString('MMM d', $inv))$(if ($_.place) { ", $(H $_.place)" })</span></li>" }))</ul></section>" }))</div></div>
"@

# ---- History
$lines = foreach ($r in $reigns) {
  $li = -join ($r.items | ForEach-Object {
      if ($_.note) { "<li class='gap'>$(H $_.note)</li>" }
      else { "<li><b class='no'>$(if ($_.interim) { 'Interim' } else { H $_.n })</b>$(Get-Photo $_.f)<div><h3>$(Get-Link $_.f '')</h3><span>$(H $_.date), $(H $_.event)$(if ($_.how) { ", $(H ($_.how -creplace '^def\. ', 'beat '))" })</span><span class='dim'>$(if ($_.days) { H $_.days } elseif ($_.interim) { 'Interim title' } else { 'Length not listed' })</span>$(if ($_.defs) { "<details><summary>$($_.defs.Count) $(if ($_.defs.Count -eq 1) { 'defense' } else { 'defenses' })</summary><ol>$(-join ($_.defs | ForEach-Object { "<li>$(H ($_ -replace '^def\.', 'Beat' -replace '^drew', 'Drew'))</li>" }))</ol></details>" })</div></li>" }
    })
  "<section class='line' id='$(Get-Slug $r.div)'><h2>$(H $r.div)</h2><ol class='reigns'>$li</ol></section>"
}
$stones = [IO.File]::ReadAllText("$PSScriptRoot/pages/milestones.html")
Write-Page 'history.html' 'UFC championship history: every champion by division | Eight Sides' 'Every UFC champion in every division: when they won the belt, how long they held it and who they defended it against.' 'History' @"
$(Get-Head 'Previous champions' 'Every title reign in every division, including interim champions, with the defenses in each. See also <a href="title-fights.html">all title fights</a> and <a href="records.html">historical records</a>.')
<div class="in sec">$(& $chips '')<div id="filter" data-first="heavyweight">$(-join $lines)</div></div>
<div class="black"><div class="in sec"><h2>Key moments</h2>$stones</div></div>
"@
$tf = foreach ($e in $completed) { foreach ($b in $e.bouts) { if ($b.title) { $b } } }
$groups = @($tf | Group-Object { $_.class -replace 'Superfight.*', 'Superfight' })
$tfBlocks = foreach ($d in $divNames + "Women's featherweight" + 'Superfight') {
  $g = $groups | Where-Object { $_.Name -eq $d }; if (-not $g) { continue }
  "<section class='line' id='$(Get-Slug $d)'><h2>$(H $d)</h2><p class='dim'>$($g.Count) title fights</p><div class='wide' tabindex='0' role='region' aria-label='$(H $d) title fights'><table><thead><tr><th>Date</th><th>Winner</th><th>Opponent</th><th>Method</th><th>Round, time</th><th>Event</th></tr></thead><tbody>$(-join ($g.Group | ForEach-Object { "<tr><td>$(Format-Day $_.event.date)</td><td><b>$(Get-Link $_.a '')</b>$(if ($_.ra -ne 'W') { " <span class='tag'>$($word[$_.ra])</span>" })</td><td>$(Get-Link $_.b '')</td><td>$(H $_.method)$(if ($_.interim) { ' <span class="tag">Interim</span>' })</td><td>$(H $_.round), $(H $_.time)</td><td><a href='events/$($_.event.slug).html'>$(H $_.event.name)</a></td></tr>" }))</tbody></table></div></section>"
}
Write-Page 'title-fights.html' 'Every UFC title fight by division | Eight Sides' "All $(@($tf).Count) UFC championship fights with winners, methods and events, by division." 'History' @"
$(Get-Head 'Title fights' "All $(@($tf).Count) undisputed and interim title fights in the bout data, newest first. Ultimate Fighter finals and early one-night tournaments are not included.")
<div class="in sec">$(& $chips '')<div id="filter" data-first="heavyweight">$(-join $tfBlocks)</div></div>
"@
# ---- Records
$all = @($fighters.Values | Where-Object { $_.ufc.all })
foreach ($f in $all) { $run = 0; $best = 0; $tw = 0; foreach ($x in $f.bouts) { if ($x.res -eq 'W') { $run++; if ($run -gt $best) { $best = $run }; if ($x.bout.title) { $tw++ } } else { $run = 0 } }; $f.streak = $best; $f.titleWins = $tw }
$quick = @($completed | ForEach-Object { $_.bouts } | Where-Object { $_.ra -eq 'W' -and $_.method -match 'KO|ubmission' -and $_.secs } | Sort-Object { $_.secs }, { $_.event.date } | Select-Object -First 10)
$crowds = @($completed | Where-Object { $_.crowd -match '\d' } | Sort-Object { [int]($_.crowd -replace ',') } -Descending | Select-Object -First 10)
$boards = @(@('Most wins', 'UFC wins', { param($x) $x.ufc.W }), @('Most fights', 'UFC fights', { param($x) $x.ufc.all }), @('Most title fight wins', 'Undisputed and interim titles', { param($x) $x.titleWins }), @('Longest winning streaks', 'Consecutive UFC wins', { param($x) $x.streak }), @('Most finishes', 'Knockouts and submissions', { param($x) $x.ufc.ko + $x.ufc.sub }), @('Most knockouts', 'Wins by KO or TKO', { param($x) $x.ufc.ko }), @('Most submissions', 'Wins by submission', { param($x) $x.ufc.sub }), @('Most knockdowns', 'Knockdowns scored', { param($x) $x.stats.kd }), @('Most significant strikes', 'Strikes landed', { param($x) $x.stats.sl }), @('Most takedowns', 'Takedowns landed', { param($x) $x.stats.tl }))
Write-Page 'records.html' 'UFC all-time records: wins, finishes, knockouts and more | Eight Sides' 'All-time UFC leaders in wins, title fights, finishes, knockouts, submissions, strikes and takedowns, plus the fastest finishes and biggest crowds.' 'History' @"
$(Get-Head 'Historical records' "All-time leaders, counted from every UFC fight in our data through $through. Totals can differ slightly from the UFC&#8217;s own when a result was later overturned.")
<div class="in sec"><div class="leads">$(-join ($boards | ForEach-Object { Get-Leaders $_[0] $_[1] (Get-Top $all $_[2]) $_[2] }))</div></div>
<div class="black"><div class="in sec two"><div><h2>Fastest finishes</h2><ul class="lines">$(-join ($quick | ForEach-Object { "<li><span><b>$(Get-Link $_.a '')</b> beat $(Get-Link $_.b '')<br><a class='dim' href='events/$($_.event.slug).html'>$(H $_.event.name)</a></span><b>$($_.secs) seconds</b></li>" }))</ul></div>
<div><h2>Biggest crowds</h2><ul class="lines">$(-join ($crowds | ForEach-Object { "<li><span><a href='events/$($_.slug).html'>$(H $_.name)</a><br><span class='dim'>$(H $_.venue), $($_.date.Year)</span></span><b>$($_.crowd)</b></li>" }))</ul></div></div></div>
"@

# ---- Compare, and the pages written by hand in pages/
$pairUp = @($upcoming | ForEach-Object { $_.bouts } | Where-Object { $_.a.stats.n -ge 3 -and $_.b.stats.n -ge 3 })[0]
$allBouts = @($completed | ForEach-Object { $_.bouts }); $bare = @($allBouts | Where-Object { -not ($_.sa -and $_.sb) }).Count
function Get-Part($n) { [IO.File]::ReadAllText("$PSScriptRoot/pages/$n.html").Replace('{today}', $today).Replace('{ranked}', $ranked).Replace('{through}', $through).Replace('{a}', $pairUp.a.slug).Replace('{b}', $pairUp.b.slug).Replace('{skipped}', $skipped.Count).Replace('{unmeasured}', $bare).Replace('{bouts}', $allBouts.Count.ToString('N0', $inv)).Replace('{photos}', @($active | Where-Object { $_.thumb }).Count).Replace('{active}', $active.Count) }
Write-Page 'compare.html' 'Compare UFC fighters: stats side by side | Eight Sides' 'Pick any two UFC fighters and compare records, striking, takedowns, submissions, titles and shared opponents.' 'Compare' (Get-Part 'compare')
Write-Page 'about.html' 'About Eight Sides: sources, updates and limits' 'Where the data on Eight Sides comes from, how often it updates, and what it cannot tell you.' 'About' (Get-Part 'about')
Write-Page 'rules.html' 'UFC rules, scoring and terms explained | Eight Sides' 'How UFC fights are won, how judges score a round, what is illegal, and what the commentators mean. Includes a scorecard to try.' 'About' (Get-Part 'rules')
Write-Page 'companies.html' 'UFC fighter data for sponsors and broadcasters | Eight Sides' 'Exposure, availability, fight style and reliability reports on UFC fighters, for sponsors, agencies and broadcasters.' 'About' (Get-Part 'companies')
$credits = $fighters.Values | Where-Object { $_.thumb -and $_.credit } | Sort-Object { $_.slug } | ForEach-Object { "<li><b>$(Get-Link $_ '')</b> <span class='dim'>$(H (Get-Plain $_.credit.by)), <a href='$(H $_.credit.page)'>$(H $_.credit.lic)</a></span></li>" }
Write-Page 'credits.html' 'Photo credits | Eight Sides' 'Photographers and licences for every photo on Eight Sides.' 'About' "$(Get-Head 'Photo credits' 'Every photo is in the public domain or under a Creative Commons licence, and loads from Wikimedia Commons. Some are shown cropped or in black and white.')<div class='in sec'><p>Front page: Department of the Interior, public domain. An O&#8217;Malley kick against Zahabi at UFC Freedom 250.</p><ul class='names'>$(-join $credits)</ul></div>"

# ---- Home. Written after the records because it shows some of them.
$e = $upcoming[0]; $b = $e.bouts | Select-Object -First 1; $holders = @($rankings | ForEach-Object { $_.rows | Where-Object { $_.pos -eq 'C' } })
$moves = @($rankings | ForEach-Object { $_.rows } | Where-Object { $_.move -is [int] -and $_.move -ne 0 -or $_.move -eq 'new' } | Sort-Object { if ($_.move -eq 'new') { 99 } else { [Math]::Abs($_.move) } } -Descending | Select-Object -First 12)
$feature = if ($b) {
  $x = $b.a; $y = $b.b
  $corner = { param($f, $c) "<div class='corner $c'>$(Get-Photo $f 960 -Eager)<div>$(Get-Tag $f)<h3>$(Get-Link $f '')</h3><p>$(H (Get-Record $f))</p></div></div>" }
  $size = { param($f) (@($f.height, $(if ($f.reach) { "$($f.reach) reach" })) | Where-Object { $_ } | ForEach-Object { H $_ }) -join ', ' }
  "<div class='feature'>$(& $corner $x 'a')<div class='tale'><p class='cls'>$(H $b.class)$(if ($b.title) { ', title fight' })</p><p class='sizes'><span>$(& $size $x)</span><span>$(& $size $y)</span></p>
$(Get-Versus 'Strikes landed per minute' $x.stats.slpm $y.stats.slpm 2)$(Get-Versus 'Strikes absorbed per minute' $x.stats.sapm $y.stats.sapm 2 -Low)$(Get-Versus 'Striking accuracy' $x.stats.acc $y.stats.acc 0 '%')$(Get-Versus 'Takedowns per 15 minutes' $x.stats.td15 $y.stats.td15 2)$(Get-Versus 'Takedowns defended' $x.stats.tddef $y.stats.tddef 0 '%')
<p class='acts'>$(if ($x.slug -and $y.slug) { "<a class='btn' href='compare.html?a=$($x.slug)&amp;b=$($y.slug)'>Full comparison</a>" })<a class='btn line' href='events/$($e.slug).html'>Fight card</a></p>$watchNote</div>$(& $corner $y 'b')</div>"
} else { '<p>No fights have been announced for the next event.</p>' }
$trend = @($active | Where-Object { $_.trend -and $_.week -ge 2000 -and $_.trend -ge 1.2 } | Sort-Object { $_.trend } -Descending | Select-Object -First 4)
$face = { param($f, $big, $small) "<li class='face'>$(Get-Photo $f 500)<div><b>$(Get-Link $f '')</b><span>$big</span><span class='dim'>$small</span></div></li>" }
$record = { param($title, $f, $value, $note) "<li class='box mark'>$(Get-Photo $f)<div><span class='dim'>$title</span><strong>$value</strong><b>$(Get-Link $f '')</b><span class='dim'>$note</span></div></li>" }
$best = { param($n) $z = $boards | Where-Object { $_[0] -eq $n }; $f = @(Get-Top $all $z[2] 1)[0]; & $record $z[0] $f ([int](& $z[2] $f)).ToString('N0', $inv) $z[1] }
$hero = [IO.File]::ReadAllText("$PSScriptRoot/pages/hero.html").Trim()
Write-Page 'index.html' 'Eight Sides: UFC fighters, rankings, events and statistics' 'Look up any UFC fighter, see current rankings and upcoming cards, and compare two fighters on real fight statistics. Updated daily.' 'Home' @"
<section class="hero">$hero
<div class="in"><h1>Every UFC fight since 1993, in numbers</h1><p class="lede">Records, rankings and fight statistics for $($fighters.Count.ToString('N0', $inv)) fighters across $($completed.Count) events. Rebuilt every day.</p>
<form class="find" action="search.html" role="search"><label for="hq">Find a fighter or event</label><div><span class="combo"><input id="hq" name="q" type="search" data-find required></span><button class="btn">Search</button></div></form>
<ul class="go"><li><a href="compare.html">Compare two fighters</a></li><li><a href="rankings.html">Rankings</a></li><li><a href="events.html">Events</a></li><li><a href="lab.html">The Lab</a></li><li><a href="fighters.html">All fighters</a></li></ul></div></section>
<section class="in sec" id="next"><div class="top2"><h2><a href="events/$($e.slug).html">$(H $e.name)</a></h2><p class="dim">$(Format-Day $e.date), $((@($e.venue, $e.place) | Where-Object { $_ } | ForEach-Object { H $_ }) -join ', ')</p></div>$feature</section>
<section class="in sec"><div class="top2"><h2>Upcoming events</h2><a href="events.html">All events</a></div><div class="events">$(-join ($upcoming | Select-Object -Skip 1 -First 3 | ForEach-Object { Get-EventCard $_ '' }))</div></section>
<section class="in sec"><div class="top2"><h2>Current champions</h2><a href="rankings.html">Full rankings</a></div><ul class="faces champs">$(-join ($holders | ForEach-Object { & $face $_.f (H $_.div) (H $_.record) }))</ul></section>
<section class="in sec"><div class="top2"><h2>Popular fighters</h2><a href="popular.html">More popular fighters</a></div>$(if ($trend) { "<h3>Trending this week</h3><p class='dim'>Biggest jump in Wikipedia readers over the past 7 days, against the weeks before.</p><ul class='faces'>$(-join ($trend | ForEach-Object { & $face $_ "Up $(([Math]::Round(100 * ($_.trend - 1))).ToString('N0', $inv))%" "$($_.week.ToString('N0', $inv)) readers this week" }))</ul>" })
<h3>Most read this month</h3><p class="dim">Wikipedia page views over the past 30 days.</p><ol class="faces">$(-join ($popular | Select-Object -First 8 | ForEach-Object { & $face $_ (H $_.div) "$($_.views.ToString('N0', $inv)) page views" }))</ol></section>
<section class="in sec"><div class="top2"><h2>Latest results</h2><a href="events/$($last.slug).html">$(H $last.name), $(Format-Day $last.date)</a></div><ol class="results">$(-join ($last.bouts | Select-Object -First 6 | ForEach-Object { "<li class='box'><p class='dim'>$(H $_.class)$(if ($_.title) { ', title fight' })</p><div class='duo'><div>$(Get-Photo $_.a)<b>$(Get-Link $_.a '')</b><span class='$(if ($_.ra -eq 'W') { 'res w' } else { 'res' })'>$(if ($_.ra -eq 'W') { 'Won' } else { $word[$_.ra] })</span></div><div>$(Get-Photo $_.b)<b>$(Get-Link $_.b '')</b><span class='res'>$(if ($_.rb -eq 'L') { 'Lost' } else { $word[$_.rb] })</span></div></div><p><b>$(H $_.method)</b>, round $(H $_.round), $(H $_.time)</p>$(if ($_.sa -and $_.sb) { "<p class='dim'>Significant strikes $($_.sa.sl)&#8211;$($_.sb.sl), takedowns $($_.sa.tl)&#8211;$($_.sb.tl)</p>" })</li>" }))</ol></section>
<section class="in sec"><div class="top2"><h2>Ranking changes</h2><a href="rankings.html">Released $ranked</a></div>$(if ($moves) { "<ul class='moves'>" + (-join ($moves | ForEach-Object { "<li class='box'>$(Get-Photo $_.f)<div><b>$(Get-Link $_.f '')</b><span class='dim'>$(H $_.div)</span>$(Get-Move $_.move)</div><span class='fromto'>$(if ($_.move -is [int]) { "<small>$([int]$_.pos + $_.move)</small>" })<strong>$($_.pos)</strong></span></li>" })) + '</ul>' } else { '<p>No fighter changed position in the latest release.</p>' })</section>
<section class="in sec"><div class="top2"><h2>Statistical leaders</h2><a href="lab.html">Build your own leaderboard</a></div><p class="dim">Current fighters with at least five measured UFC fights.</p><div class="labs">
$(Get-Leaders 'Busiest strikers' 'Significant strikes landed per minute' (Get-Top $meas { param($x) $x.stats.slpm } 5) { param($x) $x.stats.slpm } 2)
$(Get-Leaders 'Most takedowns' 'Takedowns landed per 15 minutes' (Get-Top $meas { param($x) $x.stats.td15 } 5) { param($x) $x.stats.td15 } 2)
$(Get-Leaders 'Knockdown power' 'Knockdowns per 15 minutes' (Get-Top $meas { param($x) $x.stats.kd15 } 5) { param($x) $x.stats.kd15 } 2)
$(Get-Leaders 'Submission threats' 'Submission attempts per 15 minutes' (Get-Top $meas { param($x) $x.stats.sub15 } 5) { param($x) $x.stats.sub15 } 2)</div></section>
<section class="in sec"><div class="top2"><h2>All-time records</h2><a href="records.html">Every record</a></div><ul class="marks">$(& $best 'Most wins')$(& $best 'Most title fight wins')$(& $best 'Longest winning streaks')$(& $best 'Most knockouts')$(& $best 'Most submissions')$(& $record 'Fastest finish' $quick[0].a "$($quick[0].secs) seconds" "Beat $(Get-Link $quick[0].b '') at <a href='events/$($quick[0].event.slug).html'>$(H $quick[0].event.name)</a>")</ul></section>
"@ 'home'

# ---- Search and The Lab
Write-Page 'search.html' 'Search fighters and events | Eight Sides' 'Search every UFC fighter and event since 1993.' 'Search' (Get-Part 'search')
Write-Page 'lab.html' 'The Lab: UFC leaderboards you can filter and build | Eight Sides' 'Rank UFC fighters by striking, grappling, finishing, activity and longevity. Filter by division, roster, years and recent form, or build your own leaderboard.' 'The Lab' (Get-Part 'lab')

# ---- Data files, static files, sitemap
$sortedAll = @($fighters.Values | Sort-Object { $_.slug })
[IO.File]::WriteAllText("$out/data/fighters.json", (Join-Json ($sortedAll | ForEach-Object { Join-Json @((ConvertTo-Text $_.slug), (ConvertTo-Text $(if ($_.shared) { "$($_.name) ($($_.slug -replace '.*-') lb)" } else { $_.name })), (ConvertTo-Text $_.div), (ConvertTo-Text (Get-Record $_)), (ConvertTo-Text ((Get-Tag $_) -replace '<[^>]+>')), [int]($_.views + $_.ufc.all)) })), $utf8)
[IO.File]::WriteAllText("$out/data/events.json", (Join-Json (@($upcoming | Sort-Object { $_.date } -Descending) + $completed | ForEach-Object { Join-Json @((ConvertTo-Text $_.slug), (ConvertTo-Text $_.name), (ConvertTo-Text "$(Format-Day $_.date)$(if ($_.place) { ", $($_.place)" })")) })), $utf8)
[IO.File]::WriteAllText("$out/data/pool.json", ('{' + (($axes | ForEach-Object { "`"$_`":$(Join-Json ($sorted[$_] | ForEach-Object { [Math]::Round($_, 4).ToString($inv) }))" }) -join ',') + '}'), $utf8)
# Every completed bout, oldest first, for The Lab
$labAt = @{}; $labF = New-Object Collections.ArrayList; $labE = New-Object Collections.ArrayList; $labB = New-Object Collections.ArrayList; $labC = @($divAll | ForEach-Object { $_ }) + 'Catchweight', 'Openweight and tournament'
$labClass = @{}; for ($i = 0; $i -lt $divAll.Count; $i++) { $labClass[$divAll[$i]] = $i }; $labClass['Catchweight'] = $divAll.Count
foreach ($f in $all) { $labAt[$f.slug] = $labF.Add((Join-Json @((ConvertTo-Text $f.slug), (ConvertTo-Text $f.name), [int][bool]$f.active))) }
for ($i = $completed.Count - 1; $i -ge 0; $i--) {
  $e = $completed[$i]; $at = $labE.Add((Join-Json @((ConvertTo-Text $e.slug), (ConvertTo-Text $e.name), (ConvertTo-Text $e.date.ToString('yyyy-MM-dd')))))
  foreach ($b in $e.bouts) {
    if (-not $b.a.slug -or -not $b.b.slug -or -not $b.secs) { continue }
    $cls = if ($labClass.ContainsKey($b.class)) { $labClass[$b.class] } elseif ($b.class -match 'BMF') { $labClass[$b.a.div] } else { $divAll.Count + 1 }; if ($null -eq $cls) { $cls = $divAll.Count + 1 }
    $how = switch -regex ($b.method) { 'KO' { 0; break } 'ubmission' { 1; break } 'decision' { 2; break } default { 3 } }; $both = $b.sa -and $b.sb
    [void]$labB.Add("[$at,$cls,$($labAt[$b.a.slug]),$($labAt[$b.b.slug]),$(switch ($b.ra) { 'W' { 0 } 'D' { 1 } default { 2 } }),$how,$([int][bool]$b.title),$($b.secs),$(if ($both) { "$(@(foreach ($q in $b.sa, $b.sb) { "[$($q.kd),$($q.sl),$($q.sa),$($q.tl),$($q.ta),$($q.sub),$($q.ctrl),$($q.head),$($q.body),$($q.leg)]" }) -join ',')" } else { '0,0' })]")
  }
}
[IO.File]::WriteAllText("$out/data/lab.json", "{`"c`":$(Join-Json ($labC | ForEach-Object { ConvertTo-Text $_ })),`"f`":$(Join-Json $labF),`"e`":$(Join-Json $labE),`"b`":$(Join-Json $labB)}", $utf8)
$hisAt = @{}; $hisN = New-Object Collections.ArrayList
$his = foreach ($s in $snaps) {
  $lists = foreach ($d in $divAll) { if (-not $s.lists[$d]) { '0'; continue }; Join-Json ($s.lists[$d] | ForEach-Object { $k = if ($_.f.slug) { $_.f.slug } else { "?$($_.f.name)" }; if (-not $hisAt.ContainsKey($k)) { $hisAt[$k] = $hisN.Add("[$(if ($_.f.slug) { ConvertTo-Text $_.f.slug } else { 'null' }),$(ConvertTo-Text $_.f.name)]") }; "$(([double]$_.pos).ToString($inv)),$($hisAt[$k])" }) }
  "[`"$($s.day)`",$([int]$s.meta),$(Join-Json $lists)]"
}
[IO.File]::WriteAllText("$out/data/rank-history.json", "{`"divs`":$(Join-Json ($divAll | ForEach-Object { ConvertTo-Text $_ })),`"names`":$(Join-Json $hisN),`"snaps`":$(Join-Json $his)}", $utf8)
$co = foreach ($p in $bios.PSObject.Properties) { $f = Get-Fighter $p.Value.name; if ($f) { @{ id = $p.Name; slug = $f.slug; name = $f.name; div = $f.div; next = $(if ($f.next) { @($f.next.opp.name, $f.next.event.name, $f.next.event.date.ToString('yyyy-MM-dd')) } else { $null }) } } }
[IO.File]::WriteAllText("$out/company-fighters.js", "const FIGHTERS=$(ConvertTo-Json @($co) -Compress -Depth 4),DIVISIONS=$(ConvertTo-Json $divNames -Compress);", $utf8)
foreach ($n in 'site.css', 'app.js', 'stats.js', 'fighter.js', 'compare.js', 'lab.js', 'companies.js', 'company-data.js', 'config.js') { Copy-Item "$PSScriptRoot/$n" $out }
[IO.File]::WriteAllText("$out/sitemap.xml", "<?xml version='1.0' encoding='UTF-8'?><urlset xmlns='http://www.sitemaps.org/schemas/sitemap/0.9'>$(-join ($urls | ForEach-Object { "<url><loc>$_</loc></url>" }))</urlset>", $utf8)

# ---- Every internal link must lead to a page that exists
$pagesMade = New-Object Collections.Generic.HashSet[string]; foreach ($u in $urls) { [void]$pagesMade.Add($u.Substring($site.Length)) }; [void]$pagesMade.Add('index.html')
$broken = New-Object Collections.Generic.HashSet[string]
foreach ($x in [IO.Directory]::GetFiles($out, '*.html', 'AllDirectories')) {
  $sub = (Split-Path $x -Parent) -ne (Resolve-Path $out).Path
  foreach ($m in [regex]::Matches([IO.File]::ReadAllText($x), 'href=["''](?<u>(?:\.\./)?[\w/-]+\.html)')) { $h = $m.Groups['u'].Value; $h = if ($h.StartsWith('../')) { $h.Substring(3) } elseif ($sub) { "?$h" } else { $h }; if (-not $pagesMade.Contains($h)) { [void]$broken.Add("$h in $(Split-Path $x -Leaf)") } }
}
if ($broken.Count) { throw "Broken links ($($broken.Count)): $(@($broken)[0..5] -join '; ')" }
"Built $($urls.Count) pages: $($fighters.Count) fighters, $($completed.Count + $upcoming.Count) events. No broken links."
