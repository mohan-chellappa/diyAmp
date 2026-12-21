# Generates a 100% full-cut, zero-tab DXF of 108x Flush R15.0 mm Corner Collars
# Material: 5 mm Acrylic (Black or Smoked/Clear)
# Layout: 12 x 9 grid (23.0 x 23.0 mm collars on 25.0 mm pitch = 2.0 mm kerf gap)
# Outer Scrap Frame: 306.0 x 231.0 mm (4.0 mm border on all 4 sides -> 1 outer contour)

param(
    [string]$OutDir = "D:\Documents\DIY Amp\dxf\rev7"
)

$ErrorActionPreference = "Stop"
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }
$OutPath = Join-Path $OutDir "TABBED_04_CORNER_COLLARS_5mm_108pcs.dxf"

class Dxf5mmWriter {
    [System.Text.StringBuilder]$sb
    [double]$ox = 0.0
    [double]$oy = 0.0
    [int]$entityCount = 0

    Dxf5mmWriter() {
        $this.sb = [System.Text.StringBuilder]::new()
        $nl = "`r`n"
        $this.sb.Append("0${nl}SECTION${nl}2${nl}HEADER${nl}9${nl}`$ACADVER${nl}1${nl}AC1009${nl}9${nl}`$INSUNITS${nl}70${nl}4${nl}9${nl}`$MEASUREMENT${nl}70${nl}1${nl}0${nl}ENDSEC${nl}") | Out-Null
        $this.sb.Append("0${nl}SECTION${nl}2${nl}TABLES${nl}0${nl}TABLE${nl}2${nl}LTYPE${nl}70${nl}1${nl}") | Out-Null
        $this.sb.Append("0${nl}LTYPE${nl}2${nl}CONTINUOUS${nl}70${nl}0${nl}3${nl}Solid line${nl}72${nl}65${nl}73${nl}0${nl}40${nl}0.0${nl}0${nl}ENDTAB${nl}") | Out-Null
        $this.sb.Append("0${nl}TABLE${nl}2${nl}LAYER${nl}70${nl}1${nl}0${nl}LAYER${nl}2${nl}0${nl}70${nl}0${nl}62${nl}7${nl}6${nl}CONTINUOUS${nl}0${nl}ENDTAB${nl}0${nl}ENDSEC${nl}") | Out-Null
        $this.sb.Append("0${nl}SECTION${nl}2${nl}BLOCKS${nl}0${nl}ENDSEC${nl}0${nl}SECTION${nl}2${nl}ENTITIES${nl}") | Out-Null
    }

    [void]SetOrigin([double]$x, [double]$y) { $this.ox = $x; $this.oy = $y }
    [string]Fmt([double]$v) { return [string]::Format([System.Globalization.CultureInfo]::InvariantCulture, "{0:F3}", $v) }

    [void]AddLine([double]$x1, [double]$y1, [double]$x2, [double]$y2) {
        if ([Math]::Abs($x1 - $x2) -lt 0.0005 -and [Math]::Abs($y1 - $y2) -lt 0.0005) { return }
        $nl = "`r`n"
        $this.sb.Append("0${nl}LINE${nl}8${nl}0${nl}10${nl}$($this.Fmt($x1 + $this.ox))${nl}20${nl}$($this.Fmt($y1 + $this.oy))${nl}30${nl}0.000${nl}11${nl}$($this.Fmt($x2 + $this.ox))${nl}21${nl}$($this.Fmt($y2 + $this.oy))${nl}31${nl}0.000${nl}") | Out-Null
        $this.entityCount++
    }

    [void]AddCircle([double]$cx, [double]$cy, [double]$d) {
        $nl = "`r`n"; $r = $d / 2.0
        $this.sb.Append("0${nl}CIRCLE${nl}8${nl}0${nl}10${nl}$($this.Fmt($cx + $this.ox))${nl}20${nl}$($this.Fmt($cy + $this.oy))${nl}30${nl}0.000${nl}40${nl}$($this.Fmt($r))${nl}") | Out-Null
        $this.entityCount++
    }

    [void]AddArc([double]$cx, [double]$cy, [double]$r, [double]$a1, [double]$a2) {
        $nl = "`r`n"
        $this.sb.Append("0${nl}ARC${nl}8${nl}0${nl}10${nl}$($this.Fmt($cx + $this.ox))${nl}20${nl}$($this.Fmt($cy + $this.oy))${nl}30${nl}0.000${nl}40${nl}$($this.Fmt($r))${nl}50${nl}$($this.Fmt($a1))${nl}51${nl}$($this.Fmt($a2))${nl}") | Out-Null
        $this.entityCount++
    }

    [void]AddRect([double]$x, [double]$y, [double]$w, [double]$h) {
        $this.AddLine($x, $y, $x + $w, $y); $this.AddLine($x + $w, $y, $x + $w, $y + $h)
        $this.AddLine($x + $w, $y + $h, $x, $y + $h); $this.AddLine($x, $y + $h, $x, $y)
    }

    [void]Save([string]$path) {
        $nl = "`r`n"; $this.sb.Append("0${nl}ENDSEC${nl}0${nl}EOF${nl}") | Out-Null
        [System.IO.File]::WriteAllText($path, $this.sb.ToString(), [System.Text.Encoding]::ASCII)
    }
}

$d = [Dxf5mmWriter]::new()

# 4.0 mm outer scrap frame -> 1 single closed outer contour (306.0 x 231.0 mm)
$d.SetOrigin(0.0, 0.0)
$d.AddRect(0.0, 0.0, 306.0, 231.0)

# 12 x 9 = 108 Flush R15.0 mm Corner Collars (3.45 mm wall grooves + Ø6.4 mm M6 bore)
$collarChain = @(
    @(15.0, 0.0), @(23.0, 0.0), @(23.0, 1.90), @(18.0, 1.90),
    @(18.0, 5.35), @(23.0, 5.35), @(23.0, 8.50), @(21.0, 8.50),
    @(21.0, 21.0), @(8.50, 21.0), @(8.50, 23.0), @(5.35, 23.0),
    @(5.35, 18.0), @(1.90, 18.0), @(1.90, 23.0), @(0.0, 23.0),
    @(0.0, 15.0)
)

for ($row = 0; $row -lt 9; $row++) {
    for ($col = 0; $col -lt 12; $col++) {
        [double]$ox = 4.0 + $col * 25.0
        [double]$oy = 4.0 + $row * 25.0
        $d.SetOrigin($ox, $oy)
        $d.AddArc(15.0, 15.0, 15.0, 180.0, 270.0)
        for ($i = 0; $i -lt ($collarChain.Count - 1); $i++) {
            $p1 = $collarChain[$i]; $p2 = $collarChain[$i + 1]
            $d.AddLine([double]$p1[0], [double]$p1[1], [double]$p2[0], [double]$p2[1])
        }
        $d.AddCircle(15.0, 15.0, 6.4)
    }
}

$d.Save($OutPath)

# Built-in Topological & Layer Audit
$lines = [System.IO.File]::ReadAllLines($OutPath)
$deg = @{}; $segSet = @{}; $dups = 0; $textCount = 0; $cutLen = 0.0
$layers = New-Object System.Collections.Generic.HashSet[string]
$minX = 1e9; $minY = 1e9; $maxX = -1e9; $maxY = -1e9
function Add-Deg5([double]$x, [double]$y) {
    $k = ("{0:F2},{1:F2}" -f $x, $y)
    if ($deg.ContainsKey($k)) { $deg[$k]++ } else { $deg[$k] = 1 }
    if ($x -lt $script:minX) { $script:minX = $x }; if ($x -gt $script:maxX) { $script:maxX = $x }
    if ($y -lt $script:minY) { $script:minY = $y }; if ($y -gt $script:maxY) { $script:maxY = $y }
}

$i = 0
while ($i -lt $lines.Length - 1) {
    if ($lines[$i].Trim() -eq "0") {
        $etype = $lines[$i + 1].Trim()
        if ($etype -eq "TEXT" -or $etype -eq "MTEXT") { $textCount++ }
        if ($etype -eq "LINE" -or $etype -eq "ARC" -or $etype -eq "CIRCLE") {
            $p = @{}; $j = $i + 2
            while ($j -lt $lines.Length - 1 -and $lines[$j].Trim() -ne "0") {
                $p[$lines[$j].Trim()] = $lines[$j + 1].Trim(); $j += 2
            }
            if ($p.ContainsKey("8")) { [void]$layers.Add($p["8"]) }
            if ($etype -eq "LINE") {
                $x1 = [double]$p["10"]; $y1 = [double]$p["20"]; $x2 = [double]$p["11"]; $y2 = [double]$p["21"]
                Add-Deg5 $x1 $y1; Add-Deg5 $x2 $y2
                $cutLen += [Math]::Sqrt([Math]::Pow($x2 - $x1, 2) + [Math]::Pow($y2 - $y1, 2))
                $k1 = ("{0:F2},{1:F2}" -f $x1, $y1); $k2 = ("{0:F2},{1:F2}" -f $x2, $y2)
                $ek = if ($k1 -lt $k2) { "$k1|$k2" } else { "$k2|$k1" }
                if ($segSet.ContainsKey($ek)) { $dups++ } else { $segSet[$ek] = 1 }
            } elseif ($etype -eq "ARC") {
                $cx = [double]$p["10"]; $cy = [double]$p["20"]; $r = [double]$p["40"]
                $a1 = [double]$p["50"] * [Math]::PI / 180.0; $a2 = [double]$p["51"] * [Math]::PI / 180.0
                $x1 = $cx + $r * [Math]::Cos($a1); $y1 = $cy + $r * [Math]::Sin($a1)
                $x2 = $cx + $r * [Math]::Cos($a2); $y2 = $cy + $r * [Math]::Sin($a2)
                Add-Deg5 $x1 $y1; Add-Deg5 $x2 $y2
                $da = [double]$p["51"] - [double]$p["50"]; if ($da -le 0) { $da += 360.0 }
                $cutLen += $r * $da * [Math]::PI / 180.0
            } elseif ($etype -eq "CIRCLE") {
                $cx = [double]$p["10"]; $cy = [double]$p["20"]; $r = [double]$p["40"]
                if (($cx - $r) -lt $minX) { $minX = $cx - $r }; if (($cx + $r) -gt $maxX) { $maxX = $cx + $r }
                if (($cy - $r) -lt $minY) { $minY = $cy - $r }; if (($cy + $r) -gt $maxY) { $maxY = $cy + $r }
                $cutLen += 2.0 * [Math]::PI * $r
            }
            $i = $j; continue
        }
    }
    $i += 2
}

$nonDeg2 = ($deg.Values | Where-Object { $_ -ne 2 }).Count
$layerList = ($layers | Sort-Object) -join ","
$w = [Math]::Round($maxX - $minX, 1); $h = [Math]::Round($maxY - $minY, 1)
$cutM = [Math]::Round($cutLen / 1000.0, 2)
$bytes = (Get-Item $OutPath).Length
$status = if ($dups -eq 0 -and $nonDeg2 -eq 0 -and $textCount -eq 0 -and $layerList -eq "0") { "PASS" } else { "FAIL" }

Write-Output ("DXF_AUDIT: {0} | Entities={1} | Layers={2} | Texts={3} | Dups={4} | NonDeg2={5} | Size={6}x{7} mm | CutLen={8} m | Bytes={9}" -f $status, $d.entityCount, $layerList, $textCount, $dups, $nonDeg2, $w, $h, $cutM, $bytes)
