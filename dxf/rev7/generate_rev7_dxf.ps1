# Rev 7.2 (205.0 x 180.0 x 140.0 mm) Precision Slip-Fit Single-Vendor All-Laser CAD Pack
# - Cabinet height = 140.0 mm (3 mm Btm Alu + 67 mm Silver + 67 mm Smoked + 3 mm Top Alu)
#   Uses 100% standard off-the-shelf 4x M6 x 150 mm Bolts + M6 Brass Dome Cap Nuts + 4x Ø4.2 mm M4 Feet!
# - All 4 ISO 7823-1 Cast Acrylic (2.7-3.3 mm) slip-fit tolerance fixes baked in:
#   1) Alu mortises widened to 3.45 mm x 16.6 / 12.6 mm
#   2) Inner Dust-Seal Strip 11B = 138.8 x 16.0 mm (133.4 body avoids waist hold-off; 5.9 mm outer clearance)
#   3) Concave Collar 11A wall rabbet = 3.40 mm deep x 3.80 mm wide
#   4) Slip-fit walls = 168.6 mm & 143.6 mm (0.20 mm end clearance inside hidden rabbets)
param(
    [string]$OutDir = "D:\Documents\DIY Amp\dxf\rev7"
)

$ErrorActionPreference = "Stop"
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }

class DxfWriter {
    [System.Text.StringBuilder]$sb
    [double]$ox = 0.0
    [double]$oy = 0.0
    [int]$entityCount = 0

    DxfWriter() {
        $this.sb = [System.Text.StringBuilder]::new()
        $this.WriteHeader()
    }

    [void]SetOrigin([double]$x, [double]$y) { $this.ox = $x; $this.oy = $y }
    [string]Fmt([double]$v) { return [string]::Format([System.Globalization.CultureInfo]::InvariantCulture, "{0:F3}", $v) }

    [void]WriteHeader() {
        $nl = "`r`n"
        $this.sb.Append("0${nl}SECTION${nl}2${nl}HEADER${nl}9${nl}`$ACADVER${nl}1${nl}AC1009${nl}9${nl}`$INSUNITS${nl}70${nl}4${nl}9${nl}`$MEASUREMENT${nl}70${nl}1${nl}0${nl}ENDSEC${nl}") | Out-Null
        $this.sb.Append("0${nl}SECTION${nl}2${nl}TABLES${nl}0${nl}TABLE${nl}2${nl}LTYPE${nl}70${nl}1${nl}") | Out-Null
        $this.sb.Append("0${nl}LTYPE${nl}2${nl}CONTINUOUS${nl}70${nl}0${nl}3${nl}Solid line${nl}72${nl}65${nl}73${nl}0${nl}40${nl}0.0${nl}0${nl}ENDTAB${nl}") | Out-Null
        $this.sb.Append("0${nl}TABLE${nl}2${nl}LAYER${nl}70${nl}1${nl}0${nl}LAYER${nl}2${nl}0${nl}70${nl}0${nl}62${nl}7${nl}6${nl}CONTINUOUS${nl}0${nl}ENDTAB${nl}0${nl}ENDSEC${nl}") | Out-Null
        $this.sb.Append("0${nl}SECTION${nl}2${nl}BLOCKS${nl}0${nl}ENDSEC${nl}0${nl}SECTION${nl}2${nl}ENTITIES${nl}") | Out-Null
    }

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

    [void]AddPoly([object[]]$pts) {
        for ($i = 0; $i -lt $pts.Count; $i++) {
            $p1 = $pts[$i]; $p2 = $pts[($i + 1) % $pts.Count]
            $this.AddLine([double]$p1[0], [double]$p1[1], [double]$p2[0], [double]$p2[1])
        }
    }

    [void]AddRect([double]$x, [double]$y, [double]$w, [double]$h) {
        $this.AddLine($x, $y, $x + $w, $y); $this.AddLine($x + $w, $y, $x + $w, $y + $h)
        $this.AddLine($x + $w, $y + $h, $x, $y + $h); $this.AddLine($x, $y + $h, $x, $y)
    }

    [void]AddRoundRect([double]$x, [double]$y, [double]$w, [double]$h, [double]$r) {
        if ($r -le 0.01) { $this.AddRect($x, $y, $w, $h); return }
        $this.AddLine($x + $r, $y, $x + $w - $r, $y);     $this.AddArc($x + $w - $r, $y + $r, $r, 270.0, 360.0)
        $this.AddLine($x + $w, $y + $r, $x + $w, $y + $h - $r); $this.AddArc($x + $w - $r, $y + $h - $r, $r, 0.0, 90.0)
        $this.AddLine($x + $w - $r, $y + $h, $x + $r, $y + $h); $this.AddArc($x + $r, $y + $h - $r, $r, 90.0, 180.0)
        $this.AddLine($x, $y + $h - $r, $x, $y + $r);     $this.AddArc($x + $r, $y + $r, $r, 180.0, 270.0)
    }

    [void]AddSlot([double]$cx, [double]$cy, [double]$w, [double]$h) {
        if ($w -gt $h) {
            $r = $h / 2.0; $half = ($w - $h) / 2.0
            $this.AddLine($cx - $half, $cy - $r, $cx + $half, $cy - $r); $this.AddArc($cx + $half, $cy, $r, 270.0, 90.0)
            $this.AddLine($cx + $half, $cy + $r, $cx - $half, $cy + $r); $this.AddArc($cx - $half, $cy, $r, 90.0, 270.0)
        } else {
            $r = $w / 2.0; $half = ($h - $w) / 2.0
            $this.AddLine($cx - $r, $cy - $half, $cx - $r, $cy + $half); $this.AddArc($cx, $cy + $half, $r, 0.0, 180.0)
            $this.AddLine($cx + $r, $cy + $half, $cx + $r, $cy - $half); $this.AddArc($cx, $cy - $half, $r, 180.0, 360.0)
        }
    }

    [void]Save([string]$path) {
        $nl = "`r`n"; $this.sb.Append("0${nl}ENDSEC${nl}0${nl}EOF${nl}") | Out-Null
        [System.IO.File]::WriteAllText($path, $this.sb.ToString(), [System.Text.Encoding]::ASCII)
    }
}

# ============================================================================
# SHARED BOX CONSTANTS (REV 7.2 — 205 x 180 x 140 mm, 3.45 mm TOLERANCE MORTISES)
# ============================================================================
function Draw-AluMortisesAndRods([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    # 4x Standard M6 x 150 mm Bolt Holes (Ø6.4 mm, 175 x 150 mm C-C)
    foreach ($pt in @(@(15.0, 15.0), @(190.0, 15.0), @(15.0, 165.0), @(190.0, 165.0))) {
        $d.AddCircle($pt[0], $pt[1], 6.4)
    }
    # 8x Outer Wall Tenon Mortises (16.60 x 3.45 mm -> drop-in fit up to 3.35 mm Cast Acrylic!)
    $d.AddRect(52.20,  1.90,   16.60, 3.45)
    $d.AddRect(136.20, 1.90,   16.60, 3.45)
    $d.AddRect(52.20,  174.65, 16.60, 3.45)
    $d.AddRect(136.20, 174.65, 16.60, 3.45)
    $d.AddRect(1.90,   45.70,  3.45,  16.60)
    $d.AddRect(1.90,   117.70, 3.45,  16.60)
    $d.AddRect(199.65, 45.70,  3.45,  16.60)
    $d.AddRect(199.65, 117.70, 3.45,  16.60)

    # 8x Inner Corner Dust-Seal Baffle Mortises (3.45 x 12.60 & 12.60 x 3.45 mm @ Y/X = 7.50..20.10)
    $d.AddRect(22.10,  7.50,   3.45,  12.60)
    $d.AddRect(7.50,   22.10,  12.60, 3.45)
    $d.AddRect(179.45, 7.50,   3.45,  12.60)
    $d.AddRect(184.90, 22.10,  12.60, 3.45)
    $d.AddRect(22.10,  159.90, 3.45,  12.60)
    $d.AddRect(7.50,   154.45, 12.60, 3.45)
    $d.AddRect(179.45, 159.90, 3.45,  12.60)
    $d.AddRect(184.90, 154.45, 12.60, 3.45)
}

function Draw-AluTopRoofInner([DxfWriter]$d, [double]$ox, [double]$oy) {
    Draw-AluMortisesAndRods $d $ox $oy
    $d.AddRoundRect(52.5, 38.0, 100.0, 52.0, 3.0)
    foreach ($pt in @(@(43.0, 46.0), @(43.0, 82.0), @(162.0, 46.0), @(162.0, 82.0))) {
        $d.AddCircle($pt[0], $pt[1], 3.2)
    }
    foreach ($pt in @(@(60.5, 121.0), @(144.5, 121.0), @(60.5, 150.0), @(144.5, 150.0))) {
        $d.AddCircle($pt[0], $pt[1], 3.4)
    }
    $d.SetOrigin(0, 0)
}

function Draw-AluBottomFloorInner([DxfWriter]$d, [double]$ox, [double]$oy) {
    Draw-AluMortisesAndRods $d $ox $oy
    # 4x Plumb M3 Tier Standoff Holes (141.0 x 106.0 mm C-C @ X=32/173, Y=38/144)
    foreach ($pt in @(@(32.0, 38.0), @(173.0, 38.0), @(32.0, 144.0), @(173.0, 144.0))) {
        $d.AddCircle($pt[0], $pt[1], 3.2)
    }
    # 4x Dedicated Ø4.2 mm M4 Cabinet Foot Holes (clears M6 bolts, seal mortises & tiers!)
    foreach ($pt in @(@(36.0, 16.0), @(169.0, 16.0), @(36.0, 164.0), @(169.0, 164.0))) {
        $d.AddCircle($pt[0], $pt[1], 4.2)
    }
    $d.SetOrigin(0, 0)
}

# Slip-fit walls: H = 70.0 mm (67.0 mm body + 3.0 mm tenons)
# Front/Rear W = 168.60 mm (tenons @ x=42.30 & 126.30); Side W = 143.60 mm (tenons @ x=35.80 & 107.80)
function Draw-WallOutline([DxfWriter]$d, [double]$ox, [double]$oy, [double]$w, [double]$t1, [double]$t2, [string]$mode) {
    $d.SetOrigin($ox, $oy)
    $t1a = $t1 - 8.0; $t1b = $t1 + 8.0
    $t2a = $t2 - 8.0; $t2b = $t2 + 8.0
    if ($mode -eq "BTM_TENONS_DN") {
        $pts = @(
            @(0.0, 3.0), @($t1a, 3.0), @($t1a, 0.0), @($t1b, 0.0), @($t1b, 3.0),
            @($t2a, 3.0), @($t2a, 0.0), @($t2b, 0.0), @($t2b, 3.0), @($w, 3.0),
            @($w, 70.0), @(0.0, 70.0)
        )
        $d.AddPoly($pts)
    } else {
        $pts = @(
            @(0.0, 0.0), @($w, 0.0), @($w, 67.0),
            @($t2b, 67.0), @($t2b, 70.0), @($t2a, 70.0), @($t2a, 67.0),
            @($t1b, 67.0), @($t1b, 70.0), @($t1a, 70.0), @($t1a, 67.0),
            @(0.0, 67.0)
        )
        $d.AddPoly($pts)
    }
    $d.SetOrigin(0, 0)
}

# 03 Upper Front (168.6 x 70.0): top tenons UP @ y=67..70, LCD U-notch DOWN @ y=0..37.4, x=12.8..124.8
function Draw-UpperFront([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $pts = @(
        @(0.0, 0.0), @(12.8, 0.0), @(12.8, 37.4), @(124.8, 37.4), @(124.8, 0.0), @(168.6, 0.0),
        @(168.6, 67.0),
        @(134.3, 67.0), @(134.3, 70.0), @(118.3, 70.0), @(118.3, 67.0),
        @(50.3, 67.0), @(50.3, 70.0), @(34.3, 70.0), @(34.3, 67.0),
        @(0.0, 67.0)
    )
    $d.AddPoly($pts)
    $d.SetOrigin(0, 0)
}

function Draw-LowerFrontInner([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.AddCircle(143.8, 49.0, 7.2)   # HW-040 @ X_box=162.0, Z_box=49.0 (21 mm below Z=70 waist!)
    $d.SetOrigin(0, 0)
}

function Draw-LowerFront([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $pts = @(
        @(0.0, 3.0), @(34.3, 3.0), @(34.3, 0.0), @(50.3, 0.0), @(50.3, 3.0),
        @(118.3, 3.0), @(118.3, 0.0), @(134.3, 0.0), @(134.3, 3.0), @(168.6, 3.0),
        @(168.6, 70.0), @(124.8, 70.0), @(124.8, 32.6), @(12.8, 32.6), @(12.8, 70.0), @(0.0, 70.0)
    )
    $d.AddPoly($pts)
    Draw-LowerFrontInner $d $ox $oy
    $d.SetOrigin(0, 0)
}

function Draw-UpperRearInner([DxfWriter]$d, [double]$ox, [double]$oy, [bool]$tenonsDown) {
    $d.SetOrigin($ox, $oy)
    # Z_box=115.0 (22 mm below Roof 137) => y=45.0 (normal) / y=25.0 (tenonsDown)
    # Z_box=89.0  (19 mm above Waist 70) => y=19.0 (normal) / y=51.0 (tenonsDown)
    $yRow1 = if ($tenonsDown) { 25.0 } else { 45.0 }
    $yRow2 = if ($tenonsDown) { 51.0 } else { 19.0 }
    foreach ($px in @(21.8, 58.8, 95.8, 132.8)) {
        $d.AddCircle($px, $yRow1, 8.0)
        $d.AddCircle($px + 15.0, $yRow1, 8.0)
    }
    foreach ($px in @(35.8, 76.8, 117.8)) {
        $d.AddCircle($px, $yRow2, 8.0)
        $d.AddCircle($px + 15.0, $yRow2, 8.0)
    }
    $d.SetOrigin(0, 0)
}

function Draw-LowerRearInner([DxfWriter]$d, [double]$ox, [double]$oy, [bool]$tenonsUp) {
    $d.SetOrigin($ox, $oy)
    # Z_box=42.0 -> y=42.0 (tenons DOWN) / y=28.0 (tenons UP)
    $yc = if ($tenonsUp) { 28.0 } else { 42.0 }
    $d.AddCircle(33.8, $yc, 20.2)
    $d.AddRect(65.8, $yc - 10.75, 28.5, 21.5)
    $d.AddCircle(119.8, $yc, 6.2)
    $d.AddSlot(145.8, $yc, 10.0, 4.0)
    $d.AddCircle(139.8, $yc, 2.7)
    $d.AddCircle(151.8, $yc, 2.7)
    $d.SetOrigin(0, 0)
}

function Draw-LowerLeftInner([DxfWriter]$d, [double]$ox, [double]$oy, [bool]$tenonsUp) {
    $d.SetOrigin($ox, $oy)
    # Z_box=28.0..55.0 => normal yb=28.0 (yc=41.5), flipped yb=15.0 (yc=28.5)
    $yb = if ($tenonsUp) { 15.0 } else { 28.0 }
    $yc = $yb + 13.5
    $d.AddRect(18.3, $yb, 107.0, 27.0)
    $d.AddCircle(13.8, $yc, 2.5)
    $d.AddCircle(129.8, $yc, 2.5)
    $d.SetOrigin(0, 0)
}

# Plate 11A: Concave Slide-Under R13 Collar (20.0 x 20.0 mm, 3.40 mm wall rabbets, 6.4 mm U-slot)
function Draw-ConcaveCornerCollar([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.AddArc(13.0, 13.0, 13.0, 180.0, 270.0)
    $d.AddLine(13.0, 0.0,  16.2, 0.0)
    $d.AddLine(16.2, 0.0,  16.2, 3.40)
    $d.AddLine(16.2, 3.40, 20.0, 3.40)
    $d.AddLine(20.0, 3.40, 20.0, 9.8)
    $d.AddLine(20.0, 9.8,  13.0, 9.8)
    $d.AddArc(13.0, 13.0, 3.2, 90.0, 270.0)
    $d.AddLine(13.0, 16.2, 20.0, 16.2)
    $d.AddLine(20.0, 16.2, 20.0, 20.0)
    $d.AddLine(20.0, 20.0, 3.40, 20.0)
    $d.AddLine(3.40, 20.0, 3.40, 16.2)
    $d.AddLine(3.40, 16.2, 0.0,  16.2)
    $d.AddLine(0.0,  16.2, 0.0,  13.0)
    $d.SetOrigin(0, 0)
}

# Plate 11B: Kerf-Relieved Inner Dust-Seal Strip (138.8 x 16.0 mm: 133.4 body + 2x 2.7 tenons, 12 mm wide)
function Draw-DustSealStripHoriz([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    # 133.4 mm body (x=2.7..136.1) + 2.7 mm tenons @ y=1.9..13.9 (1.9 mm outer, 2.1 mm inner shoulders)
    $pts = @(
        @(0.0, 1.9), @(2.7, 1.9), @(2.7, 0.0), @(136.1, 0.0), @(136.1, 1.9), @(138.8, 1.9),
        @(138.8, 13.9), @(136.1, 13.9), @(136.1, 16.0), @(2.7, 16.0), @(2.7, 13.9), @(0.0, 13.9)
    )
    $d.AddPoly($pts)
    $d.SetOrigin(0, 0)
}

function Draw-LcdClampBarInner([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.AddCircle(35.5, 9.0, 4.3); $d.AddCircle(110.5, 9.0, 4.3)
    $d.SetOrigin(0, 0)
}

function Draw-InternalTopTierInner([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    foreach ($pt in @(@(7.0, 7.0), @(148.0, 7.0), @(7.0, 113.0), @(148.0, 113.0))) { $d.AddCircle($pt[0], $pt[1], 3.2) }
    $d.AddCircle(56.0, 58.0, 10.0); $d.AddCircle(88.0, 58.0, 10.0)
    $d.AddCircle(56.0, 36.0, 12.0); $d.AddCircle(88.0, 36.0, 12.0)
    foreach ($sx in @(38.65, 57.15, 68.15, 86.65, 97.65, 116.15)) { $d.AddSlot($sx, 90.0, 3.5, 7.0) }
    foreach ($pt in @(@(108.0, 61.5), @(146.0, 61.5), @(108.0, 33.5), @(146.0, 33.5))) { $d.AddSlot($pt[0], $pt[1], 8.0, 3.5) }
    $d.AddRect(39.75, 76.0, 75.5, 2.0)
    foreach ($pt in @(@(16.0, 70.0), @(31.0, 70.0), @(16.0, 28.0), @(31.0, 28.0))) { $d.AddRect($pt[0] - 1.75, $pt[1] - 1.0, 3.5, 2.0) }
    $d.AddSlot(23.0, 94.5, 16.0, 7.0); $d.AddSlot(134.0, 94.5, 16.0, 7.0)
    $d.SetOrigin(0, 0)
}

function Draw-InternalBottomTierOutline([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.AddPoly(@(@(0.0, 0.0), @(165.0, 0.0), @(165.0, 121.5), @(157.5, 121.5), @(157.5, 140.0), @(7.5, 140.0), @(7.5, 121.5), @(0.0, 121.5)))
    $d.SetOrigin(0, 0)
}

function Draw-InternalBottomTierInner([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    foreach ($pt in @(@(12.0, 7.0), @(153.0, 7.0), @(12.0, 113.0), @(153.0, 113.0))) { $d.AddCircle($pt[0], $pt[1], 3.2) }
    foreach ($pt in @(@(28.0, 98.0), @(120.0, 98.0), @(28.0, 61.0), @(120.0, 61.0))) { $d.AddSlot($pt[0], $pt[1], 8.0, 3.5) }
    $d.AddSlot(145.5, 92.0, 3.5, 8.0); $d.AddSlot(145.5, 46.0, 3.5, 8.0)
    $d.AddSlot(28.0, 124.0, 6.0, 3.5); $d.AddSlot(60.0, 124.0, 6.0, 3.5); $d.AddSlot(76.0, 124.0, 6.0, 3.5); $d.AddSlot(103.0, 124.0, 6.0, 3.5)
    foreach ($pt in @(@(26.0, 18.0), @(69.0, 18.0), @(86.0, 20.0), @(128.0, 20.0))) { $d.AddSlot($pt[0], $pt[1], 6.0, 3.5) }
    $d.SetOrigin(0, 0)
}

# ============================================================================
# TABBED SHEET #1: 3 mm DARK SMOKED ACRYLIC (322.2 x 272.0 mm, Zero-Tab 4 mm Outer Scrap Frame)
# ============================================================================
function Draw-Tabbed01Rev72Smoked([DxfWriter]$d) {
    $d.SetOrigin(0, 0)
    $d.AddRect(0.0, 0.0, 322.2, 272.0)

    # Row 1 (Y=4..74): 05 Upper Rear (4..172.6) + 07 Upper Right (174.6..318.2)
    Draw-WallOutline $d 4.0   4.0 168.6 42.3 126.3 "TOP_TENONS_UP"
    Draw-UpperRearInner $d 4.0 4.0 $false
    Draw-WallOutline $d 174.6 4.0 143.6 35.8 107.8 "TOP_TENONS_UP"

    # Row 2 (Y=76..196): 12 Top Tier + 10A + 10B + 8 Pads (all cut loose inside scrap frame)
    $d.SetOrigin(0, 0)
    $d.AddRoundRect(4.0, 76.0, 155.0, 120.0, 3.0)
    Draw-InternalTopTierInner $d 4.0 76.0
    $d.AddRoundRect(164.0, 79.0, 108.0, 60.0, 3.0)
    $d.AddRect(276.0, 79.0,  18.0, 14.0)
    $d.AddRect(297.0, 79.0,  18.0, 14.0)
    $d.AddRect(276.0, 96.0,  18.0, 14.0)
    $d.AddRect(297.0, 96.0,  18.0, 14.0)
    $d.AddRect(164.0, 142.0, 146.0, 18.0)
    Draw-LcdClampBarInner $d 164.0 142.0
    for ($col = 0; $col -lt 4; $col++) { $d.AddRect(164.0 + $col * 21.0, 163.0, 18.0, 14.0) }
    for ($c = 0; $c -lt 4; $c++) {
        [double]$sx = 164.0 + $c * 25.0
        $d.AddRect($sx, 181.0, 22.0, 12.0)
        $d.AddCircle($sx + 5.5, 187.0, 3.2)
    }
    for ($c = 0; $c -lt 4; $c++) {
        [double]$wx = 258.0 + $c * 14.0
        $d.AddCircle($wx, 170.0, 10.0)
        $d.AddCircle($wx, 170.0, 3.2)
    }

    # Row 3 (Y=198..268): 03 Upper Front (U-notch DOWN @ Y=198..235.4) + 07 Upper Left (tenons UP @ Y=265..268)
    Draw-UpperFront  $d 4.0   198.0
    Draw-WallOutline $d 174.6 198.0 143.6 35.8 107.8 "TOP_TENONS_UP"
}

# ============================================================================
# TABBED SHEET #2: 3 mm FROSTED SILVER / CLEAR ACRYLIC (322.2 x 292.0 mm, Zero-Tab 4 mm Outer Scrap Frame)
# ============================================================================
function Draw-Tabbed02Rev72Silver([DxfWriter]$d) {
    $d.SetOrigin(0, 0)
    $d.AddRect(0.0, 0.0, 322.2, 292.0)

    # Row 1 (Y=4..74): 06 Lower Rear (4..172.6) + 09 Lower Right (174.6..318.2)
    Draw-WallOutline $d 4.0   4.0 168.6 42.3 126.3 "BTM_TENONS_DN"
    Draw-LowerRearInner $d 4.0 4.0 $false
    Draw-WallOutline $d 174.6 4.0 143.6 35.8 107.8 "BTM_TENONS_DN"

    # Row 2 (Y=76..216): 13 Bottom Tier (4..169)
    Draw-InternalBottomTierOutline $d 4.0 76.0
    Draw-InternalBottomTierInner   $d 4.0 76.0

    # Row 3 (Y=218..288): 04 Lower Front (4..172.6) + 08 Lower Left (174.6..318.2)
    Draw-LowerFront     $d 4.0   218.0
    Draw-WallOutline    $d 174.6 218.0 143.6 35.8 107.8 "BTM_TENONS_DN"
    Draw-LowerLeftInner $d 174.6 218.0 $false
}

# ============================================================================
# TABBED SHEET #3: 3 mm BRUSHED ALUMINUM (205.0 x 362.0 mm)
# ============================================================================
function Draw-Tabbed03Aluminum([DxfWriter]$d) {
    $d.SetOrigin(0, 0)
    $d.AddLine(15.0,  0.0,   190.0, 0.0);   $d.AddArc(190.0, 15.0,  15.0, 270.0, 360.0)
    $d.AddLine(205.0, 15.0,  205.0, 165.0); $d.AddArc(190.0, 165.0, 15.0, 0.0,   90.0)
    $d.AddLine(190.0, 180.0, 189.0, 180.0); $d.AddLine(189.0, 180.0, 189.0, 182.0); $d.AddLine(189.0, 182.0, 190.0, 182.0)
    $d.AddArc(190.0,  197.0, 15.0, 270.0, 360.0); $d.AddLine(205.0, 197.0, 205.0, 347.0); $d.AddArc(190.0, 347.0, 15.0, 0.0, 90.0)
    $d.AddLine(190.0, 362.0, 15.0,  362.0); $d.AddArc(15.0,  347.0, 15.0, 90.0,  180.0)
    $d.AddLine(0.0,   347.0, 0.0,   197.0); $d.AddArc(15.0,  197.0, 15.0, 180.0, 270.0)
    $d.AddLine(15.0,  182.0, 16.0,  182.0); $d.AddLine(16.0,  182.0, 16.0,  180.0); $d.AddLine(16.0,  180.0, 15.0,  180.0)
    $d.AddArc(15.0,   165.0, 15.0, 90.0,  180.0); $d.AddLine(0.0,   165.0, 0.0,   15.0); $d.AddArc(15.0,  15.0,  15.0, 180.0, 270.0)
    $d.AddRect(18.5, 180.0, 168.0, 2.0)
    Draw-AluTopRoofInner     $d 0.0 0.0
    Draw-AluBottomFloorInner $d 0.0 182.0
}

$summary = @()
function Export-Dxf([string]$name, [scriptblock]$drawBlock) {
    $d = [DxfWriter]::new()
    & $drawBlock $d
    $full = Join-Path $OutDir $name
    $d.Save($full)
    $script:summary += [PSCustomObject]@{ File = $name; Entities = $d.entityCount; Bytes = (Get-Item $full).Length }
}

Export-Dxf "TABBED_01_DARK_SMOKED_ACRYLIC_3mm_314x330mm.dxf"   { param($d) Draw-Tabbed01Rev72Smoked $d }
Export-Dxf "TABBED_02_FROSTED_SILVER_ACRYLIC_3mm_314x324mm.dxf" { param($d) Draw-Tabbed02Rev72Silver $d }
Export-Dxf "TABBED_03_BRUSHED_ALUMINUM_3mm_205x362mm.dxf"       { param($d) Draw-Tabbed03Aluminum    $d }

Export-Dxf "01_ALU_TOP_ROOF_205x180x3mm.dxf"               { param($d) $d.AddRoundRect(0, 0, 205.0, 180.0, 15.0); Draw-AluTopRoofInner $d 0 0 }
Export-Dxf "02_ALU_BOTTOM_FLOOR_205x180x3mm.dxf"           { param($d) $d.AddRoundRect(0, 0, 205.0, 180.0, 15.0); Draw-AluBottomFloorInner $d 0 0 }
Export-Dxf "03_UPPER_FRONT_SMOKED_169x70x3mm.dxf"          { param($d) Draw-UpperFront $d 0 0 }
Export-Dxf "04_LOWER_FRONT_SILVER_169x70x3mm.dxf"          { param($d) Draw-LowerFront $d 0 0 }
Export-Dxf "05_UPPER_REAR_SMOKED_SPEAKERS_169x70x3mm.dxf"  { param($d) Draw-WallOutline $d 0 0 168.6 42.3 126.3 "TOP_TENONS_UP"; Draw-UpperRearInner $d 0 0 $false }
Export-Dxf "06_LOWER_REAR_SILVER_POWER_IO_169x70x3mm.dxf"  { param($d) Draw-WallOutline $d 0 0 168.6 42.3 126.3 "BTM_TENONS_DN"; Draw-LowerRearInner $d 0 0 $false }
Export-Dxf "07_UPPER_SIDE_WALL_SMOKED_144x70x3mm.dxf"      { param($d) Draw-WallOutline $d 0 0 143.6 35.8 107.8 "TOP_TENONS_UP" }
Export-Dxf "08_LOWER_LEFT_SILVER_JLV09_144x70x3mm.dxf"     { param($d) Draw-WallOutline $d 0 0 143.6 35.8 107.8 "BTM_TENONS_DN"; Draw-LowerLeftInner $d 0 0 $false }
Export-Dxf "09_LOWER_RIGHT_SILVER_SOLID_144x70x3mm.dxf"    { param($d) Draw-WallOutline $d 0 0 143.6 35.8 107.8 "BTM_TENONS_DN" }
Export-Dxf "10_TOP_WINDOW_AND_LCD_CLAMP_3mm.dxf"           { param($d) $d.AddRoundRect(0, 0, 108.0, 60.0, 3.0); $d.SetOrigin(115.0, 0.0); $d.AddRect(0, 0, 146.0, 18.0); Draw-LcdClampBarInner $d 115.0 0.0 }
Export-Dxf "11A_CONCAVE_CORNER_COLLAR_20x20x3mm.dxf"       { param($d) Draw-ConcaveCornerCollar $d 0 0 }
Export-Dxf "11B_CORNER_DUST_SEAL_STRIP_139x16x3mm.dxf"     { param($d) Draw-DustSealStripHoriz $d 0 0 }
Export-Dxf "12_INTERNAL_TOP_TIER_155x120x3mm.dxf"          { param($d) $d.AddRoundRect(0, 0, 155.0, 120.0, 3.0); Draw-InternalTopTierInner $d 0 0 }
Export-Dxf "13_INTERNAL_BOTTOM_TIER_165x140x3mm.dxf"       { param($d) Draw-InternalBottomTierOutline $d 0 0; Draw-InternalBottomTierInner $d 0 0 }

Write-Host "`n=== REV 7.2 PRECISION SLIP-FIT DXF TOPOLOGICAL AUDIT ==="
$allPass = $true; $auditRows = @()
foreach ($item in $summary) {
    $path = Join-Path $OutDir $item.File
    $lines = [System.IO.File]::ReadAllLines($path)
    $deg = @{}; $segSet = @{}; $dups = 0; $textCount = 0; $cutLen = 0.0
    $layers = New-Object System.Collections.Generic.HashSet[string]
    $minX = 1e9; $minY = 1e9; $maxX = -1e9; $maxY = -1e9
    function Add-Deg($x, $y) {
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
                $props = @{}; $j = $i + 2
                while ($j -lt $lines.Length - 1 -and $lines[$j].Trim() -ne "0") {
                    $props[$lines[$j].Trim()] = $lines[$j + 1].Trim(); $j += 2
                }
                if ($props.ContainsKey("8")) { [void]$layers.Add($props["8"]) }
                if ($etype -eq "LINE") {
                    $x1 = [double]$props["10"]; $y1 = [double]$props["20"]; $x2 = [double]$props["11"]; $y2 = [double]$props["21"]
                    $cutLen += [Math]::Sqrt([Math]::Pow($x2 - $x1, 2) + [Math]::Pow($y2 - $y1, 2))
                    Add-Deg $x1 $y1; Add-Deg $x2 $y2
                    $pA = "{0:F2},{1:F2}" -f $x1, $y1; $pB = "{0:F2},{1:F2}" -f $x2, $y2
                    $sk = if ($pA -lt $pB) { "$pA|$pB" } else { "$pB|$pA" }
                    if ($segSet.ContainsKey($sk)) { $dups++ } else { $segSet[$sk] = 1 }
                } elseif ($etype -eq "ARC") {
                    $cx = [double]$props["10"]; $cy = [double]$props["20"]; $r = [double]$props["40"]
                    $a1d = [double]$props["50"]; $a2d = [double]$props["51"]
                    $span = $a2d - $a1d; if ($span -le 0) { $span += 360.0 }
                    $cutLen += ($span / 360.0) * 2.0 * [Math]::PI * $r
                    Add-Deg ($cx + $r * [Math]::Cos($a1d * [Math]::PI / 180.0)) ($cy + $r * [Math]::Sin($a1d * [Math]::PI / 180.0))
                    Add-Deg ($cx + $r * [Math]::Cos($a2d * [Math]::PI / 180.0)) ($cy + $r * [Math]::Sin($a2d * [Math]::PI / 180.0))
                } elseif ($etype -eq "CIRCLE") { $cutLen += 2.0 * [Math]::PI * [double]$props["40"] }
                $i = $j; continue
            }
        }
        $i++
    }
    $nonDeg2 = 0; foreach ($kv in $deg.GetEnumerator()) { if ($kv.Value -ne 2) { $nonDeg2++ } }
    $ok = ($layers.Count -eq 1 -and $layers.Contains("0") -and $textCount -eq 0 -and $dups -eq 0 -and $nonDeg2 -eq 0)
    if (-not $ok) { $allPass = $false }
    $auditRows += [PSCustomObject]@{ File = $item.File; Status = if ($ok) { "PASS" } else { "FAIL" }; Dups = $dups; NonDeg2 = $nonDeg2; SizeMm = ("{0:F1}x{1:F1}" -f ($maxX-$minX), ($maxY-$minY)); CutM = [Math]::Round($cutLen/1000.0, 2) }
}
$auditRows | Format-Table -AutoSize
if (-not $allPass) { throw "DXF audit FAILED!" }
Write-Host "ALL $($auditRows.Count) REV 7.2 DXF FILES PASSED 100%."
