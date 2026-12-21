# Compiles DIY_AMP_REV72_ASSEMBLY.obj + .mtl into js/rev72_obj_data.js (pure 2D arrays, offline file:/// safe)
$ErrorActionPreference = "Stop"
$RootDir = Split-Path -Parent $PSScriptRoot
$ObjPath = Join-Path $RootDir "dxf\rev7\DIY_AMP_REV72_ASSEMBLY.obj"
$MtlPath = Join-Path $RootDir "dxf\rev7\DIY_AMP_REV72_ASSEMBLY.mtl"
$OutPath = Join-Path $PSScriptRoot "rev72_obj_data.js"

# 1. Parse MTL
$mats = New-Object System.Collections.Generic.List[hashtable]
$matIndex = @{}
$curMat = $null
foreach ($raw in [System.IO.File]::ReadAllLines($MtlPath)) {
    $line = $raw.Trim()
    if ($line -eq "" -or $line.StartsWith("#")) { continue }
    $tok = $line -split "\s+"
    if ($tok[0] -eq "newmtl") {
        $curMat = @{ Name = $tok[1]; R = 180; G = 180; B = 180; A = 1.0 }
        $matIndex[$tok[1]] = $mats.Count
        $mats.Add($curMat)
    } elseif ($curMat -and $tok[0] -eq "Kd") {
        $curMat.R = [int][Math]::Round([double]$tok[1] * 255)
        $curMat.G = [int][Math]::Round([double]$tok[2] * 255)
        $curMat.B = [int][Math]::Round([double]$tok[3] * 255)
    } elseif ($curMat -and $tok[0] -eq "d") {
        $curMat.A = [double]$tok[1]
    }
}

# 2. Parse OBJ
$verts = New-Object System.Collections.Generic.List[string]
$tris  = New-Object System.Collections.Generic.List[string]
$curMatId = 0
$ic = [System.Globalization.CultureInfo]::InvariantCulture
foreach ($raw in [System.IO.File]::ReadAllLines($ObjPath)) {
    $line = $raw.Trim()
    if ($line -eq "" -or $line.StartsWith("#")) { continue }
    $tok = $line -split "\s+"
    if ($tok[0] -eq "v") {
        $x = [Math]::Round([double]$tok[1], 2)
        $y = [Math]::Round([double]$tok[2], 2)
        $z = [Math]::Round([double]$tok[3], 2)
        $verts.Add([string]::Format($ic, "[{0},{1},{2}]", $x, $y, $z))
    } elseif ($tok[0] -eq "usemtl") {
        if ($matIndex.ContainsKey($tok[1])) { $curMatId = $matIndex[$tok[1]] }
    } elseif ($tok[0] -eq "f") {
        $i0 = [int]($tok[1].Split("/")[0]) - 1
        $i1 = [int]($tok[2].Split("/")[0]) - 1
        $i2 = [int]($tok[3].Split("/")[0]) - 1
        $tris.Add("[$i0,$i1,$i2,$curMatId]")
    }
}

$matJson = ($mats | ForEach-Object {
    [string]::Format($ic, '{{name:"{0}",r:{1},g:{2},b:{3},a:{4}}}', $_.Name, $_.R, $_.G, $_.B, $_.A)
}) -join ","

$sb = [System.Text.StringBuilder]::new()
[void]$sb.AppendLine("// Auto-generated from dxf/rev7/DIY_AMP_REV72_ASSEMBLY.obj & .mtl")
[void]$sb.AppendLine("window.REV72_OBJ_DATA = {")
[void]$sb.AppendLine("  mats: [$matJson],")
[void]$sb.AppendLine("  verts: [" + ($verts -join ",") + "],")
[void]$sb.AppendLine("  tris: [" + ($tris -join ",") + "]")
[void]$sb.AppendLine("};")

[System.IO.File]::WriteAllText($OutPath, $sb.ToString(), [System.Text.Encoding]::UTF8)
$bytes = (Get-Item $OutPath).Length
Write-Output ("SYNC_OBJ_JS: PASS | Mats={0} | Verts={1} | Tris={2} | Bytes={3}" -f $mats.Count, $verts.Count, $tris.Count, $bytes)
