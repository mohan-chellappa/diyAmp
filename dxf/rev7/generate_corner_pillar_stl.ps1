# Generates a 100% watertight Binary STL for the Rev 7.2 Corner Pillar
# Sized for 3.0 mm Cast Acrylic walls (3.45 mm grooves matching Alu mortises)
# Dimensions: 23.0 x 23.0 x 134.0 mm | R15.0 outer flush radius | Ø6.4 mm M6 bore

$ErrorActionPreference = "Stop"
$OutPath = Join-Path $PSScriptRoot "CORNER_PILLAR_R15_134mm.stl"

$cx = 15.0; $cy = 15.0
$rOuter = 15.0
$rBore  = 3.2   # Ø6.4 mm for M6 x 150 mm tie-bolt
$height = 134.0
$nSeg   = 48

# Build canonical vertex pool keyed by rounded coordinates to prevent T-junctions/seams
$pts = New-Object System.Collections.Generic.List[double[]]
$ptMap = @{}
function Get-PtIdx([double]$x, [double]$y) {
    $xr = [Math]::Round($x, 5); $yr = [Math]::Round($y, 5)
    $key = ("{0:F5},{1:F5}" -f $xr, $yr)
    if ($ptMap.ContainsKey($key)) { return $ptMap[$key] }
    $idx = $pts.Count
    $pts.Add(@($xr, $yr))
    $ptMap[$key] = $idx
    return $idx
}

# Outer star-convex core loop around (15, 15), angles monotonically increasing from 180 deg to 540 deg
$outerCore = New-Object System.Collections.Generic.List[hashtable]
for ($k = 0; $k -le $nSeg; $k++) {
    $deg = 180.0 + (90.0 * $k / $nSeg)
    $rad = $deg * [Math]::PI / 180.0
    $x = $cx + $rOuter * [Math]::Cos($rad)
    $y = $cy + $rOuter * [Math]::Sin($rad)
    if ($k -eq 0)     { $x = 0.0;  $y = 15.0 }
    if ($k -eq $nSeg) { $x = 15.0; $y = 0.0 }
    $outerCore.Add(@{ Idx = (Get-PtIdx $x $y); Ang = $deg })
}
$coreTail = @(
    @(18.0, 0.0), @(18.0, 1.90), @(18.0, 5.35), @(18.0, 8.50),
    @(21.0, 8.50), @(21.0, 11.50), @(21.0, 15.00), @(21.0, 18.00), @(21.0, 21.00),
    @(18.00, 21.00), @(15.00, 21.00), @(11.50, 21.00), @(8.50, 21.00),
    @(8.50, 18.0), @(5.35, 18.0), @(1.90, 18.0), @(0.0, 18.0)
)
foreach ($xy in $coreTail) {
    $dx = $xy[0] - $cx; $dy = $xy[1] - $cy
    $deg = [Math]::Atan2($dy, $dx) * 180.0 / [Math]::PI
    if ($deg -lt 180.0) { $deg += 360.0 }
    $outerCore.Add(@{ Idx = (Get-PtIdx $xy[0] $xy[1]); Ang = $deg })
}

# Inner bore circle around (15, 15), angles monotonically increasing from 180 deg to 540 deg
$innerBore = New-Object System.Collections.Generic.List[hashtable]
for ($k = 0; $k -lt $nSeg; $k++) {
    $deg = 180.0 + (360.0 * $k / $nSeg)
    $rad = $deg * [Math]::PI / 180.0
    $x = $cx + $rBore * [Math]::Cos($rad)
    $y = $cy + $rBore * [Math]::Sin($rad)
    $innerBore.Add(@{ Idx = (Get-PtIdx $x $y); Ang = $deg })
}

$tris2D = New-Object System.Collections.Generic.List[int[]]
function Add-Tri2D([int]$a, [int]$b, [int]$c) {
    $pa = $pts[$a]; $pb = $pts[$b]; $pc = $pts[$c]
    $area2 = ($pb[0] - $pa[0]) * ($pc[1] - $pa[1]) - ($pb[1] - $pa[1]) * ($pc[0] - $pa[0])
    if ($area2 -le 1e-9) {
        throw "Degenerate or inverted 2D triangle ($a,$b,$c) area2=$area2"
    }
    $tris2D.Add(@($a, $b, $c))
}

# Monotone two-pointer strip triangulation of star-convex annulus
$N = $outerCore.Count; $M = $innerBore.Count
$i = 0; $j = 0
while ($i -lt $N -or $j -lt $M) {
    $oi = $outerCore[$i % $N].Idx
    $ij = $innerBore[$j % $M].Idx
    $nextOutAng = if (($i + 1) -lt $N) { $outerCore[$i + 1].Ang } else { 540.0 }
    $nextInAng  = if (($j + 1) -lt $M) { $innerBore[$j + 1].Ang } else { 540.0 }

    if ($i -lt $N -and ($j -eq $M -or $nextOutAng -le $nextInAng)) {
        $oiNext = $outerCore[($i + 1) % $N].Idx
        Add-Tri2D $oi $oiNext $ij
        $i++
    } else {
        $ijNext = $innerBore[($j + 1) % $M].Idx
        Add-Tri2D $oi $ijNext $ij
        $j++
    }
}

# Attach 4 lip extensions at exact shared core vertices (zero T-junctions)
# 1) Bottom outer lip: (18,0)-(23,0)-(23,1.90)-(18,1.90)
$bo0 = Get-PtIdx 18.0 0.0;  $bo1 = Get-PtIdx 23.0 0.0
$bo2 = Get-PtIdx 23.0 1.90; $bo3 = Get-PtIdx 18.0 1.90
Add-Tri2D $bo0 $bo1 $bo2
Add-Tri2D $bo0 $bo2 $bo3

# 2) Bottom inner lip: (18,5.35)-(23,5.35)-(23,8.50)-(21,8.50)-(18,8.50)
$bi0 = Get-PtIdx 18.0 5.35; $bi1 = Get-PtIdx 23.0 5.35
$bi2 = Get-PtIdx 23.0 8.50; $bi3 = Get-PtIdx 21.0 8.50; $bi4 = Get-PtIdx 18.0 8.50
Add-Tri2D $bi0 $bi1 $bi2
Add-Tri2D $bi0 $bi2 $bi3
Add-Tri2D $bi0 $bi3 $bi4

# 3) Left outer lip: (0,18)-(1.90,18)-(1.90,23)-(0,23)
$lo0 = Get-PtIdx 0.0 18.0; $lo1 = Get-PtIdx 1.90 18.0
$lo2 = Get-PtIdx 1.90 23.0; $lo3 = Get-PtIdx 0.0 23.0
Add-Tri2D $lo0 $lo1 $lo2
Add-Tri2D $lo0 $lo2 $lo3

# 4) Left inner lip: (5.35,18)-(8.50,18)-(8.50,21)-(8.50,23)-(5.35,23)
$li0 = Get-PtIdx 5.35 18.0; $li1 = Get-PtIdx 8.50 18.0
$li2 = Get-PtIdx 8.50 21.0; $li3 = Get-PtIdx 8.50 23.0; $li4 = Get-PtIdx 5.35 23.0
Add-Tri2D $li0 $li1 $li2
Add-Tri2D $li0 $li2 $li3
Add-Tri2D $li0 $li3 $li4

# Extract outer + bore boundary directed edges (edges without reverse inside 2D mesh)
$halfEdges = @{}
foreach ($t in $tris2D) {
    for ($e = 0; $e -lt 3; $e++) {
        $u = $t[$e]; $v = $t[($e + 1) % 3]
        $k = "$u,$v"
        if ($halfEdges.ContainsKey($k)) { throw "Duplicate 2D half-edge $k" }
        $halfEdges[$k] = @($u, $v)
    }
}
$boundaryEdges = New-Object System.Collections.Generic.List[int[]]
foreach ($kv in $halfEdges.GetEnumerator()) {
    $u = $kv.Value[0]; $v = $kv.Value[1]
    if (-not $halfEdges.ContainsKey("$v,$u")) {
        $boundaryEdges.Add(@($u, $v))
    }
}

# Assemble 3D triangles using indexed vertices (0..P-1 = Z=0, P..2P-1 = Z=134)
[int]$P = $pts.Count
$tris3D = New-Object System.Collections.Generic.List[int[]]
foreach ($t in $tris2D) {
    [int]$a = $t[0]; [int]$b = $t[1]; [int]$c = $t[2]
    [int]$ap = $a + $P; [int]$bp = $b + $P; [int]$cp = $c + $P
    $tris3D.Add([int[]]@($ap, $bp, $cp)) # Top cap (+Z)
    $tris3D.Add([int[]]@($a, $c, $b))     # Bottom cap (-Z)
}
foreach ($be in $boundaryEdges) {
    [int]$a0 = $be[0]; [int]$b0 = $be[1]
    [int]$a1 = $a0 + $P; [int]$b1 = $b0 + $P
    $tris3D.Add([int[]]@($a0, $b0, $b1))
    $tris3D.Add([int[]]@($a0, $b1, $a1))
}

# Manifold & Volume Verification
$edgeCount3D = @{}
$signedVol6 = 0.0
function Get-Vec3([int]$vid) {
    if ($vid -lt $P) { $xy = $pts[$vid]; return @($xy[0], $xy[1], 0.0) }
    else             { $xy = $pts[$vid - $P]; return @($xy[0], $xy[1], $height) }
}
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

# Write Binary STL (little-endian)
$ms = New-Object System.IO.MemoryStream
$bw = New-Object System.IO.BinaryWriter($ms)
$hdr = [System.Text.Encoding]::ASCII.GetBytes("DIY Amp Rev 7.2 Corner Pillar R15 134mm (3mm Acrylic)".PadRight(80, ' '))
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
$massPetg100 = $volCm3 * 1.27
$massPetgPrint = $volCm3 * 0.65  # ~4 walls + 25-30% infill realistic estimate
$fileBytes = (Get-Item $OutPath).Length
$status = if ($openEdges -eq 0 -and $nonManifold -eq 0 -and $volCm3 -gt 0) { "PASS" } else { "FAIL" }

Write-Output ("STL_AUDIT: {0} | Triangles={1} | OpenEdges={2} | NonManifold={3} | BBox=23.0x23.0x134.0mm | Vol={4:F2} cm3 | EstMass(Print4Walls)={5:F1}g/pc ({6:F1}g x4) | Bytes={7}" -f $status, $tris3D.Count, $openEdges, $nonManifold, $volCm3, $massPetgPrint, ($massPetgPrint * 4), $fileBytes)
