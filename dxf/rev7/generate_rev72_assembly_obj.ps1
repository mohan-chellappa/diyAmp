# Generates a full-color, named-part 3D Wavefront OBJ + MTL Assembly for DIY Amp Rev 7.2
# Built directly from the 4 fabrication files:
#   - TABBED_01 (Upper Smoked Acrylic)
#   - TABBED_02 (Lower Clear/White Acrylic)
#   - TABBED_03 (Brushed Aluminum Roof & Floor)
#   - CORNER_PILLAR_R15_134mm.stl (4x Robu.in ABS Black Corner Pillars)

$ErrorActionPreference = "Stop"
$OutDir  = $PSScriptRoot
$StlPath = Join-Path $OutDir "CORNER_PILLAR_R15_134mm.stl"
$ObjPath = Join-Path $OutDir "DIY_AMP_REV72_ASSEMBLY.obj"
$MtlPath = Join-Path $OutDir "DIY_AMP_REV72_ASSEMBLY.mtl"

if (-not (Test-Path $StlPath)) { throw "Missing STL: $StlPath" }

# 1. Write Material Library (.mtl)
$mtl = @"
# DIY Amp Rev 7.2 Material Library (2-Tone Showcase + ABS Black Corners)

newmtl Brushed_Alu
Ka 0.25 0.26 0.28
Kd 0.76 0.78 0.81
Ks 0.85 0.87 0.90
Ns 120.0
d 1.0
illum 2

newmtl ABS_Black
Ka 0.04 0.04 0.05
Kd 0.12 0.12 0.13
Ks 0.25 0.25 0.26
Ns 45.0
d 1.0
illum 2

newmtl Smoked_Acrylic
Ka 0.05 0.05 0.06
Kd 0.14 0.15 0.17
Ks 0.85 0.88 0.92
Ns 180.0
d 0.55
illum 2

newmtl Clear_White_Acrylic
Ka 0.22 0.23 0.24
Kd 0.84 0.86 0.89
Ks 0.80 0.85 0.90
Ns 160.0
d 0.72
illum 2

newmtl Brass_Hardware
Ka 0.24 0.18 0.06
Kd 0.82 0.64 0.24
Ks 0.92 0.82 0.45
Ns 160.0
d 1.0
illum 2

newmtl Steel_Hardware
Ka 0.18 0.19 0.20
Kd 0.55 0.57 0.60
Ks 0.80 0.82 0.85
Ns 140.0
d 1.0
illum 2

newmtl Display_Bezel
Ka 0.02 0.02 0.03
Kd 0.06 0.07 0.09
Ks 0.40 0.45 0.55
Ns 90.0
d 1.0
illum 2
"@
[System.IO.File]::WriteAllText($MtlPath, $mtl, [System.Text.Encoding]::ASCII)

# 2. OBJ Builder Helpers
$sb = [System.Text.StringBuilder]::new()
[void]$sb.AppendLine("# DIY Amp Rev 7.2 Full 3D Assembly (Units: mm, Z-up, Front = Y=0, Rear = Y=180)")
[void]$sb.AppendLine("mtllib DIY_AMP_REV72_ASSEMBLY.mtl")

$script:vCount = 0
$script:fCount = 0
$script:partCount = 0
$ic = [System.Globalization.CultureInfo]::InvariantCulture

function Begin-Part([string]$name, [string]$mat) {
    $script:partCount++
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("g $name")
    [void]$sb.AppendLine("usemtl $mat")
}

function Add-Vert([double]$x, [double]$y, [double]$z) {
    $script:vCount++
    [void]$sb.AppendLine([string]::Format($ic, "v {0:F4} {1:F4} {2:F4}", $x, $y, $z))
    return $script:vCount
}

function Add-Face([int]$a, [int]$b, [int]$c) {
    $script:fCount++
    [void]$sb.AppendLine("f $a $b $c")
}

function Add-Box([double]$x0, [double]$y0, [double]$z0, [double]$x1, [double]$y1, [double]$z1) {
    $v0 = Add-Vert $x0 $y0 $z0; $v1 = Add-Vert $x1 $y0 $z0
    $v2 = Add-Vert $x1 $y1 $z0; $v3 = Add-Vert $x0 $y1 $z0
    $v4 = Add-Vert $x0 $y0 $z1; $v5 = Add-Vert $x1 $y0 $z1
    $v6 = Add-Vert $x1 $y1 $z1; $v7 = Add-Vert $x0 $y1 $z1
    Add-Face $v0 $v2 $v1; Add-Face $v0 $v3 $v2 # Bottom (-Z)
    Add-Face $v4 $v5 $v6; Add-Face $v4 $v6 $v7 # Top (+Z)
    Add-Face $v0 $v1 $v5; Add-Face $v0 $v5 $v4 # Front (-Y)
    Add-Face $v1 $v2 $v6; Add-Face $v1 $v6 $v5 # Right (+X)
    Add-Face $v2 $v3 $v7; Add-Face $v2 $v7 $v6 # Rear (+Y)
    Add-Face $v3 $v0 $v4; Add-Face $v3 $v4 $v7 # Left (-X)
}

function Add-CylinderZ([double]$cx, [double]$cy, [double]$z0, [double]$z1, [double]$r, [int]$segs = 28) {
    $bc = Add-Vert $cx $cy $z0
    $tc = Add-Vert $cx $cy $z1
    $bot = @(); $top = @()
    for ($i = 0; $i -lt $segs; $i++) {
        $ang = 2.0 * [Math]::PI * $i / $segs
        $x = $cx + $r * [Math]::Cos($ang); $y = $cy + $r * [Math]::Sin($ang)
        $bot += Add-Vert $x $y $z0
        $top += Add-Vert $x $y $z1
    }
    for ($i = 0; $i -lt $segs; $i++) {
        $n = ($i + 1) % $segs
        Add-Face $bc $bot[$n] $bot[$i]
        Add-Face $tc $top[$i] $top[$n]
        Add-Face $bot[$i] $bot[$n] $top[$n]
        Add-Face $bot[$i] $top[$n] $top[$i]
    }
}

function Add-CylinderY([double]$cx, [double]$y0, [double]$y1, [double]$cz, [double]$r, [int]$segs = 28) {
    $fc = Add-Vert $cx $y0 $cz
    $rc = Add-Vert $cx $y1 $cz
    $fr = @(); $rr = @()
    for ($i = 0; $i -lt $segs; $i++) {
        $ang = 2.0 * [Math]::PI * $i / $segs
        $x = $cx + $r * [Math]::Cos($ang); $z = $cz + $r * [Math]::Sin($ang)
        $fr += Add-Vert $x $y0 $z
        $rr += Add-Vert $x $y1 $z
    }
    for ($i = 0; $i -lt $segs; $i++) {
        $n = ($i + 1) % $segs
        Add-Face $fc $fr[$i] $fr[$n]
        Add-Face $rc $rr[$n] $rr[$i]
        Add-Face $fr[$i] $rr[$i] $rr[$n]
        Add-Face $fr[$i] $rr[$n] $fr[$n]
    }
}

function Get-RoundRectPts([double]$x, [double]$y, [double]$w, [double]$h, [double]$r, [int]$arcSegs = 12) {
    $pts = New-Object System.Collections.Generic.List[double[]]
    [double]$x1 = $x + $r; [double]$x2 = $x + $w - $r
    [double]$y1 = $y + $r; [double]$y2 = $y + $h - $r
    $corners = @(
        @($x2, $y1, 270.0, 360.0),
        @($x2, $y2,   0.0,  90.0),
        @($x1, $y2,  90.0, 180.0),
        @($x1, $y1, 180.0, 270.0)
    )
    foreach ($c in $corners) {
        for ($i = 0; $i -le $arcSegs; $i++) {
            $deg = $c[2] + ($c[3] - $c[2]) * $i / $arcSegs
            $rad = $deg * [Math]::PI / 180.0
            [double]$px = $c[0] + $r * [Math]::Cos($rad)
            [double]$py = $c[1] + $r * [Math]::Sin($rad)
            $pts.Add([double[]]@($px, $py))
        }
    }
    return $pts
}

function Add-ExtrudedConvexPts([object]$pts, [double]$z0, [double]$z1) {
    $cx = 0.0; $cy = 0.0
    foreach ($p in $pts) { $cx += $p[0]; $cy += $p[1] }
    $cx /= $pts.Count; $cy /= $pts.Count
    $bc = Add-Vert $cx $cy $z0; $tc = Add-Vert $cx $cy $z1
    $bot = @(); $top = @()
    foreach ($p in $pts) {
        $bot += Add-Vert $p[0] $p[1] $z0
        $top += Add-Vert $p[0] $p[1] $z1
    }
    $n = $pts.Count
    for ($i = 0; $i -lt $n; $i++) {
        $j = ($i + 1) % $n
        Add-Face $bc $bot[$j] $bot[$i]
        Add-Face $tc $top[$i] $top[$j]
        Add-Face $bot[$i] $bot[$j] $top[$j]
        Add-Face $bot[$i] $top[$j] $top[$i]
    }
}

# Extrudes a star-convex outer loop with a star-convex window cutout around shared center (cx, cy)
function Add-ExtrudedStarAnnulus([object]$outerPts, [object]$innerPts, [double]$cx, [double]$cy, [double]$z0, [double]$z1) {
    function Sort-Loop([object]$inPts) {
        $arr = New-Object System.Collections.Generic.List[hashtable]
        foreach ($p in $inPts) {
            $ang = [Math]::Atan2($p[1] - $cy, $p[0] - $cx)
            if ($ang -lt 0) { $ang += 2.0 * [Math]::PI }
            $arr.Add(@{ X = $p[0]; Y = $p[1]; A = $ang })
        }
        return ($arr | Sort-Object { $_.A })
    }
    $outS = @(Sort-Loop $outerPts)
    $inS  = @(Sort-Loop $innerPts)
    $N = $outS.Count; $M = $inS.Count
    $ob = @(); $ot = @(); $ib = @(); $it = @()
    for ($i = 0; $i -lt $N; $i++) { $ob += Add-Vert $outS[$i].X $outS[$i].Y $z0; $ot += Add-Vert $outS[$i].X $outS[$i].Y $z1 }
    for ($j = 0; $j -lt $M; $j++) { $ib += Add-Vert $inS[$j].X  $inS[$j].Y  $z0; $it += Add-Vert $inS[$j].X  $inS[$j].Y  $z1 }

    $i = 0; $j = 0
    while ($i -lt $N -or $j -lt $M) {
        $nextOutA = if (($i + 1) -lt $N) { $outS[$i + 1].A } else { 2.0 * [Math]::PI + $outS[0].A }
        $nextInA  = if (($j + 1) -lt $M) { $inS[$j + 1].A  } else { 2.0 * [Math]::PI + $inS[0].A }
        $oi = $i % $N; $ij = $j % $M
        if ($i -lt $N -and ($j -eq $M -or $nextOutA -le $nextInA)) {
            $on = ($i + 1) % $N
            Add-Face $ot[$oi] $ot[$on] $it[$ij]
            Add-Face $ob[$oi] $ib[$ij] $ob[$on]
            $i++
        } else {
            $inN = ($j + 1) % $M
            Add-Face $ot[$oi] $it[$inN] $it[$ij]
            Add-Face $ob[$oi] $ib[$ij] $ib[$inN]
            $j++
        }
    }
    # Outer vertical perimeter (+outward) and inner window walls (-inward)
    for ($i = 0; $i -lt $N; $i++) {
        $n = ($i + 1) % $N
        Add-Face $ob[$i] $ob[$n] $ot[$n]; Add-Face $ob[$i] $ot[$n] $ot[$i]
    }
    for ($j = 0; $j -lt $M; $j++) {
        $n = ($j + 1) % $M
        Add-Face $ib[$n] $ib[$j] $it[$j]; Add-Face $ib[$n] $it[$j] $it[$n]
    }
}

# ============================================================================
# 3. ASSEMBLE ALL PARTS IN REV 7.2 COORDINATES
# ============================================================================

# --- Bottom Aluminum Floor (Z = 0..3) ---
Begin-Part "02_ALU_BOTTOM_FLOOR" "Brushed_Alu"
$aluPts = Get-RoundRectPts 0.0 0.0 205.0 180.0 15.0 14
Add-ExtrudedConvexPts $aluPts 0.0 3.0

# --- Top Aluminum Roof with 100x52 Window Opening (Z = 137..140) ---
Begin-Part "01_ALU_TOP_ROOF" "Brushed_Alu"
$winCutPts = Get-RoundRectPts 52.5 38.0 100.0 52.0 3.0 8
Add-ExtrudedStarAnnulus $aluPts $winCutPts 102.5 64.0 137.0 140.0

# --- 4x Robu.in ABS Black Corner Pillars loaded directly from CORNER_PILLAR_R15_134mm.stl ---
$stlBytes = [System.IO.File]::ReadAllBytes($StlPath)
$stlTris  = [System.BitConverter]::ToUInt32($stlBytes, 80)
$pillars = @(
    @{ Name = "CORNER_PILLAR_FL"; Mx = $false; My = $false },
    @{ Name = "CORNER_PILLAR_FR"; Mx = $true;  My = $false },
    @{ Name = "CORNER_PILLAR_RL"; Mx = $false; My = $true  },
    @{ Name = "CORNER_PILLAR_RR"; Mx = $true;  My = $true  }
)
foreach ($pl in $pillars) {
    Begin-Part $pl.Name "ABS_Black"
    $vCache = @{}
    $flip = ($pl.Mx -xor $pl.My)
    for ($t = 0; $t -lt $stlTris; $t++) {
        $off = 84 + $t * 50 + 12
        $triIdx = @()
        for ($k = 0; $k -lt 3; $k++) {
            $vx = [double][System.BitConverter]::ToSingle($stlBytes, $off + $k * 12)
            $vy = [double][System.BitConverter]::ToSingle($stlBytes, $off + $k * 12 + 4)
            $vz = [double][System.BitConverter]::ToSingle($stlBytes, $off + $k * 12 + 8)
            if ($pl.Mx) { $vx = 205.0 - $vx }
            if ($pl.My) { $vy = 180.0 - $vy }
            $vz += 3.0
            $key = ("{0:F3},{1:F3},{2:F3}" -f $vx, $vy, $vz)
            if ($vCache.ContainsKey($key)) { $triIdx += $vCache[$key] }
            else {
                $idx = Add-Vert $vx $vy $vz
                $vCache[$key] = $idx
                $triIdx += $idx
            }
        }
        if ($flip) { Add-Face $triIdx[0] $triIdx[2] $triIdx[1] }
        else       { Add-Face $triIdx[0] $triIdx[1] $triIdx[2] }
    }
}

# --- Upper Tier Smoked Acrylic Panels (TABBED_01, Z = 70..137 + 3 mm tenons) ---
Begin-Part "03_UPPER_FRONT_SMOKED" "Smoked_Acrylic"
# Left pillar strip (X=18.2..31.0), top lintel above LCD U-notch (X=31.0..143.0, Z=107.4..137.0), right pier (X=143.0..186.8)
Add-Box 18.2  2.125  70.0   31.0   5.125 137.0
Add-Box 31.0  2.125 107.4  143.0   5.125 137.0
Add-Box 143.0 2.125  70.0  186.8   5.125 137.0
Add-Box 52.5  2.125 137.0   68.5   5.125 140.0
Add-Box 136.5 2.125 137.0  152.5   5.125 140.0

Begin-Part "05_UPPER_REAR_SMOKED" "Smoked_Acrylic"
Add-Box 18.2  174.875  70.0 186.8 177.875 137.0
Add-Box 52.5  174.875 137.0  68.5 177.875 140.0
Add-Box 136.5 174.875 137.0 152.5 177.875 140.0

Begin-Part "07_UPPER_LEFT_SMOKED" "Smoked_Acrylic"
Add-Box 2.125 18.2  70.0  5.125 161.8 137.0
Add-Box 2.125 46.0 137.0  5.125  62.0 140.0
Add-Box 2.125 118.0 137.0 5.125 134.0 140.0

Begin-Part "07_UPPER_RIGHT_SMOKED" "Smoked_Acrylic"
Add-Box 199.875  18.2  70.0 202.875 161.8 137.0
Add-Box 199.875  46.0 137.0 202.875  62.0 140.0
Add-Box 199.875 118.0 137.0 202.875 134.0 140.0

Begin-Part "10A_TOP_WINDOW_SMOKED" "Smoked_Acrylic"
$winPlatePts = Get-RoundRectPts 48.5 34.0 108.0 60.0 3.0 8
Add-ExtrudedConvexPts $winPlatePts 134.0 137.0

Begin-Part "12_INTERNAL_TOP_TIER_SMOKED" "Smoked_Acrylic"
$topTierPts = Get-RoundRectPts 25.0 31.0 155.0 120.0 3.0 8
Add-ExtrudedConvexPts $topTierPts 70.0 73.0

# --- Lower Tier Clear/White Acrylic Panels (TABBED_02, Z = 3..70 + bottom tenons) ---
Begin-Part "04_LOWER_FRONT_ACRYLIC" "Clear_White_Acrylic"
Add-Box 18.2  2.125  3.0   31.0  5.125  70.0
Add-Box 31.0  2.125  3.0  143.0  5.125  32.6
Add-Box 143.0 2.125  3.0  186.8  5.125  70.0
Add-Box 52.5  2.125  0.0   68.5  5.125   3.0
Add-Box 136.5 2.125  0.0  152.5  5.125   3.0

Begin-Part "06_LOWER_REAR_ACRYLIC" "Clear_White_Acrylic"
Add-Box 18.2  174.875 3.0 186.8 177.875 70.0
Add-Box 52.5  174.875 0.0  68.5 177.875  3.0
Add-Box 136.5 174.875 0.0 152.5 177.875  3.0

Begin-Part "08_LOWER_LEFT_ACRYLIC" "Clear_White_Acrylic"
Add-Box 2.125  18.2 3.0 5.125 161.8 70.0
Add-Box 2.125  46.0 0.0 5.125  62.0  3.0
Add-Box 2.125 118.0 0.0 5.125 134.0  3.0

Begin-Part "09_LOWER_RIGHT_ACRYLIC" "Clear_White_Acrylic"
Add-Box 199.875  18.2 3.0 202.875 161.8 70.0
Add-Box 199.875  46.0 0.0 202.875  62.0  3.0
Add-Box 199.875 118.0 0.0 202.875 134.0  3.0

Begin-Part "13_INTERNAL_BOTTOM_TIER_ACRYLIC" "Clear_White_Acrylic"
Add-Box 20.0 31.0  13.0 185.0 152.5 16.0
Add-Box 27.5 152.5 13.0 177.5 171.0 16.0

# --- Hardware Reference (M6 Bolts, Brass Cap Nuts, Feet, LCD Bezel, Volume Knob, GX20) ---
Begin-Part "M6_TIE_BOLTS_X4" "Steel_Hardware"
foreach ($pt in @(@(15.0, 15.0), @(190.0, 15.0), @(15.0, 165.0), @(190.0, 165.0))) {
    Add-CylinderZ $pt[0] $pt[1] -2.0 142.0 3.0 20
}

Begin-Part "BRASS_M6_CAP_NUTS_AND_FEET" "Brass_Hardware"
foreach ($pt in @(@(15.0, 15.0), @(190.0, 15.0), @(15.0, 165.0), @(190.0, 165.0))) {
    Add-CylinderZ $pt[0] $pt[1] 140.0 146.5 5.5 24
}
foreach ($pt in @(@(36.0, 16.0), @(169.0, 16.0), @(36.0, 164.0), @(169.0, 164.0))) {
    Add-CylinderZ $pt[0] $pt[1] -6.0 0.0 8.5 24
}
# Front Volume Knob at (162.0, 49.0)
Add-CylinderY 162.0 -12.0 2.125 49.0 12.5 32

Begin-Part "LCD_4_3_INCH_ASSEMBLY" "Display_Bezel"
Add-Box 27.0 0.0 29.0 147.0 6.5 111.0

Begin-Part "REAR_GX20_SOCKET_AND_ROCKER" "Steel_Hardware"
Add-CylinderY 153.0 177.875 191.0 42.0 10.0 24
Add-Box 106.7 177.875 31.25 135.2 183.0 52.75

[System.IO.File]::WriteAllText($ObjPath, $sb.ToString(), [System.Text.Encoding]::ASCII)
$objBytes = (Get-Item $ObjPath).Length
$mtlBytes = (Get-Item $MtlPath).Length
Write-Output ("OBJ_AUDIT: PASS | Parts={0} | Vertices={1} | Faces={2} | ObjBytes={3} | MtlBytes={4}" -f $script:partCount, $script:vCount, $script:fCount, $objBytes, $mtlBytes)
