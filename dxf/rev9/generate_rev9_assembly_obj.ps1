# Generates BOTH Rev 9.0 3D Wavefront OBJ assemblies (205 x 180 x 106 mm):
#   1) DIY_AMP_REV90_FULL_ENCLOSURE.obj -> Full box + hardware (solid Left & Right side walls)
#   2) DIY_AMP_REV90_INTERNAL_CLEARANCE.obj -> Floor, 4x ABS Corner Pillars, Tier 12 & 13 + Internal Component Envelopes
# Compiles js/rev90_obj_data.js (Full) and js/rev90_internal_obj_data.js (Internal Clearance)

$ErrorActionPreference = "Stop"
$OutDir  = $PSScriptRoot
$RootDir = Split-Path -Parent (Split-Path -Parent $OutDir)
$StlPath = Join-Path $OutDir "CORNER_PILLAR_R15_100mm_M4.stl"
$MtlPath = Join-Path $OutDir "DIY_AMP_REV90_ASSEMBLY.mtl"

if (-not (Test-Path $StlPath)) { throw "Missing STL: $StlPath" }

$mtl = @"
# DIY Amp Rev 9.0 Material Library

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

newmtl Acrylic_Wall
Ka 0.02 0.02 0.03
Kd 0.07 0.08 0.10
Ks 0.90 0.92 0.95
Ns 220.0
d 0.72
illum 2

newmtl Tier_Slate
Ka 0.10 0.14 0.18
Kd 0.32 0.45 0.58
Ks 0.70 0.75 0.80
Ns 120.0
d 0.85
illum 2

newmtl Gold_Pillar
Ka 0.22 0.16 0.06
Kd 0.68 0.50 0.20
Ks 0.92 0.80 0.45
Ns 180.0
d 1.0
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

newmtl Component_Power
Ka 0.22 0.04 0.04
Kd 0.85 0.18 0.18
Ks 0.60 0.40 0.40
Ns 80.0
d 1.0
illum 2

newmtl Component_Audio
Ka 0.04 0.18 0.12
Kd 0.10 0.68 0.45
Ks 0.60 0.80 0.70
Ns 100.0
d 1.0
illum 2

newmtl Component_Thermal
Ka 0.04 0.14 0.24
Kd 0.12 0.52 0.88
Ks 0.75 0.85 0.95
Ns 140.0
d 1.0
illum 2
"@
[System.IO.File]::WriteAllText($MtlPath, $mtl, [System.Text.Encoding]::ASCII)

$matsList = @(
    @{ name = "Brushed_Alu";       r = 194; g = 199; b = 207; a = 1.0 },
    @{ name = "ABS_Black";         r = 31;  g = 31;  b = 33;  a = 1.0 },
    @{ name = "Acrylic_Wall";      r = 18;  g = 20;  b = 25;  a = 0.72 },
    @{ name = "Tier_Slate";        r = 82;  g = 115; b = 148; a = 0.85 },
    @{ name = "Brass_Hardware";    r = 209; g = 163; b = 61;  a = 1.0 },
    @{ name = "Gold_Pillar";       r = 173; g = 128; b = 51;  a = 1.0 },
    @{ name = "Steel_Hardware";    r = 140; g = 145; b = 153; a = 1.0 },
    @{ name = "Display_Bezel";     r = 15;  g = 18;  b = 23;  a = 1.0 },
    @{ name = "Component_Power";   r = 217; g = 46;  b = 46;  a = 1.0 },
    @{ name = "Component_Audio";   r = 26;  g = 173; b = 115; a = 1.0 },
    @{ name = "Component_Thermal"; r = 31;  g = 133; b = 224; a = 1.0 }
)
$matIdxMap = @{}; for ($mi = 0; $mi -lt $matsList.Count; $mi++) { $matIdxMap[$matsList[$mi].name] = $mi }
$stlBytes = [System.IO.File]::ReadAllBytes($StlPath)
$stlTris  = [System.BitConverter]::ToUInt32($stlBytes, 80)
$ic = [System.Globalization.CultureInfo]::InvariantCulture

function Build-Rev9Obj([string]$objFile, [string]$jsFile, [string]$jsVar, [bool]$fullBox) {
    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.AppendLine("# DIY Amp Rev 9.0 3D Assembly (205 x 180 x 106 mm, Units: mm)")
    [void]$sb.AppendLine("mtllib DIY_AMP_REV90_ASSEMBLY.mtl")

    $script:jsVerts = New-Object System.Collections.Generic.List[string]
    $script:jsTris  = New-Object System.Collections.Generic.List[string]
    $script:curMatId = 0
    $script:partCount = 0

    function Begin-Part([string]$name, [string]$mat) {
        $script:partCount++; $script:curMatId = $matIdxMap[$mat]
        [void]$sb.AppendLine(""); [void]$sb.AppendLine("g $name"); [void]$sb.AppendLine("usemtl $mat")
    }
    function Add-Vert([double]$x, [double]$y, [double]$z) {
        $script:jsVerts.Add([string]::Format($ic, "[{0},{1},{2}]", [Math]::Round($x, 2), [Math]::Round($y, 2), [Math]::Round($z, 2)))
        [void]$sb.AppendLine([string]::Format($ic, "v {0:F4} {1:F4} {2:F4}", $x, $y, $z))
        return $script:jsVerts.Count
    }
    function Add-Face([int]$a, [int]$b, [int]$c) {
        $script:jsTris.Add("[$($a-1),$($b-1),$($c-1),$($script:curMatId)]")
        [void]$sb.AppendLine("f $a $b $c")
    }
    function Add-Box([double]$x0, [double]$y0, [double]$z0, [double]$x1, [double]$y1, [double]$z1) {
        $v0 = Add-Vert $x0 $y0 $z0; $v1 = Add-Vert $x1 $y0 $z0; $v2 = Add-Vert $x1 $y1 $z0; $v3 = Add-Vert $x0 $y1 $z0
        $v4 = Add-Vert $x0 $y0 $z1; $v5 = Add-Vert $x1 $y0 $z1; $v6 = Add-Vert $x1 $y1 $z1; $v7 = Add-Vert $x0 $y1 $z1
        Add-Face $v0 $v2 $v1; Add-Face $v0 $v3 $v2; Add-Face $v4 $v5 $v6; Add-Face $v4 $v6 $v7
        Add-Face $v0 $v1 $v5; Add-Face $v0 $v5 $v4; Add-Face $v1 $v2 $v6; Add-Face $v1 $v6 $v5
        Add-Face $v2 $v3 $v7; Add-Face $v2 $v7 $v6; Add-Face $v3 $v0 $v4; Add-Face $v3 $v4 $v7
    }
    function Add-CylinderZ([double]$cx, [double]$cy, [double]$z0, [double]$z1, [double]$r, [int]$segs = 20) {
        $bc = Add-Vert $cx $cy $z0; $tc = Add-Vert $cx $cy $z1; $bot = @(); $top = @()
        for ($i = 0; $i -lt $segs; $i++) {
            $ang = 2.0 * [Math]::PI * $i / $segs
            $bot += Add-Vert ($cx + $r * [Math]::Cos($ang)) ($cy + $r * [Math]::Sin($ang)) $z0
            $top += Add-Vert ($cx + $r * [Math]::Cos($ang)) ($cy + $r * [Math]::Sin($ang)) $z1
        }
        for ($i = 0; $i -lt $segs; $i++) {
            $n = ($i + 1) % $segs
            Add-Face $bc $bot[$n] $bot[$i]; Add-Face $tc $top[$i] $top[$n]
            Add-Face $bot[$i] $bot[$n] $top[$n]; Add-Face $bot[$i] $top[$n] $top[$i]
        }
    }
    function Add-CylinderY([double]$cx, [double]$y0, [double]$y1, [double]$cz, [double]$r, [int]$segs = 20) {
        $fc = Add-Vert $cx $y0 $cz; $rc = Add-Vert $cx $y1 $cz; $fr = @(); $rr = @()
        for ($i = 0; $i -lt $segs; $i++) {
            $ang = 2.0 * [Math]::PI * $i / $segs
            $fr += Add-Vert ($cx + $r * [Math]::Cos($ang)) $y0 ($cz + $r * [Math]::Sin($ang))
            $rr += Add-Vert ($cx + $r * [Math]::Cos($ang)) $y1 ($cz + $r * [Math]::Sin($ang))
        }
        for ($i = 0; $i -lt $segs; $i++) {
            $n = ($i + 1) % $segs
            Add-Face $fc $fr[$i] $fr[$n]; Add-Face $rc $rr[$n] $rr[$i]
            Add-Face $fr[$i] $rr[$i] $rr[$n]; Add-Face $fr[$i] $rr[$n] $fr[$n]
        }
    }
    function Get-RoundRectPts([double]$x, [double]$y, [double]$w, [double]$h, [double]$r, [int]$arcSegs = 10) {
        $pts = New-Object System.Collections.Generic.List[double[]]
        [double]$x1 = $x + $r; [double]$x2 = $x + $w - $r; [double]$y1 = $y + $r; [double]$y2 = $y + $h - $r
        foreach ($c in @(@($x2, $y1, 270.0, 360.0), @($x2, $y2, 0.0, 90.0), @($x1, $y2, 90.0, 180.0), @($x1, $y1, 180.0, 270.0))) {
            for ($i = 0; $i -le $arcSegs; $i++) {
                $rad = ($c[2] + ($c[3] - $c[2]) * $i / $arcSegs) * [Math]::PI / 180.0
                $pts.Add([double[]]@(($c[0] + $r * [Math]::Cos($rad)), ($c[1] + $r * [Math]::Sin($rad))))
            }
        }
        return ,$pts
    }
    function Add-ExtrudedConvexPts([object]$pts, [double]$z0, [double]$z1) {
        $cx = 0.0; $cy = 0.0; foreach ($p in $pts) { $cx += $p[0]; $cy += $p[1] }
        $cx /= $pts.Count; $cy /= $pts.Count
        $bc = Add-Vert $cx $cy $z0; $tc = Add-Vert $cx $cy $z1; $bot = @(); $top = @()
        foreach ($p in $pts) { $bot += Add-Vert $p[0] $p[1] $z0; $top += Add-Vert $p[0] $p[1] $z1 }
        for ($i = 0; $i -lt $pts.Count; $i++) {
            $j = ($i + 1) % $pts.Count
            Add-Face $bc $bot[$j] $bot[$i]; Add-Face $tc $top[$i] $top[$j]
            Add-Face $bot[$i] $bot[$j] $top[$j]; Add-Face $bot[$i] $top[$j] $top[$i]
        }
    }
    function Add-ExtrudedStarAnnulus([object]$outerPts, [object]$innerPts, [double]$cx, [double]$cy, [double]$z0, [double]$z1) {
        function Sort-Loop([object]$inPts) {
            $arr = New-Object System.Collections.Generic.List[hashtable]
            foreach ($p in $inPts) { $ang = [Math]::Atan2($p[1]-$cy, $p[0]-$cx); if ($ang -lt 0) { $ang += 2*[Math]::PI }; $arr.Add(@{X=$p[0];Y=$p[1];A=$ang}) }
            return ($arr | Sort-Object { $_.A })
        }
        $outS = @(Sort-Loop $outerPts); $inS = @(Sort-Loop $innerPts)
        $N = $outS.Count; $M = $inS.Count; $ob = @(); $ot = @(); $ib = @(); $it = @()
        for ($i = 0; $i -lt $N; $i++) { $ob += Add-Vert $outS[$i].X $outS[$i].Y $z0; $ot += Add-Vert $outS[$i].X $outS[$i].Y $z1 }
        for ($j = 0; $j -lt $M; $j++) { $ib += Add-Vert $inS[$j].X  $inS[$j].Y  $z0; $it += Add-Vert $inS[$j].X  $inS[$j].Y  $z1 }
        $i = 0; $j = 0
        while ($i -lt $N -or $j -lt $M) {
            $nextOutA = if (($i + 1) -lt $N) { $outS[$i + 1].A } else { 2.0 * [Math]::PI + $outS[0].A }
            $nextInA  = if (($j + 1) -lt $M) { $inS[$j + 1].A  } else { 2.0 * [Math]::PI + $inS[0].A }
            $oi = $i % $N; $ij = $j % $M
            if ($i -lt $N -and ($j -eq $M -or $nextOutA -le $nextInA)) { $on = ($i + 1) % $N; Add-Face $ot[$oi] $ot[$on] $it[$ij]; Add-Face $ob[$oi] $ib[$ij] $ob[$on]; $i++ }
            else { $inN = ($j + 1) % $M; Add-Face $ot[$oi] $it[$inN] $it[$ij]; Add-Face $ob[$oi] $ib[$ij] $ib[$inN]; $j++ }
        }
        for ($i = 0; $i -lt $N; $i++) { $n = ($i + 1) % $N; Add-Face $ob[$i] $ob[$n] $ot[$n]; Add-Face $ob[$i] $ot[$n] $ot[$i] }
        for ($j = 0; $j -lt $M; $j++) { $n = ($j + 1) % $M; Add-Face $ib[$n] $ib[$j] $it[$j]; Add-Face $ib[$n] $it[$j] $it[$n] }
    }

    # --- Floor & 4x ABS Corner Pillars (present in BOTH Full & Internal Clearance OBJs) ---
    Begin-Part "02_ALU_BOTTOM_FLOOR" "Brushed_Alu"
    $aluPts = Get-RoundRectPts 0.0 0.0 205.0 180.0 15.0 12
    Add-ExtrudedConvexPts $aluPts 0.0 3.0

    foreach ($pl in @(@{N="CORNER_PILLAR_FL";Mx=$false;My=$false}, @{N="CORNER_PILLAR_FR";Mx=$true;My=$false}, @{N="CORNER_PILLAR_RL";Mx=$false;My=$true}, @{N="CORNER_PILLAR_RR";Mx=$true;My=$true})) {
        Begin-Part $pl.N "Gold_Pillar"
        $vCache = @{}; $flip = ($pl.Mx -xor $pl.My)
        for ($t = 0; $t -lt $stlTris; $t++) {
            $off = 84 + $t * 50 + 12; $triIdx = @()
            for ($k = 0; $k -lt 3; $k++) {
                $vx = [double][System.BitConverter]::ToSingle($stlBytes, $off + $k * 12)
                $vy = [double][System.BitConverter]::ToSingle($stlBytes, $off + $k * 12 + 4)
                $vz = [double][System.BitConverter]::ToSingle($stlBytes, $off + $k * 12 + 8)
                if ($pl.Mx) { $vx = 205.0 - $vx }; if ($pl.My) { $vy = 180.0 - $vy }; $vz += 3.0
                $key = ("{0:F3},{1:F3},{2:F3}" -f $vx, $vy, $vz)
                if ($vCache.ContainsKey($key)) { $triIdx += $vCache[$key] } else { $idx = Add-Vert $vx $vy $vz; $vCache[$key] = $idx; $triIdx += $idx }
            }
            if ($flip) { Add-Face $triIdx[0] $triIdx[2] $triIdx[1] } else { Add-Face $triIdx[0] $triIdx[1] $triIdx[2] }
        }
    }

    # --- Internal Tiers & Component Clearances (present in BOTH) ---
    $tierMat = if ($fullBox) { "Acrylic_Wall" } else { "Tier_Slate" }
    Begin-Part "13_INTERNAL_BOTTOM_TIER" $tierMat
    Add-Box 20.0 31.0  13.0 185.0 152.5 16.0
    Add-Box 27.5 152.5 13.0 177.5 171.0 16.0

    Begin-Part "12_INTERNAL_TOP_TIER" $tierMat
    $topTierPts = Get-RoundRectPts 25.0 31.0 155.0 120.0 3.0 6
    Add-ExtrudedConvexPts $topTierPts 56.0 59.0

    Begin-Part "10B_LCD_CLAMP_126x18" "Brass_Hardware"
    Add-Box 24.0 21.1 44.0 150.0 24.1 62.0

    Begin-Part "WAVESHARE_4_3B_LCD_ENVELOPE" "Display_Bezel"
    Add-Box 28.85 -1.075 13.5 145.15 2.125 92.5
    Add-Box 31.35  2.125 16.0 142.65 18.0  90.0

    Begin-Part "HW_040_ENCODER_PCB" "Component_Audio"
    Add-Box 152.0 5.125 37.0 172.0 17.0 69.0
    Add-CylinderY 162.0 -12.0 5.125 53.0 12.5 24

    Begin-Part "REAR_GX20_KCD4_POWER_ENVELOPES" "Component_Power"
    Add-CylinderY 52.0 152.0 174.875 39.0 10.1 20
    Add-Box 84.0 148.0 28.25 112.5 174.875 49.75
    Add-CylinderY 138.0 158.0 174.875 39.0 4.0 16
    Add-Box 154.0 160.0 33.0 174.0 174.875 45.0

    Begin-Part "REAR_14X_SPEAKER_POST_STEMS" "Brass_Hardware"
    foreach ($px in @(53.0, 72.0, 93.0, 112.0, 133.0, 152.0)) { Add-CylinderY $px 155.0 174.875 65.0 3.5 14 }
    foreach ($px in @(37.5, 56.5, 74.5, 93.5, 111.5, 130.5, 148.5, 167.5)) { Add-CylinderY $px 155.0 174.875 87.0 3.5 14 }

    Begin-Part "ROOF_HEATSINK_100x41x8" "Component_Thermal"
    Add-Box 52.5 115.0 95.3 152.5 156.0 103.3

    Begin-Part "M4_STOFFS_AND_FEET" "Brass_Hardware"
    foreach ($pt in @(@(32.0, 38.0), @(173.0, 38.0), @(32.0, 144.0), @(173.0, 144.0))) {
        Add-CylinderZ $pt[0] $pt[1] 3.0 13.0 2.8 14
        Add-CylinderZ $pt[0] $pt[1] 16.0 56.0 2.8 14
    }
    foreach ($pt in @(@(36.0, 16.0), @(169.0, 16.0), @(36.0, 164.0), @(169.0, 164.0))) {
        Add-CylinderZ $pt[0] $pt[1] -6.0 0.0 8.5 18
    }

    $railMat = if ($fullBox) { "Brushed_Alu" } else { "Steel_Hardware" }
    Begin-Part "10A_ALU_WINDOW_RAILS_X2" $railMat
    Add-Box 41.0  41.0 100.3 58.0  87.0 103.3
    Add-Box 147.0 41.0 100.3 164.0 87.0 103.3

    if ($fullBox) {
        Begin-Part "01_ALU_TOP_ROOF" "Brushed_Alu"
        $winCutPts = Get-RoundRectPts 52.5 38.0 100.0 52.0 3.0 6
        Add-ExtrudedStarAnnulus $aluPts $winCutPts 102.5 64.0 103.3 106.3

        Begin-Part "10A_TOP_WINDOW" "Acrylic_Wall"
        $winPlatePts = Get-RoundRectPts 52.75 38.25 99.5 51.5 2.75 6
        Add-ExtrudedConvexPts $winPlatePts 103.3 106.3

        Begin-Part "03_FRONT_WALL_SOLID" "Acrylic_Wall"
        Add-Box 18.2  2.125  3.0  31.0  5.125 103.0; Add-Box 143.0 2.125  3.0 186.8  5.125 103.0
        Add-Box 31.0  2.125  3.0 143.0  5.125  15.6; Add-Box 31.0  2.125 90.4 143.0  5.125 103.0
        Add-Box 52.5  2.125  0.0  68.5  5.125   3.0; Add-Box 136.5 2.125  0.0 152.5  5.125   3.0
        Add-Box 52.5  2.125 103.0 68.5  5.125 106.0; Add-Box 136.5 2.125 103.0 152.5 5.125 106.0

        Begin-Part "04_REAR_WALL_SOLID" "Acrylic_Wall"
        Add-Box 18.2 174.875 3.0 186.8 177.875 103.0
        Add-Box 52.5 174.875 0.0 68.5 177.875 3.0; Add-Box 136.5 174.875 0.0 152.5 177.875 3.0
        Add-Box 52.5 174.875 103.0 68.5 177.875 106.0; Add-Box 136.5 174.875 103.0 152.5 177.875 106.0

        Begin-Part "05_LEFT_WALL_SOLID" "Acrylic_Wall"
        Add-Box 2.125 18.2 3.0 5.125 161.8 103.0
        Add-Box 2.125 46.0 0.0 5.125 62.0 3.0; Add-Box 2.125 118.0 0.0 5.125 134.0 3.0
        Add-Box 2.125 46.0 103.0 5.125 62.0 106.0; Add-Box 2.125 118.0 103.0 5.125 134.0 106.0

        Begin-Part "06_RIGHT_WALL_SOLID" "Acrylic_Wall"
        Add-Box 199.875 18.2 3.0 202.875 161.8 103.0
        Add-Box 199.875 46.0 0.0 202.875 62.0 3.0; Add-Box 199.875 118.0 0.0 202.875 134.0 3.0
        Add-Box 199.875 46.0 103.0 202.875 62.0 106.0; Add-Box 199.875 118.0 103.0 202.875 134.0 106.0

        Begin-Part "M4_CORNER_SCREWS_X8" "Brass_Hardware"
        foreach ($pt in @(@(15.0, 15.0), @(190.0, 15.0), @(15.0, 165.0), @(190.0, 165.0))) {
            Add-CylinderZ $pt[0] $pt[1] 106.3 107.9 3.8 18
            Add-CylinderZ $pt[0] $pt[1] -1.6   0.0  3.8 18
        }

        Begin-Part "M3_WINDOW_CLAMP_SCREWS_X4" "Steel_Hardware"
        foreach ($pt in @(@(46.5, 46.0), @(46.5, 82.0), @(158.5, 46.0), @(158.5, 82.0))) {
            Add-CylinderZ $pt[0] $pt[1] 106.3 106.9 2.8 14
        }

        Begin-Part "M3_HEATSINK_SCREWS_X4" "Steel_Hardware"
        foreach ($pt in @(@(60.5, 121.0), @(144.5, 121.0), @(60.5, 150.0), @(144.5, 150.0))) {
            Add-CylinderZ $pt[0] $pt[1] 106.3 106.9 2.8 14
        }

        Begin-Part "M3_GRUB_SCREWS_X4" "Brass_Hardware"
        foreach ($pt in @(@(72.9, 121.0), @(102.4, 121.0), @(131.9, 121.0), @(168.0, 78.5))) {
            Add-CylinderZ $pt[0] $pt[1] 106.1 106.4 1.5 12
        }
    }

    $objPath = Join-Path $OutDir $objFile
    $jsPath  = Join-Path $RootDir $jsFile
    [System.IO.File]::WriteAllText($objPath, $sb.ToString(), [System.Text.Encoding]::ASCII)

    $matJson = ($matsList | ForEach-Object { [string]::Format($ic, '{{name:"{0}",r:{1},g:{2},b:{3},a:{4}}}', $_.name, $_.r, $_.g, $_.b, $_.a) }) -join ","
    $js = [System.Text.StringBuilder]::new()
    [void]$js.AppendLine("// Auto-generated from dxf/rev9/$objFile")
    [void]$js.AppendLine("window.$jsVar = {")
    [void]$js.AppendLine("  mats: [$matJson],")
    [void]$js.AppendLine("  verts: [" + ($script:jsVerts -join ",") + "],")
    [void]$js.AppendLine("  tris: [" + ($script:jsTris -join ",") + "]")
    [void]$js.AppendLine("};")
    [System.IO.File]::WriteAllText($jsPath, $js.ToString(), [System.Text.Encoding]::UTF8)

    Write-Output ("OBJ_GEN: {0} | Parts={1} | Verts={2} | Tris={3} | ObjBytes={4} | JsBytes={5}" -f $objFile, $script:partCount, $script:jsVerts.Count, $script:jsTris.Count, (Get-Item $objPath).Length, (Get-Item $jsPath).Length)
}

Build-Rev9Obj "DIY_AMP_REV90_FULL_ENCLOSURE.obj"     "js\rev90_obj_data.js"          "REV90_OBJ_DATA"          $true
Build-Rev9Obj "DIY_AMP_REV90_INTERNAL_CLEARANCE.obj" "js\rev90_internal_obj_data.js" "REV90_INTERNAL_OBJ_DATA" $false
