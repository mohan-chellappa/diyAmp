# Generates watertight Binary STL for Rev 8.0 Corner Pillar
# 23.0 x 23.0 x 100.0 mm | R15.0 outer flush radius | Ø4.4 mm M4 bore
# 2x inward-facing captive M4 hex-nut pockets (Z=8..11.6 and Z=88.4..92.0, X=11.35..21.0, Y=11.35..18.65)
# Sized for 3.0 mm Cast Acrylic walls (3.45 x 5.00 mm grooves)

$ErrorActionPreference = "Stop"
if (-not (Test-Path $PSScriptRoot)) { New-Item -ItemType Directory -Force -Path $PSScriptRoot | Out-Null }
$OutPath = Join-Path $PSScriptRoot "CORNER_PILLAR_R15_100mm_M4.stl"

$cx = 15.0; $cy = 15.0; $rOuter = 15.0; $rBore = 2.2 # Ø4.4 mm for M4 screw
$nArc = 48; $nBore = 32

$pts = New-Object System.Collections.Generic.List[double[]]
$ptMap = @{}
function Get-PtIdx([double]$x, [double]$y) {
    $xr = [Math]::Round($x, 5); $yr = [Math]::Round($y, 5)
    $key = ("{0:F5},{1:F5}" -f $xr, $yr)
    if ($ptMap.ContainsKey($key)) { return $ptMap[$key] }
    $idx = $pts.Count
    $pts.Add([double[]]@($xr, $yr))
    $ptMap[$key] = $idx
    return $idx
}

function Add-Tri([object]$list, [int]$a, [int]$b, [int]$c) {
    $pa = $pts[$a]; $pb = $pts[$b]; $pc = $pts[$c]
    $area2 = ($pb[0] - $pa[0]) * ($pc[1] - $pa[1]) - ($pb[1] - $pa[1]) * ($pc[0] - $pa[0])
    if ($area2 -le 1e-9) { throw "Degenerate/inverted 2D tri ($a,$b,$c) area2=$area2" }
    $list.Add([int[]]@($a, $b, $c))
}

# --- 1. Build OuterSolid2D (outside [11.35..21.0, 11.35..18.65]) ---
$outerTris2D = New-Object 'System.Collections.Generic.List[int[]]'
$P = Get-PtIdx 11.35 11.35
$Q = Get-PtIdx 11.35 18.65

# Fan A from P=(11.35, 11.35) along outer R15 rim -> bottom groove -> (21, 11.35)
$fanA = New-Object System.Collections.Generic.List[int]
$fanA.Add((Get-PtIdx 0.0 18.0))
for ($k = 0; $k -le $nArc; $k++) {
    $deg = 180.0 + (90.0 * $k / $nArc)
    $rad = $deg * [Math]::PI / 180.0
    $x = $cx + $rOuter * [Math]::Cos($rad); $y = $cy + $rOuter * [Math]::Sin($rad)
    if ($k -eq 0)     { $x = 0.0;  $y = 15.0 }
    if ($k -eq $nArc) { $x = 15.0; $y = 0.0 }
    $fanA.Add((Get-PtIdx $x $y))
}
foreach ($xy in @(@(18.0, 0.0), @(18.0, 1.90), @(18.0, 5.35), @(18.0, 8.50), @(21.0, 8.50), @(21.0, 11.35))) {
    $fanA.Add((Get-PtIdx $xy[0] $xy[1]))
}
for ($k = 0; $k -lt ($fanA.Count - 1); $k++) {
    Add-Tri $outerTris2D $P $fanA[$k] $fanA[$k + 1]
}

# Exact non-overlapping CCW decomposition bridging P=(11.35,11.35), (0,18.0)..(11.35,21.0), and Q=(11.35,18.65)
$p0_18   = Get-PtIdx 0.0  18.0
$p19_18  = Get-PtIdx 1.90 18.0
$p535_18 = Get-PtIdx 5.35 18.0
$p85_18  = Get-PtIdx 8.50 18.0
$p85_21  = Get-PtIdx 8.50 21.0
$p11_21  = Get-PtIdx 11.35 21.0
Add-Tri $outerTris2D $P $p85_18  $p535_18
Add-Tri $outerTris2D $P $p535_18 $p19_18
Add-Tri $outerTris2D $P $p19_18  $p0_18
Add-Tri $outerTris2D $P $Q       $p85_18
Add-Tri $outerTris2D $Q $p11_21  $p85_21
Add-Tri $outerTris2D $Q $p85_21  $p85_18

# Top strip above pocket: (11.35, 18.65) -> (21.0, 18.65) -> (21.0, 21.0) -> (11.35, 21.0)
$ts0 = $Q; $ts1 = Get-PtIdx 21.0 18.65; $ts2 = Get-PtIdx 21.0 21.0; $ts3 = Get-PtIdx 11.35 21.0
Add-Tri $outerTris2D $ts0 $ts1 $ts2
Add-Tri $outerTris2D $ts0 $ts2 $ts3

# 4 Lip extensions (matching exact shared vertices)
$bo0 = Get-PtIdx 18.0 0.0;  $bo1 = Get-PtIdx 23.0 0.0;  $bo2 = Get-PtIdx 23.0 1.90; $bo3 = Get-PtIdx 18.0 1.90
Add-Tri $outerTris2D $bo0 $bo1 $bo2; Add-Tri $outerTris2D $bo0 $bo2 $bo3

$bi0 = Get-PtIdx 18.0 5.35; $bi1 = Get-PtIdx 23.0 5.35; $bi2 = Get-PtIdx 23.0 8.50; $bi3 = Get-PtIdx 21.0 8.50; $bi4 = Get-PtIdx 18.0 8.50
Add-Tri $outerTris2D $bi0 $bi1 $bi2; Add-Tri $outerTris2D $bi0 $bi2 $bi3; Add-Tri $outerTris2D $bi0 $bi3 $bi4

$lo0 = Get-PtIdx 0.0 18.0;  $lo1 = Get-PtIdx 1.90 18.0; $lo2 = Get-PtIdx 1.90 23.0; $lo3 = Get-PtIdx 0.0 23.0
Add-Tri $outerTris2D $lo0 $lo1 $lo2; Add-Tri $outerTris2D $lo0 $lo2 $lo3

$li0 = Get-PtIdx 5.35 18.0; $li1 = Get-PtIdx 8.50 18.0; $li2 = Get-PtIdx 8.50 21.0; $li3 = Get-PtIdx 8.50 23.0; $li4 = Get-PtIdx 5.35 23.0
Add-Tri $outerTris2D $li0 $li1 $li2; Add-Tri $outerTris2D $li0 $li2 $li3; Add-Tri $outerTris2D $li0 $li3 $li4

# --- 2. Build PocketBridge2D ([11.35..21.0, 11.35..18.65] \ Circle(15,15, R=2.2)) ---
$bridgeTris2D = New-Object 'System.Collections.Generic.List[int[]]'
$BL = $P; $BR = Get-PtIdx 21.0 11.35; $TR = $ts1; $TL = $Q
# 32 circle vertices indexed 0..31 starting at 180 deg (left): 0=180, 8=270, 16=0, 24=90
$cIdx = @()
for ($k = 0; $k -lt $nBore; $k++) {
    $rad = (180.0 + 360.0 * $k / $nBore) * [Math]::PI / 180.0
    $cIdx += (Get-PtIdx ($cx + $rBore * [Math]::Cos($rad)) ($cy + $rBore * [Math]::Sin($rad)))
}
for ($k = 0; $k -lt 8;  $k++) { Add-Tri $bridgeTris2D $BL $cIdx[$k + 1] $cIdx[$k] }
Add-Tri $bridgeTris2D $BL $BR $cIdx[8]
for ($k = 8; $k -lt 16; $k++) { Add-Tri $bridgeTris2D $BR $cIdx[$k + 1] $cIdx[$k] }
Add-Tri $bridgeTris2D $BR $TR $cIdx[16]
for ($k = 16; $k -lt 24; $k++) { Add-Tri $bridgeTris2D $TR $cIdx[$k + 1] $cIdx[$k] }
Add-Tri $bridgeTris2D $TR $TL $cIdx[24]
for ($k = 24; $k -lt 32; $k++) { Add-Tri $bridgeTris2D $TL $cIdx[($k + 1) % $nBore] $cIdx[$k] }
Add-Tri $bridgeTris2D $TL $BL $cIdx[0]

# --- 3. Extrude Multi-Band Solid & Cancel Shared Internal Faces ---
function Get-BoundaryEdges2D([object]$triList) {
    $he = @{}
    foreach ($t in $triList) {
        for ($e = 0; $e -lt 3; $e++) {
            $u = [int]$t[$e]; $v = [int]$t[($e + 1) % 3]
            $he["$u,$v"] = [int[]]@($u, $v)
        }
    }
    $res = New-Object 'System.Collections.Generic.List[int[]]'
    foreach ($kv in $he.GetEnumerator()) {
        $u = $kv.Value[0]; $v = $kv.Value[1]
        if (-not $he.ContainsKey("$v,$u")) { $res.Add([int[]]@($u, $v)) }
    }
    return ,$res
}

$outerBound  = Get-BoundaryEdges2D $outerTris2D
$bridgeBound = Get-BoundaryEdges2D $bridgeTris2D

$zLevels = @(0.0, 8.0, 11.6, 88.4, 92.0, 100.0) # Z-bands 0..4 (pockets at bands 1 & 3)
$Pcnt = $pts.Count
$faceMap = @{} # key = sorted "vMin,vMid,vMax" -> list of oriented tris; opposite winding cancels!

function Add-Slab([object]$tri2d, [object]$bound2d, [int]$zIdxLo, [int]$zIdxHi) {
    [int]$offLo = $zIdxLo * $Pcnt
    [int]$offHi = $zIdxHi * $Pcnt
    function Emit([int]$a, [int]$b, [int]$c) {
        $s = @($a, $b, $c) | Sort-Object
        $key = "$($s[0]),$($s[1]),$($s[2])"
        if ($faceMap.ContainsKey($key)) {
            $existing = $faceMap[$key]
            for ($idx = 0; $idx -lt $existing.Count; $idx++) {
                $ex = $existing[$idx]
                # Same cyclic triangle in opposite orientation matches!
                if (($ex[0] -eq $a -and $ex[1] -eq $c -and $ex[2] -eq $b) -or
                    ($ex[0] -eq $b -and $ex[1] -eq $a -and $ex[2] -eq $c) -or
                    ($ex[0] -eq $c -and $ex[1] -eq $b -and $ex[2] -eq $a)) {
                    $existing.RemoveAt($idx)
                    if ($existing.Count -eq 0) { $faceMap.Remove($key) }
                    return
                }
            }
            $existing.Add([int[]]@($a, $b, $c))
        } else {
            $l = New-Object 'System.Collections.Generic.List[int[]]'
            $l.Add([int[]]@($a, $b, $c))
            $faceMap[$key] = $l
        }
    }
    foreach ($t in $tri2d) {
        [int]$a = $t[0]; [int]$b = $t[1]; [int]$c = $t[2]
        [int]$ah = $a + $offHi; [int]$bh = $b + $offHi; [int]$ch = $c + $offHi
        [int]$al = $a + $offLo; [int]$bl = $b + $offLo; [int]$cl = $c + $offLo
        Emit $ah $bh $ch # Top (+Z)
        Emit $al $cl $bl # Bottom (-Z)
    }
    foreach ($be in $bound2d) {
        [int]$a = $be[0]; [int]$b = $be[1]
        [int]$al = $a + $offLo; [int]$bl = $b + $offLo
        [int]$ah = $a + $offHi; [int]$bh = $b + $offHi
        if ($a -lt $b) {
            Emit $al $bl $bh
            Emit $al $bh $ah
        } else {
            Emit $al $bl $ah
            Emit $bl $bh $ah
        }
    }
}

for ($b = 0; $b -lt 5; $b++) {
    Add-Slab $outerTris2D $outerBound $b ($b + 1)
    if ($b -eq 0 -or $b -eq 2 -or $b -eq 4) {
        Add-Slab $bridgeTris2D $bridgeBound $b ($b + 1)
    }
}

$tris3D = New-Object 'System.Collections.Generic.List[int[]]'
foreach ($l in $faceMap.Values) {
    foreach ($t in $l) { $tris3D.Add($t) }
}

function Get-Vec3([int]$vid) {
    [int]$zi = [Math]::Floor($vid / $Pcnt)
    [int]$pi = $vid % $Pcnt
    $xy = $pts[$pi]
    return [double[]]@($xy[0], $xy[1], $zLevels[$zi])
}

# Manifold & Volume Verification
$edgeCount3D = @{}
$signedVol6 = 0.0
foreach ($t in $tris3D) {
    for ($e = 0; $e -lt 3; $e++) {
        $k = "$($t[$e]),$($t[($e + 1) % 3])"
        if ($edgeCount3D.ContainsKey($k)) { $edgeCount3D[$k]++ } else { $edgeCount3D[$k] = 1 }
    }
    $v0 = Get-Vec3 $t[0]; $v1 = Get-Vec3 $t[1]; $v2 = Get-Vec3 $t[2]
    $cxp = $v1[1] * $v2[2] - $v1[2] * $v2[1]
    $cyp = $v1[2] * $v2[0] - $v1[0] * $v2[2]
    $czp = $v1[0] * $v2[1] - $v1[1] * $v2[0]
    $signedVol6 += ($v0[0] * $cxp + $v0[1] * $cyp + $v0[2] * $czp)
}
$nonManifold = ($edgeCount3D.Values | Where-Object { $_ -ne 1 }).Count
$openEdges = 0
foreach ($k in $edgeCount3D.Keys) {
    $parts = $k.Split(",")
    if (-not $edgeCount3D.ContainsKey("$($parts[1]),$($parts[0])")) { $openEdges++ }
}

# Write Binary STL
$ms = New-Object System.IO.MemoryStream
$bw = New-Object System.IO.BinaryWriter($ms)
$hdr = [System.Text.Encoding]::ASCII.GetBytes("DIY Amp Rev 8.0 Corner Pillar R15 100mm M4 Captive Nut".PadRight(80, ' '))
$bw.Write($hdr, 0, 80)
$bw.Write([uint32]$tris3D.Count)
foreach ($t in $tris3D) {
    $v0 = Get-Vec3 $t[0]; $v1 = Get-Vec3 $t[1]; $v2 = Get-Vec3 $t[2]
    $ux = $v1[0] - $v0[0]; $uy = $v1[1] - $v0[1]; $uz = $v1[2] - $v0[2]
    $wx = $v2[0] - $v0[0]; $wy = $v2[1] - $v0[1]; $wz = $v2[2] - $v0[2]
    $nx = $uy * $wz - $uz * $wy; $ny = $uz * $wx - $ux * $wz; $nz = $ux * $wy - $uy * $wx
    $nl = [Math]::Sqrt($nx * $nx + $ny * $ny + $nz * $nz)
    if ($nl -gt 0) { $nx /= $nl; $ny /= $nl; $nz /= $nl }
    $bw.Write([single]$nx); $bw.Write([single]$ny); $bw.Write([single]$nz)
    foreach ($v in @($v0, $v1, $v2)) {
        $bw.Write([single]$v[0]); $bw.Write([single]$v[1]); $bw.Write([single]$v[2])
    }
    $bw.Write([uint16]0)
}
[System.IO.File]::WriteAllBytes($OutPath, $ms.ToArray())
$bw.Dispose(); $ms.Dispose()

$volCm3 = $signedVol6 / 6.0 / 1000.0
$massPetgPrint = $volCm3 * 0.65
$fileBytes = (Get-Item $OutPath).Length
$status = if ($openEdges -eq 0 -and $nonManifold -eq 0 -and $volCm3 -gt 0) { "PASS" } else { "FAIL" }

Write-Output ("REV8_STL_AUDIT: {0} | Triangles={1} | OpenEdges={2} | NonManifold={3} | BBox=23.0x23.0x100.0mm | Vol={4:F2} cm3 | EstMass={5:F1}g/pc ({6:F1}g x4) | Bytes={7}" -f $status, $tris3D.Count, $openEdges, $nonManifold, $volCm3, $massPetgPrint, ($massPetgPrint * 4), $fileBytes)
