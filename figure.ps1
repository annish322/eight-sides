# Draws a plain fighter outline for people without a freely licensed photo. Loaded by build.ps1.
# Everything comes from listed measurements: height sets the scale (about 10 units to an inch on every drawing), weight the build,
# reach the arms and stance the lead hand. There is no face, hair or skin tone because no source tells us those.
function Get-Limb($x1, $y1, $r1, $x2, $y2, $r2) {   # the outline around two circles
  $d = [Math]::Sqrt(($x2 - $x1) * ($x2 - $x1) + ($y2 - $y1) * ($y2 - $y1)); $a = [Math]::Atan2($y2 - $y1, $x2 - $x1); $b = [Math]::Acos([Math]::Max(-1, [Math]::Min(1, ($r1 - $r2) / $d)))
  $p = foreach ($q in @($x1, $y1, $r1, ($a + $b)), @($x2, $y2, $r2, ($a + $b)), @($x2, $y2, $r2, ($a - $b)), @($x1, $y1, $r1, ($a - $b))) { Join-Point ($q[0] + $q[2] * [Math]::Cos($q[3])) ($q[1] + $q[2] * [Math]::Sin($q[3])) }
  $r1 = [Math]::Round($r1, 1).ToString($inv); $r2 = [Math]::Round($r2, 1).ToString($inv)
  "M$($p[0])L$($p[1])A$r2 $r2 0 0 0 $($p[2])L$($p[3])A$r1 $r1 0 1 0 $($p[0])z"
}
function Join-Point($x, $y) { "$([Math]::Round($x, 1).ToString($inv)) $([Math]::Round($y, 1).ToString($inv))" }
# Side is -1 for the viewer's left, 1 for the right
function Get-Arm($side, $lead, $g, $long, $woman) {
  $t = $g * $(if ($woman) { 0.84 } else { 1 }); $sx = 200 + $side * $(if ($woman) { 60 } else { 71 }) * $g; $sy = 251
  $ex = $sx + $side * $(if ($lead) { 38 } else { 24 }); $ey = $sy + $(if ($lead) { 94 } else { 106 }) * $long
  $tx = 200 + $side * $(if ($lead) { 60 } else { 35 }); $ty = 214; $n = [Math]::Sqrt(($tx - $ex) * ($tx - $ex) + ($ty - $ey) * ($ty - $ey)); $ux = ($tx - $ex) / $n; $uy = ($ty - $ey) / $n
  $l = $(if ($lead) { 108 } else { 116 }) * $long; $wx = $ex + $ux * $l; $wy = $ey + $uy * $l; $z = if ($lead) { 1.12 } else { 1 }
  $deg = [Math]::Round([Math]::Atan2($ux, -$uy) * 180 / [Math]::PI, 1).ToString($inv); $s = [Math]::Round($z * [Math]::Sqrt($t), 3).ToString($inv)
  @{ upper = (Get-Limb $sx ($sy + 3) (29 * $t) $ex $ey (16.5 * $t)); fore = (Get-Limb $ex $ey (16.5 * $t) ($ex + $ux * 34) ($ey + $uy * 34) (21 * $t)) + (Get-Limb ($ex + $ux * 34) ($ey + $uy * 34) (21 * $t) $wx $wy (12.5 * $t))
    hand = "<g transform='translate($(Join-Point $wx $wy)) rotate($deg) scale($($(if ($side -gt 0) { '-' }))$s $s)'><path class='o' d='M-15 6V-10Q-23 -14 -22 -26Q-22 -42 -8 -43H9Q21 -42 21 -28Q21 -14 15 -8V6z'/><path class='g' d='M-15 6V-10Q-23 -14 -22 -26Q-22 -42 -8 -43H9Q21 -42 21 -28Q21 -14 15 -8V6z'/><path class='n' d='M-15 -6H15M-12 -28H8Q13 -27 13 -22'/></g>" }
}
function New-Outline($woman, $height, $reach, $weight, $stance) {
  $k = [Math]::Max(0.84, [Math]::Min(1.42, 703 * $weight / ($height * $height) / 24)); $g = [Math]::Sqrt($k); $long = [Math]::Max(0.9, [Math]::Min(1.12, $reach / $height / 1.02))
  $neck = $(if ($woman) { 20 } else { 28 }) * $g; $sh = $(if ($woman) { 58 } else { 70 }) * $g; $lat = $(if ($woman) { 60 } else { 78 }) * $g; $waist = $(if ($woman) { 49 } else { 58 }) * $k; $hip = $(if ($woman) { 68 } else { 66 }) * $g; $head = $(if ($woman) { 30 } else { 33 }) * [Math]::Pow($g, 0.4)
  $half = { param($d) "$(Join-Point (200 + $d * $neck) 180)L$(Join-Point (200 + $d * $neck) 200)Q$(Join-Point (200 + $d * ($neck + 9)) 217) $(Join-Point (200 + $d * $sh) 226)L$(Join-Point (200 + $d * ($lat + 6)) 262)Q$(Join-Point (200 + $d * $lat) 318) $(Join-Point (200 + $d * $waist) 372)Q$(Join-Point (200 + $d * ($waist - 1)) 390) $(Join-Point (200 + $d * $hip) 418)V440" }
  $torso = "M$(& $half (-1))H200V180zM$(& $half 1)H200V180z"
  $px = { param($n) [Math]::Round($n, 1).ToString($inv) }
  $c = { param($x, $y) "$(& $px (200 + $head * $x)) $y" }   # across the head, -1 to 1
  $skull = "M$(& $c (-0.97) 148)C$(& $c (-1.06) 98) $(& $c 1.06 98) $(& $c 0.97 148)L$(& $c 0.9 174)Q$(& $c 0.82 190) $(& $c 0.42 204)Q$(& $c 0 211) $(& $c (-0.42) 204)Q$(& $c (-0.82) 190) $(& $c (-0.9) 174)z"
  $ears = "M$(& $c (-0.93) 147)C$(& $c (-1.3) 138) $(& $c (-1.22) 174) $(& $c (-0.92) 172)zM$(& $c 0.93 147)C$(& $c 1.3 138) $(& $c 1.22 174) $(& $c 0.92 172)z"
  $thigh = $hip + 12 * $g; $shorts = "M$(& $px (200 - $hip + 2)) 404H$(& $px (200 + $hip - 2))Q$(& $px (200 + $thigh)) 440 $(& $px (200 + $thigh + 5)) 560H206L200 486L194 560H$(& $px (200 - $thigh - 5))Q$(& $px (200 - $thigh)) 440 $(& $px (200 - $hip + 2)) 404z"
  # Orthodox leads with the left hand, which is on the viewer's right. Fighters who switch, or have no listed stance, are drawn square.
  $leadSide = @{ o = 1; s = -1; n = 0 }[$stance]; $rear = Get-Arm $(if ($leadSide -eq -1) { 1 } else { -1 }) $false $g $long $woman; $front = Get-Arm $(if ($leadSide -eq -1) { -1 } else { 1 }) ($leadSide -ne 0) $g $long $woman
  $s = (1.16 * $height / 70).ToString('0.###', $inv); $chest = $lat * 0.7
  $body = if ($woman) { "<path class='h' d='M$(& $px (200 - $sh * 0.62)) 222Q$(& $px (200 - $sh * 0.5)) 262 200 264Q$(& $px (200 + $sh * 0.5)) 262 $(& $px (200 + $sh * 0.62)) 222L$(& $px (200 + $lat + 2)) 270L$(& $px (200 + $lat - 2)) 316H$(& $px (200 - $lat + 2))L$(& $px (200 - $lat - 2)) 270z'/><path class='n' d='M200 330V392'/>" }
  else { "<path class='n' d='M200 268V392M$(& $px (200 - $chest)) 292Q$(& $px (200 - $chest * 0.4)) 314 200 300Q$(& $px (200 + $chest * 0.4)) 314 $(& $px (200 + $chest)) 292M$(& $px (200 - $neck - 6)) 234L194 243M$(& $px (200 + $neck + 6)) 234L206 243'/>" }
  "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 400 500'><style>.o{fill:none;stroke:#262a33;stroke-width:7;stroke-linejoin:round}.b{fill:#7a8292}.t{fill:#6b7383}.g{fill:#d8d4cb}.h{fill:#424957}.n{fill:none;stroke:#262a33;stroke-width:2.5;stroke-linecap:round;opacity:.6}</style><path fill='#262a33' d='M0 0h400v500H0z'/><g transform='translate(200 568) scale($s) translate(-200 -500)'>" +
  "<path class='t' d='$torso'/>$body<path class='o' d='$ears$skull'/><path class='b' d='$ears$skull'/><path class='o' d='$shorts'/><path class='h' d='$shorts'/><path fill='#d94b3d' d='M$(& $px (200 - $hip + 2)) 404H$(& $px (200 + $hip - 2))L$(& $px (200 + $hip + 1)) 415H$(& $px (200 - $hip - 1))z'/>" +
  (-join (@($rear, $front) | ForEach-Object { "<path class='o' d='$($_.upper)'/><path class='t' d='$($_.upper)'/>" })) + (-join (@($rear, $front) | ForEach-Object { "<path class='o' d='$($_.fore)'/><path class='b' d='$($_.fore)'/>$($_.hand)" })) + "</g></svg>"
}
