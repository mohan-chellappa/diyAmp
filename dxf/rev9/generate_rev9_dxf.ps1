# Rev 9.0 Compact 3-Job All-Laser Fabrication Pack (205.0 x 180.0 x 106.0 mm)
# - Outer Height: 106.0 mm (3 mm Alu Floor + 100.0 mm Single-Piece Solid Walls + 3 mm Alu Roof)
# - Corners: 4x Robu.in ABS Black Pillars (23 x 23 x 100 mm, R15.0) w/ Captive M4 Hex-Nut Pockets & M4 x 16 mm Screws
# - All 18 loose acrylic parts (8 main plates + 2 backup rails + 8 LCD pads) cut inside 4.0 mm frame on 1 sheet: 407.2 x 364.0 mm (< 450x450)
# - Both Aluminum plates + 4x tabbed 46 x 17 mm window rails (Ø2.5 M3 tap) on 1 sheet: 205.0 x 362.0 mm (< 450x450)
# - Solid Left & Right side walls (143.6 x 106.0 mm, no side cutouts)

param(
    [string]$OutDir = "D:\Documents\DIY Amp\dxf\rev9"
)

$ErrorActionPreference = "Stop"
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }

class Rev9DxfWriter {
    [System.Text.StringBuilder]$sb
    [double]$ox = 0.0
    [double]$oy = 0.0
    [int]$entityCount = 0

    Rev9DxfWriter() {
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
        $this.AddLine($x + $r, $y, $x + $w - $r, $y);         $this.AddArc($x + $w - $r, $y + $r, $r, 270.0, 360.0)
        $this.AddLine($x + $w, $y + $r, $x + $w, $y + $h - $r); $this.AddArc($x + $w - $r, $y + $h - $r, $r, 0.0, 90.0)
        $this.AddLine($x + $w - $r, $y + $h, $x + $r, $y + $h); $this.AddArc($x + $r, $y + $h - $r, $r, 90.0, 180.0)
        $this.AddLine($x, $y + $h - $r, $x, $y + $r);         $this.AddArc($x + $r, $y + $r, $r, 180.0, 270.0)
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

# --- ALUMINUM ROOF & FLOOR HELPERS (4x M4 Ø4.4 mm corners + 8x 16.60x3.45 mm wall mortises) ---
function Draw-Rev9AluBase([Rev9DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    foreach ($pt in @(@(15.0, 15.0), @(190.0, 15.0), @(15.0, 165.0), @(190.0, 165.0))) {
        $d.AddCircle($pt[0], $pt[1], 4.4)
    }
    $d.AddRoundRect(52.20,  1.90,   16.60, 3.45,  0.5)
    $d.AddRoundRect(136.20, 1.90,   16.60, 3.45,  0.5)
    $d.AddRoundRect(52.20,  174.65, 16.60, 3.45,  0.5)
    $d.AddRoundRect(136.20, 174.65, 16.60, 3.45,  0.5)
    $d.AddRoundRect(1.90,   45.70,  3.45,  16.60, 0.5)
    $d.AddRoundRect(1.90,   117.70, 3.45,  16.60, 0.5)
    $d.AddRoundRect(199.65, 45.70,  3.45,  16.60, 0.5)
    $d.AddRoundRect(199.65, 117.70, 3.45,  16.60, 0.5)
}

function Draw-Rev9AluTopRoofInner([Rev9DxfWriter]$d, [double]$ox, [double]$oy) {
    Draw-Rev9AluBase $d $ox $oy
    # 100.0 x 52.0 mm (R3.0) Top Window opening + 4x tabbed 46.0 x 17.0 mm Alu Retainer Rails (R1.5 corners)
    $d.AddLine(55.5, 38.0, 77.5, 38.0)
    [double]$rRail = 1.5
    foreach ($col in @(@(55.5, 101.5, 77.5, 79.5), @(103.5, 149.5, 125.5, 127.5))) {
        [double]$rx0 = $col[0]; [double]$rx1 = $col[1]; [double]$tx0 = $col[2]; [double]$tx1 = $col[3]
        $d.AddLine($tx0, 38.0, $tx0, 45.0)
        $d.AddLine($tx0, 45.0, $rx0 + $rRail, 45.0); $d.AddArc($rx0 + $rRail, 45.0 + $rRail, $rRail, 180.0, 270.0)
        $d.AddLine($rx0, 45.0 + $rRail, $rx0, 62.0 - $rRail); $d.AddArc($rx0 + $rRail, 62.0 - $rRail, $rRail, 90.0, 180.0)
        $d.AddLine($rx0 + $rRail, 62.0, $tx0, 62.0); $d.AddLine($tx0, 62.0, $tx0, 66.0)
        $d.AddLine($tx0, 66.0, $rx0 + $rRail, 66.0); $d.AddArc($rx0 + $rRail, 66.0 + $rRail, $rRail, 180.0, 270.0)
        $d.AddLine($rx0, 66.0 + $rRail, $rx0, 83.0 - $rRail); $d.AddArc($rx0 + $rRail, 83.0 - $rRail, $rRail, 90.0, 180.0)
        $d.AddLine($rx0 + $rRail, 83.0, $rx1 - $rRail, 83.0); $d.AddArc($rx1 - $rRail, 83.0 - $rRail, $rRail, 0.0, 90.0)
        $d.AddLine($rx1, 83.0 - $rRail, $rx1, 66.0 + $rRail); $d.AddArc($rx1 - $rRail, 66.0 + $rRail, $rRail, 270.0, 360.0)
        $d.AddLine($rx1 - $rRail, 66.0, $tx1, 66.0); $d.AddLine($tx1, 66.0, $tx1, 62.0)
        $d.AddLine($tx1, 62.0, $rx1 - $rRail, 62.0); $d.AddArc($rx1 - $rRail, 62.0 - $rRail, $rRail, 0.0, 90.0)
        $d.AddLine($rx1, 62.0 - $rRail, $rx1, 45.0 + $rRail); $d.AddArc($rx1 - $rRail, 45.0 + $rRail, $rRail, 270.0, 360.0)
        $d.AddLine($rx1 - $rRail, 45.0, $tx1, 45.0); $d.AddLine($tx1, 45.0, $tx1, 38.0)
    }
    $d.AddLine(79.5, 38.0, 125.5, 38.0)
    # Remaining 100.0 x 52.0 R3.0 Window Perimeter
    $d.AddLine(127.5, 38.0, 149.5, 38.0); $d.AddArc(149.5, 41.0, 3.0, 270.0, 360.0)
    $d.AddLine(152.5, 41.0, 152.5, 87.0); $d.AddArc(149.5, 87.0, 3.0, 0.0, 90.0)
    $d.AddLine(149.5, 90.0, 55.5, 90.0);  $d.AddArc(55.5,  87.0, 3.0, 90.0, 180.0)
    $d.AddLine(52.5,  87.0, 52.5, 41.0);  $d.AddArc(55.5,  41.0, 3.0, 180.0, 270.0)
    # 8x Ø2.5 mm M3 Tap Drill Holes inside the 4x Alu Rails (36.0 mm C-C, 5.5 mm from outer edge)
    foreach ($pt in @(@(60.5, 50.5), @(96.5, 50.5), @(60.5, 71.5), @(96.5, 71.5), @(108.5, 50.5), @(144.5, 50.5), @(108.5, 71.5), @(144.5, 71.5))) {
        $d.AddCircle($pt[0], $pt[1], 2.5)
    }
    # 4x Ø3.2 mm (M3) Top Window Clamp Clearance Holes on Roof (6.0 mm outside 100x52 opening)
    foreach ($pt in @(@(46.5, 46.0), @(46.5, 82.0), @(158.5, 46.0), @(158.5, 82.0))) {
        $d.AddCircle($pt[0], $pt[1], 3.2)
    }
    # 4x Ø3.4 mm (M3) Inverted Heatsink Mount Holes
    foreach ($pt in @(@(60.5, 121.0), @(144.5, 121.0), @(60.5, 150.0), @(144.5, 150.0))) {
        $d.AddCircle($pt[0], $pt[1], 3.4)
    }
    # 4x Ø2.5 mm (M3 x 0.5 Tap) Reversible Grub-Screw Thermal Relief Holes above 4x Amp Chips
    foreach ($pt in @(@(72.9, 121.0), @(102.4, 121.0), @(131.9, 121.0), @(168.0, 78.5))) {
        $d.AddCircle($pt[0], $pt[1], 2.5)
    }
    $d.SetOrigin(0, 0)
}

function Draw-Rev9AluBottomFloorInner([Rev9DxfWriter]$d, [double]$ox, [double]$oy) {
    Draw-Rev9AluBase $d $ox $oy
    # 4x Plumb M3 Tier Standoff Holes (141 x 106 mm C-C)
    foreach ($pt in @(@(32.0, 38.0), @(173.0, 38.0), @(32.0, 144.0), @(173.0, 144.0))) {
        $d.AddCircle($pt[0], $pt[1], 3.2)
    }
    # 4x Dedicated Ø4.2 mm M4 Cabinet Foot Holes
    foreach ($pt in @(@(36.0, 16.0), @(169.0, 16.0), @(36.0, 164.0), @(169.0, 164.0))) {
        $d.AddCircle($pt[0], $pt[1], 4.2)
    }
    $d.SetOrigin(0, 0)
}

# --- SINGLE-PIECE SOLID FULL-HEIGHT WALLS (H = 106.0 mm: 100.0 body + 2x 3.0 mm tenons) ---
function Draw-Rev9FullWallOutline([Rev9DxfWriter]$d, [double]$ox, [double]$oy, [double]$w, [double]$t1, [double]$t2) {
    $d.SetOrigin($ox, $oy)
    [double]$t1a = $t1 - 8.0; [double]$t1b = $t1 + 8.0
    [double]$t2a = $t2 - 8.0; [double]$t2b = $t2 + 8.0
    [double]$rt = 0.8   # tenon tip radius
    [double]$rr = 0.5   # reverse-radius neck undercut at tenon roots
    [double]$rc = 1.0   # outer corner radius

    # Bottom edge w/ R1.0 outer corners, R0.5 reverse-radius root reliefs & R0.8 tenon tips
    $d.AddLine($rc, 3.0, $t1a, 3.0)
    foreach ($t in @(@($t1a, $t1b), @($t2a, $t2b))) {
        [double]$ta = $t[0]; [double]$tb = $t[1]
        $d.AddArc($ta, 3.0 - $rr, $rr, 270.0, 90.0)
        $d.AddLine($ta, 3.0 - 2.0 * $rr, $ta, $rt)
        $d.AddArc($ta + $rt, $rt, $rt, 180.0, 270.0)
        $d.AddLine($ta + $rt, 0.0, $tb - $rt, 0.0)
        $d.AddArc($tb - $rt, $rt, $rt, 270.0, 360.0)
        $d.AddLine($tb, $rt, $tb, 3.0 - 2.0 * $rr)
        $d.AddArc($tb, 3.0 - $rr, $rr, 90.0, 270.0)
    }
    $d.AddLine($t1b, 3.0, $t2a, 3.0)
    $d.AddLine($t2b, 3.0, $w - $rc, 3.0)
    $d.AddArc($w - $rc, 3.0 + $rc, $rc, 270.0, 360.0)

    # Right edge
    $d.AddLine($w, 3.0 + $rc, $w, 103.0 - $rc)
    $d.AddArc($w - $rc, 103.0 - $rc, $rc, 0.0, 90.0)

    # Top edge w/ R1.0 outer corners, R0.5 reverse-radius root reliefs & R0.8 tenon tips
    $d.AddLine($w - $rc, 103.0, $t2b, 103.0)
    foreach ($t in @(@($t2a, $t2b), @($t1a, $t1b))) {
        [double]$ta = $t[0]; [double]$tb = $t[1]
        $d.AddArc($tb, 103.0 + $rr, $rr, 90.0, 270.0)
        $d.AddLine($tb, 103.0 + 2.0 * $rr, $tb, 106.0 - $rt)
        $d.AddArc($tb - $rt, 106.0 - $rt, $rt, 0.0, 90.0)
        $d.AddLine($tb - $rt, 106.0, $ta + $rt, 106.0)
        $d.AddArc($ta + $rt, 106.0 - $rt, $rt, 90.0, 180.0)
        $d.AddLine($ta, 106.0 - $rt, $ta, 103.0 + 2.0 * $rr)
        $d.AddArc($ta, 103.0 + $rr, $rr, 270.0, 90.0)
    }
    $d.AddLine($t2a, 103.0, $t1b, 103.0)
    $d.AddLine($t1a, 103.0, $rc, 103.0)
    $d.AddArc($rc, 103.0 - $rc, $rc, 90.0, 180.0)

    # Left edge
    $d.AddLine(0.0, 103.0 - $rc, 0.0, 3.0 + $rc)
    $d.AddArc($rc, 3.0 + $rc, $rc, 180.0, 270.0)
    $d.SetOrigin(0, 0)
}

function Draw-Rev9FrontWallInner([Rev9DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    # Closed 4.3" LCD Cutout (112.0 x 74.8 mm, R1.5 corners @ y=15.6..90.4 -> 12.6 mm continuous top & bottom acrylic)
    $d.AddRoundRect(12.8, 15.6, 112.0, 74.8, 1.5)
    # HW-040 Rotary Encoder @ (143.8, 53.0) -> X_box = 162.0
    $d.AddCircle(143.8, 53.0, 7.2)
    $d.SetOrigin(0, 0)
}

function Draw-Rev9RearWallInner([Rev9DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    # Bottom Power & Service I/O row @ y=39.0 (+12.25 mm above Tier 13 Z=16 & +6.25 mm below Tier 12 Z=56)
    $d.AddCircle(33.8, 39.0, 20.2)                # GX20 2-Pin / 4-Pin
    $d.AddRoundRect(65.8, 28.25, 28.5, 21.5, 0.5) # KCD4 24V DC Master Switch (Z=28.25..49.75, R0.5 corner relief)
    $d.AddCircle(119.8, 39.0, 6.2)                # PJ392A-1 3.5mm AUX
    $d.AddSlot(145.8, 39.0, 10.0, 4.0)            # USB-C Console slot
    $d.AddCircle(139.8, 39.0, 2.7)
    $d.AddCircle(151.8, 39.0, 2.7)
    # Row 2 Speaker Binding Posts (6x Ø8.0 @ y=65.0, 19.0 mm dual-banana pitch -> +6 mm above Tier 12 Z=59)
    foreach ($px in @(34.8, 74.8, 114.8)) {
        $d.AddCircle($px, 65.0, 8.0); $d.AddCircle($px + 19.0, 65.0, 8.0)
    }
    # Row 1 Speaker Binding Posts (8x Ø8.0 @ y=87.0, 19.0 mm dual-banana pitch -> 16 mm below Roof)
    foreach ($px in @(19.3, 56.3, 93.3, 130.3)) {
        $d.AddCircle($px, 87.0, 8.0); $d.AddCircle($px + 19.0, 87.0, 8.0)
    }
    $d.SetOrigin(0, 0)
}

function Draw-LcdClampBarInner([Rev9DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.AddCircle(25.5, 9.0, 4.3); $d.AddCircle(100.5, 9.0, 4.3)
    $d.SetOrigin(0, 0)
}

function Draw-InternalTopTierInner([Rev9DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    foreach ($pt in @(@(7.0, 7.0), @(148.0, 7.0), @(7.0, 113.0), @(148.0, 113.0))) { $d.AddCircle($pt[0], $pt[1], 3.2) }
    $d.AddCircle(56.0, 58.0, 10.0); $d.AddCircle(88.0, 58.0, 10.0)
    $d.AddCircle(56.0, 36.0, 12.0); $d.AddCircle(88.0, 36.0, 12.0)
    foreach ($sx in @(38.65, 57.15, 68.15, 86.65, 97.65, 116.15)) { $d.AddSlot($sx, 90.0, 3.5, 7.0) }
    foreach ($pt in @(@(108.0, 61.5), @(146.0, 61.5), @(108.0, 33.5), @(146.0, 33.5))) { $d.AddSlot($pt[0], $pt[1], 8.0, 3.5) }
    $d.AddRoundRect(39.75, 76.0, 75.5, 2.0, 0.3)
    foreach ($pt in @(@(16.0, 70.0), @(31.0, 70.0), @(16.0, 28.0), @(31.0, 28.0))) { $d.AddSlot($pt[0], $pt[1], 3.5, 2.0) }
    $d.AddSlot(23.0, 94.5, 16.0, 7.0); $d.AddSlot(134.0, 94.5, 16.0, 7.0)
    $d.SetOrigin(0, 0)
}

function Draw-InternalBottomTierOutline([Rev9DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    # 6x R3.0 outer corners + 2x R2.0 inner concave rear relief steps
    $d.AddLine(3.0, 0.0, 162.0, 0.0);     $d.AddArc(162.0, 3.0,   3.0, 270.0, 360.0)
    $d.AddLine(165.0, 3.0, 165.0, 118.5); $d.AddArc(162.0, 118.5, 3.0, 0.0,   90.0)
    $d.AddLine(162.0, 121.5, 159.5, 121.5); $d.AddArc(159.5, 123.5, 2.0, 180.0, 270.0)
    $d.AddLine(157.5, 123.5, 157.5, 137.0); $d.AddArc(154.5, 137.0, 3.0, 0.0,   90.0)
    $d.AddLine(154.5, 140.0, 10.5, 140.0);  $d.AddArc(10.5,  137.0, 3.0, 90.0,  180.0)
    $d.AddLine(7.5, 137.0, 7.5, 123.5);     $d.AddArc(5.5,   123.5, 2.0, 270.0, 360.0)
    $d.AddLine(5.5, 121.5, 3.0, 121.5);     $d.AddArc(3.0,   118.5, 3.0, 90.0,  180.0)
    $d.AddLine(0.0, 118.5, 0.0, 3.0);       $d.AddArc(3.0,   3.0,   3.0, 180.0, 270.0)
    $d.SetOrigin(0, 0)
}

function Draw-InternalBottomTierInner([Rev9DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    foreach ($pt in @(@(12.0, 7.0), @(153.0, 7.0), @(12.0, 113.0), @(153.0, 113.0))) { $d.AddCircle($pt[0], $pt[1], 3.2) }
    foreach ($pt in @(@(28.0, 98.0), @(120.0, 98.0), @(28.0, 61.0), @(120.0, 61.0))) { $d.AddSlot($pt[0], $pt[1], 8.0, 3.5) }
    $d.AddSlot(145.5, 92.0, 3.5, 8.0); $d.AddSlot(145.5, 46.0, 3.5, 8.0)
    $d.AddSlot(28.0, 124.0, 6.0, 3.5); $d.AddSlot(60.0, 124.0, 6.0, 3.5); $d.AddSlot(76.0, 124.0, 6.0, 3.5); $d.AddSlot(103.0, 124.0, 6.0, 3.5)
    foreach ($pt in @(@(26.0, 18.0), @(69.0, 18.0), @(86.0, 20.0), @(128.0, 20.0))) { $d.AddSlot($pt[0], $pt[1], 6.0, 3.5) }
    $d.SetOrigin(0, 0)
}

# ============================================================================
# JOB 1: SINGLE ALL-ACRYLIC 3 mm SHEET (407.2 x 364.0 mm, Zero-Tab 4 mm Scrap Frame)
# ============================================================================
function Draw-Rev9AllAcrylicSheet([Rev9DxfWriter]$d) {
    $d.SetOrigin(0, 0)
    $d.AddRoundRect(0.0, 0.0, 407.2, 364.0, 3.0)

    # Row 1 (Y=4..110): 03 Front (4..172.6) + 04 Rear (174.6..343.2) + 2x Backup Acrylic Rails (46x17, R1.5, Ø2.5 M3 tap)
    Draw-Rev9FullWallOutline $d 4.0   4.0 168.6 42.3 126.3
    Draw-Rev9FrontWallInner  $d 4.0   4.0
    Draw-Rev9FullWallOutline $d 174.6 4.0 168.6 42.3 126.3
    Draw-Rev9RearWallInner   $d 174.6 4.0
    $d.SetOrigin(0, 0)
    for ($c = 0; $c -lt 2; $c++) {
        [double]$ry = 14.0 + $c * 22.0
        $d.AddRoundRect(350.0, $ry, 46.0, 17.0, 1.5)
        $d.AddCircle(355.0, $ry + 5.5, 2.5)
        $d.AddCircle(391.0, $ry + 5.5, 2.5)
    }

    # Row 2 (Y=112..218): 05 Left Solid (4..147.6) + 06 Right Solid (149.6..293.2) + 10A Flush (295.2..394.7) + 8 Pads (R1.0)
    Draw-Rev9FullWallOutline $d 4.0   112.0 143.6 35.8 107.8
    Draw-Rev9FullWallOutline $d 149.6 112.0 143.6 35.8 107.8
    $d.SetOrigin(0, 0)
    $d.AddRoundRect(295.2, 112.0, 99.5, 51.5, 2.75)
    for ($r = 0; $r -lt 2; $r++) {
        for ($col = 0; $col -lt 4; $col++) {
            $d.AddRoundRect(296.0 + $col * 12.0, 176.0 + $r * 18.0, 7.0, 14.0, 1.0)
        }
    }

    # Row 3 (Y=220..360): 13 Bottom Tier (4..169) + 12 Top Tier (171..326, 220..340) + 10B Clamp (171..297, 342..360, R2.0)
    Draw-InternalBottomTierOutline $d 4.0 220.0
    Draw-InternalBottomTierInner   $d 4.0 220.0
    $d.SetOrigin(0, 0)
    $d.AddRoundRect(171.0, 220.0, 155.0, 120.0, 3.0)
    Draw-InternalTopTierInner $d 171.0 220.0
    $d.SetOrigin(0, 0)
    $d.AddRoundRect(171.0, 342.0, 126.0, 18.0, 2.0)
    Draw-LcdClampBarInner $d 171.0 342.0
}

# ============================================================================
# JOB 2: 3 mm ALUMINUM SHEET (205.0 x 362.0 mm, Zero-Tab / 1-Tab Combined Contour)
# ============================================================================
function Draw-Rev9AluminumSheet([Rev9DxfWriter]$d) {
    $d.SetOrigin(0, 0)
    $d.AddLine(15.0,  0.0,   190.0, 0.0);   $d.AddArc(190.0, 15.0,  15.0, 270.0, 360.0)
    $d.AddLine(205.0, 15.0,  205.0, 165.0); $d.AddArc(190.0, 165.0, 15.0, 0.0,   90.0)
    $d.AddLine(190.0, 180.0, 189.0, 180.0); $d.AddLine(189.0, 180.0, 189.0, 182.0); $d.AddLine(189.0, 182.0, 190.0, 182.0)
    $d.AddArc(190.0,  197.0, 15.0, 270.0, 360.0); $d.AddLine(205.0, 197.0, 205.0, 347.0); $d.AddArc(190.0, 347.0, 15.0, 0.0, 90.0)
    $d.AddLine(190.0, 362.0, 15.0,  362.0); $d.AddArc(15.0,  347.0, 15.0, 90.0,  180.0)
    $d.AddLine(0.0,   347.0, 0.0,   197.0); $d.AddArc(15.0,  197.0, 15.0, 180.0, 270.0)
    $d.AddLine(15.0,  182.0, 16.0,  182.0); $d.AddLine(16.0,  182.0, 16.0,  180.0); $d.AddLine(16.0,  180.0, 15.0,  180.0)
    $d.AddArc(15.0,   165.0, 15.0, 90.0,  180.0); $d.AddLine(0.0,   165.0, 0.0,   15.0); $d.AddArc(15.0,  15.0,  15.0, 180.0, 270.0)
    $d.AddRoundRect(18.5, 180.0, 168.0, 2.0, 0.5)
    Draw-Rev9AluTopRoofInner     $d 0.0 0.0
    Draw-Rev9AluBottomFloorInner $d 0.0 182.0
}

$summary = @()
function Export-Rev9Dxf([string]$name, [scriptblock]$drawBlock) {
    $d = [Rev9DxfWriter]::new()
    & $drawBlock $d
    $full = Join-Path $OutDir $name
    $d.Save($full)
    $script:summary += [PSCustomObject]@{ File = $name; Entities = $d.entityCount; Bytes = (Get-Item $full).Length }
}

Export-Rev9Dxf "REV9_01_ALL_ACRYLIC_3mm_407x364mm.dxf"  { param($d) Draw-Rev9AllAcrylicSheet $d }
Export-Rev9Dxf "REV9_02_ALUMINUM_3mm_205x362mm.dxf"     { param($d) Draw-Rev9AluminumSheet   $d }

Export-Rev9Dxf "01_ALU_TOP_ROOF_205x180x3mm.dxf"        { param($d) $d.AddRoundRect(0, 0, 205.0, 180.0, 15.0); Draw-Rev9AluTopRoofInner $d 0 0 }
Export-Rev9Dxf "02_ALU_BOTTOM_FLOOR_205x180x3mm.dxf"    { param($d) $d.AddRoundRect(0, 0, 205.0, 180.0, 15.0); Draw-Rev9AluBottomFloorInner $d 0 0 }
Export-Rev9Dxf "03_FRONT_WALL_169x106x3mm.dxf"          { param($d) Draw-Rev9FullWallOutline $d 0 0 168.6 42.3 126.3; Draw-Rev9FrontWallInner $d 0 0 }
Export-Rev9Dxf "04_REAR_WALL_169x106x3mm.dxf"           { param($d) Draw-Rev9FullWallOutline $d 0 0 168.6 42.3 126.3; Draw-Rev9RearWallInner $d 0 0 }
Export-Rev9Dxf "05_LEFT_WALL_SOLID_144x106x3mm.dxf"     { param($d) Draw-Rev9FullWallOutline $d 0 0 143.6 35.8 107.8 }
Export-Rev9Dxf "06_RIGHT_WALL_SOLID_144x106x3mm.dxf"    { param($d) Draw-Rev9FullWallOutline $d 0 0 143.6 35.8 107.8 }
Export-Rev9Dxf "10_TOP_WINDOW_AND_LCD_CLAMP_3mm.dxf"    { param($d) $d.AddRoundRect(0, 0, 99.5, 51.5, 2.75); $d.SetOrigin(115.0, 0.0); $d.AddRoundRect(0, 0, 126.0, 18.0, 2.0); Draw-LcdClampBarInner $d 115.0 0.0 }
Export-Rev9Dxf "12_INTERNAL_TOP_TIER_155x120x3mm.dxf"   { param($d) $d.AddRoundRect(0, 0, 155.0, 120.0, 3.0); Draw-InternalTopTierInner $d 0 0 }
Export-Rev9Dxf "13_INTERNAL_BOTTOM_TIER_165x140x3mm.dxf"{ param($d) Draw-InternalBottomTierOutline $d 0 0; Draw-InternalBottomTierInner $d 0 0 }

Write-Host "`n=== REV 9.0 COMPACT 3-JOB DXF TOPOLOGICAL AUDIT ==="
$allPass = $true; $auditRows = @()
foreach ($item in $summary) {
    $path = Join-Path $OutDir $item.File
    $lines = [System.IO.File]::ReadAllLines($path)
    $deg = @{}; $segSet = @{}; $dups = 0; $textCount = 0; $cutLen = 0.0
    $layers = New-Object System.Collections.Generic.HashSet[string]
    $minX = 1e9; $minY = 1e9; $maxX = -1e9; $maxY = -1e9
    function Add-Deg9($x, $y) {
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
                    Add-Deg9 $x1 $y1; Add-Deg9 $x2 $y2
                    $cutLen += [Math]::Sqrt([Math]::Pow($x2 - $x1, 2) + [Math]::Pow($y2 - $y1, 2))
                    $k1 = ("{0:F2},{1:F2}" -f $x1, $y1); $k2 = ("{0:F2},{1:F2}" -f $x2, $y2)
                    $ek = if ($k1 -lt $k2) { "$k1|$k2" } else { "$k2|$k1" }
                    if ($segSet.ContainsKey($ek)) { $dups++ } else { $segSet[$ek] = 1 }
                } elseif ($etype -eq "ARC") {
                    $cx = [double]$p["10"]; $cy = [double]$p["20"]; $r = [double]$p["40"]
                    $a1 = [double]$p["50"] * [Math]::PI / 180.0; $a2 = [double]$p["51"] * [Math]::PI / 180.0
                    $x1 = $cx + $r * [Math]::Cos($a1); $y1 = $cy + $r * [Math]::Sin($a1)
                    $x2 = $cx + $r * [Math]::Cos($a2); $y2 = $cy + $r * [Math]::Sin($a2)
                    Add-Deg9 $x1 $y1; Add-Deg9 $x2 $y2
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
    $ok = ($dups -eq 0 -and $nonDeg2 -eq 0 -and $textCount -eq 0 -and $layerList -eq "0")
    if (-not $ok) { $allPass = $false }
    $auditRows += [PSCustomObject]@{
        File    = $item.File
        Status  = if ($ok) { "PASS" } else { "FAIL" }
        Dups    = $dups
        NonDeg2 = $nonDeg2
        SizeMm  = ("{0:F1}x{1:F1}" -f ($maxX - $minX), ($maxY - $minY))
        CutM    = [Math]::Round($cutLen / 1000.0, 2)
    }
}
$auditRows | Format-Table -AutoSize
if (-not $allPass) { throw "REV 9.0 DXF AUDIT FAILED!" }
Write-Host "ALL 11 REV 9.0 DXF FILES PASSED 100%."
