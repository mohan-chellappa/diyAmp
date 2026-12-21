# Rev 6.3 (205 x 180 x 150 mm) 1:1 Metric DXF Fabrication Pack Generator
# Standard AutoCAD R12 (AC1009) ASCII DXF in Millimeters ($INSUNITS = 4)
# Supports PortalClean mode (Layer 0 only, zero TEXT, zero construction lines) for HyperFabs / Robu.in!
param(
    [string]$OutDir = "D:\Documents\DIY Amp\dxf\rev6"
)

$ErrorActionPreference = "Stop"
if (-not (Test-Path $OutDir)) {
    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
}

class DxfWriter {
    [System.Text.StringBuilder]$sb
    [string]$layer
    [double]$ox
    [double]$oy
    [int]$entityCount
    [bool]$portalClean

    DxfWriter([bool]$portalClean) {
        $this.sb = [System.Text.StringBuilder]::new()
        $this.portalClean = $portalClean
        $this.layer = if ($portalClean) { "0" } else { "CUT_OUTLINE" }
        $this.ox = 0.0
        $this.oy = 0.0
        $this.entityCount = 0
        $this.WriteHeader()
    }

    [void]SetOrigin([double]$x, [double]$y) {
        $this.ox = $x
        $this.oy = $y
    }

    [void]SetLayer([string]$l) {
        if ($this.portalClean) {
            if ($l -eq "DADO_GROOVE" -or $l -eq "ENGRAVE_TEXT") {
                $this.layer = "__SKIP__"
            } else {
                $this.layer = "0"
            }
        } else {
            $this.layer = $l
        }
    }

    [string]Fmt([double]$v) {
        return [string]::Format([System.Globalization.CultureInfo]::InvariantCulture, "{0:F3}", $v)
    }

    [void]WriteHeader() {
        $nl = "`r`n"
        $this.sb.Append("0${nl}SECTION${nl}2${nl}HEADER${nl}9${nl}`$ACADVER${nl}1${nl}AC1009${nl}9${nl}`$INSUNITS${nl}70${nl}4${nl}9${nl}`$MEASUREMENT${nl}70${nl}1${nl}0${nl}ENDSEC${nl}") | Out-Null
        $this.sb.Append("0${nl}SECTION${nl}2${nl}TABLES${nl}") | Out-Null
        $this.sb.Append("0${nl}TABLE${nl}2${nl}LTYPE${nl}70${nl}2${nl}") | Out-Null
        $this.sb.Append("0${nl}LTYPE${nl}2${nl}CONTINUOUS${nl}70${nl}0${nl}3${nl}Solid line${nl}72${nl}65${nl}73${nl}0${nl}40${nl}0.0${nl}") | Out-Null
        $this.sb.Append("0${nl}LTYPE${nl}2${nl}DASHED${nl}70${nl}0${nl}3${nl}Dashed line${nl}72${nl}65${nl}73${nl}2${nl}40${nl}8.0${nl}49${nl}4.0${nl}49${nl}-4.0${nl}") | Out-Null
        $this.sb.Append("0${nl}ENDTAB${nl}") | Out-Null
        if ($this.portalClean) {
            $this.sb.Append("0${nl}TABLE${nl}2${nl}LAYER${nl}70${nl}1${nl}") | Out-Null
            $this.sb.Append("0${nl}LAYER${nl}2${nl}0${nl}70${nl}0${nl}62${nl}7${nl}6${nl}CONTINUOUS${nl}") | Out-Null
        } else {
            $this.sb.Append("0${nl}TABLE${nl}2${nl}LAYER${nl}70${nl}7${nl}") | Out-Null
            $this.sb.Append("0${nl}LAYER${nl}2${nl}0${nl}70${nl}0${nl}62${nl}7${nl}6${nl}CONTINUOUS${nl}") | Out-Null
            $this.sb.Append("0${nl}LAYER${nl}2${nl}CUT_OUTLINE${nl}70${nl}0${nl}62${nl}1${nl}6${nl}CONTINUOUS${nl}") | Out-Null
            $this.sb.Append("0${nl}LAYER${nl}2${nl}CUT_INNER${nl}70${nl}0${nl}62${nl}5${nl}6${nl}CONTINUOUS${nl}") | Out-Null
            $this.sb.Append("0${nl}LAYER${nl}2${nl}HOLES_DRILL${nl}70${nl}0${nl}62${nl}3${nl}6${nl}CONTINUOUS${nl}") | Out-Null
            $this.sb.Append("0${nl}LAYER${nl}2${nl}SLOTS${nl}70${nl}0${nl}62${nl}6${nl}6${nl}CONTINUOUS${nl}") | Out-Null
            $this.sb.Append("0${nl}LAYER${nl}2${nl}DADO_GROOVE${nl}70${nl}0${nl}62${nl}2${nl}6${nl}DASHED${nl}") | Out-Null
            $this.sb.Append("0${nl}LAYER${nl}2${nl}ENGRAVE_TEXT${nl}70${nl}0${nl}62${nl}4${nl}6${nl}CONTINUOUS${nl}") | Out-Null
        }
        $this.sb.Append("0${nl}ENDTAB${nl}0${nl}ENDSEC${nl}") | Out-Null
        $this.sb.Append("0${nl}SECTION${nl}2${nl}BLOCKS${nl}0${nl}ENDSEC${nl}") | Out-Null
        $this.sb.Append("0${nl}SECTION${nl}2${nl}ENTITIES${nl}") | Out-Null
    }

    [void]AddLine([double]$x1, [double]$y1, [double]$x2, [double]$y2) {
        if ($this.layer -eq "__SKIP__") { return }
        $nl = "`r`n"
        $this.sb.Append("0${nl}LINE${nl}8${nl}$($this.layer)${nl}10${nl}$($this.Fmt($x1 + $this.ox))${nl}20${nl}$($this.Fmt($y1 + $this.oy))${nl}30${nl}0.000${nl}11${nl}$($this.Fmt($x2 + $this.ox))${nl}21${nl}$($this.Fmt($y2 + $this.oy))${nl}31${nl}0.000${nl}") | Out-Null
        $this.entityCount++
    }

    [void]AddCircle([double]$cx, [double]$cy, [double]$d) {
        if ($this.layer -eq "__SKIP__") { return }
        $nl = "`r`n"
        $r = $d / 2.0
        $this.sb.Append("0${nl}CIRCLE${nl}8${nl}$($this.layer)${nl}10${nl}$($this.Fmt($cx + $this.ox))${nl}20${nl}$($this.Fmt($cy + $this.oy))${nl}30${nl}0.000${nl}40${nl}$($this.Fmt($r))${nl}") | Out-Null
        $this.entityCount++
    }

    [void]AddArc([double]$cx, [double]$cy, [double]$r, [double]$a1, [double]$a2) {
        if ($this.layer -eq "__SKIP__") { return }
        $nl = "`r`n"
        $this.sb.Append("0${nl}ARC${nl}8${nl}$($this.layer)${nl}10${nl}$($this.Fmt($cx + $this.ox))${nl}20${nl}$($this.Fmt($cy + $this.oy))${nl}30${nl}0.000${nl}40${nl}$($this.Fmt($r))${nl}50${nl}$($this.Fmt($a1))${nl}51${nl}$($this.Fmt($a2))${nl}") | Out-Null
        $this.entityCount++
    }

    [void]AddRect([double]$x, [double]$y, [double]$w, [double]$h) {
        $this.AddLine($x, $y, $x + $w, $y)
        $this.AddLine($x + $w, $y, $x + $w, $y + $h)
        $this.AddLine($x + $w, $y + $h, $x, $y + $h)
        $this.AddLine($x, $y + $h, $x, $y)
    }

    [void]AddRoundRect([double]$x, [double]$y, [double]$w, [double]$h, [double]$r) {
        if ($r -le 0.01) { $this.AddRect($x, $y, $w, $h); return }
        $this.AddLine($x + $r, $y, $x + $w - $r, $y)
        $this.AddArc($x + $w - $r, $y + $r, $r, 270.0, 360.0)
        $this.AddLine($x + $w, $y + $r, $x + $w, $y + $h - $r)
        $this.AddArc($x + $w - $r, $y + $h - $r, $r, 0.0, 90.0)
        $this.AddLine($x + $w - $r, $y + $h, $x + $r, $y + $h)
        $this.AddArc($x + $r, $y + $h - $r, $r, 90.0, 180.0)
        $this.AddLine($x, $y + $h - $r, $x, $y + $r)
        $this.AddArc($x + $r, $y + $r, $r, 180.0, 270.0)
    }

    # True stadium/obround slot centered at (cx, cy) with overall width w and height h
    [void]AddSlot([double]$cx, [double]$cy, [double]$w, [double]$h) {
        if ($w -gt $h) {
            $r = $h / 2.0
            $half = ($w - $h) / 2.0
            $this.AddLine($cx - $half, $cy - $r, $cx + $half, $cy - $r)
            $this.AddArc($cx + $half, $cy, $r, 270.0, 90.0)
            $this.AddLine($cx + $half, $cy + $r, $cx - $half, $cy + $r)
            $this.AddArc($cx - $half, $cy, $r, 90.0, 270.0)
        } else {
            $r = $w / 2.0
            $half = ($h - $w) / 2.0
            $this.AddLine($cx - $r, $cy - $half, $cx - $r, $cy + $half)
            $this.AddArc($cx, $cy + $half, $r, 0.0, 180.0)
            $this.AddLine($cx + $r, $cy + $half, $cx + $r, $cy - $half)
            $this.AddArc($cx, $cy - $half, $r, 180.0, 360.0)
        }
    }

    [void]AddText([double]$x, [double]$y, [double]$h, [string]$txt) {
        if ($this.layer -eq "__SKIP__") { return }
        $nl = "`r`n"
        $this.sb.Append("0${nl}TEXT${nl}8${nl}$($this.layer)${nl}10${nl}$($this.Fmt($x + $this.ox))${nl}20${nl}$($this.Fmt($y + $this.oy))${nl}30${nl}0.000${nl}40${nl}$($this.Fmt($h))${nl}1${nl}$txt${nl}") | Out-Null
        $this.entityCount++
    }

    [void]Save([string]$path) {
        $nl = "`r`n"
        $this.sb.Append("0${nl}ENDSEC${nl}0${nl}EOF${nl}") | Out-Null
        [System.IO.File]::WriteAllText($path, $this.sb.ToString(), [System.Text.Encoding]::ASCII)
    }
}

# ============================================================================
# PANEL BUILDER FUNCTIONS (ALL COORDINATES IN TRUE 1:1 MILLIMETERS, Y-UP!)
# Convention for Horizontal Plates: Front Edge = Y=0, Rear Edge = Y=Depth
# ============================================================================

function Draw-AluTopRoofInner([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    # Front-Middle 100 x 52 mm Smoked Acrylic Top Viewing Window Cutout (X=52.5..152.5, Y=40..92)
    $d.SetLayer("CUT_INNER")
    $d.AddRoundRect(52.5, 40.0, 100.0, 52.0, 3.0)

    # 4x Corner M4 Screws into 15 mm Front & Back Wood Walls
    $d.SetLayer("HOLES_DRILL")
    foreach ($pt in @(@(12.0, 7.5), @(193.0, 7.5), @(12.0, 172.5), @(193.0, 172.5))) {
        $d.AddCircle($pt[0], $pt[1], 4.2)
    }
    # 4x M3 clearance holes (84 x 29 mm C-C) for INVERTED 100x41x8 mm heatsink inside under roof
    foreach ($pt in @(@(60.5, 119.0), @(144.5, 119.0), @(60.5, 148.0), @(144.5, 148.0))) {
        $d.AddCircle($pt[0], $pt[1], 3.4)
    }

    $d.SetLayer("DADO_GROOVE")
    $d.AddRect(15.0, 15.0, 175.0, 150.0)
    $d.AddRect(52.5, 113.0, 100.0, 41.0)
}

function Draw-AluTopRoof([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.SetLayer("CUT_OUTLINE")
    $d.AddRoundRect(0, 0, 205.0, 180.0, 3.0)
    Draw-AluTopRoofInner $d $ox $oy
    $d.SetLayer("ENGRAVE_TEXT")
    $d.AddText(8.0, -9.0, 4.0, "01 ALU TOP ROOF 205x180x3mm SOLID (HS 100x41x8 INVERTED, FRONT=Y0)")
}

function Draw-AluBottomFloorInner([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.SetLayer("DADO_GROOVE")
    $d.AddRect(4.0, 4.0, 175.0, 150.0)

    # 4x Plumb M3 Base Standoff Holes (141.0 x 106.0 mm C-C: X=21/162, Y=16/122)
    $d.SetLayer("HOLES_DRILL")
    foreach ($pt in @(@(21.0, 16.0), @(162.0, 16.0), @(21.0, 122.0), @(162.0, 122.0))) {
        $d.AddCircle($pt[0], $pt[1], 3.2)
    }
}

function Draw-AluBottomFloor([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.SetLayer("CUT_OUTLINE")
    $d.AddRect(0, 0, 183.0, 158.0)
    Draw-AluBottomFloorInner $d $ox $oy
    $d.SetLayer("ENGRAVE_TEXT")
    $d.AddText(5.0, -9.0, 4.0, "02 ALU BOTTOM FLOOR 183x158x3mm (141x106 M3 GRID)")
}

function Draw-WoodFrontWall([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.SetLayer("CUT_OUTLINE")
    $d.AddRect(0, 0, 205.0, 133.0)

    # 4.3" Touch LCD Cutout (116 x 79 mm centered vertically Y=27..106, X=24..140)
    $d.SetLayer("CUT_INNER")
    $d.AddRoundRect(24.0, 27.0, 116.0, 79.0, 2.0)

    # Front Volume ROTARY ENCODER (HW-040/KY-040) Shaft Hole (X=168, Y=66.5 -> 7.2 thru)
    $d.SetLayer("HOLES_DRILL")
    $d.AddCircle(168.0, 66.5, 7.2)

    # Rear Encoder Pocket (34 x 22 mm, 10 mm deep) + 3.2 mm Side Window Grooves + 3.2 mm Bottom Floor Dado
    $d.SetLayer("DADO_GROOVE")
    $d.AddRect(151.0, 55.5, 34.0, 22.0)
    $d.AddRect(5.9, 62.0, 3.2, 71.0)    # Left 3.0 mm Acrylic window vertical groove (4 mm deep)
    $d.AddRect(195.9, 62.0, 3.2, 71.0)  # Right 3.0 mm Acrylic window vertical groove (4 mm deep)
    $d.AddRect(11.0, 6.0, 183.0, 3.2)   # Bottom recessed 3 mm Alu floor dado (4 mm deep)

    $d.SetLayer("ENGRAVE_TEXT")
    $d.AddText(5.0, -9.0, 4.0, "03 WOOD FRONT WALL 205x133x15mm (LCD + HW-040 + 3.2 GROOVE)")
}

function Draw-WoodBackFrame([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.SetLayer("CUT_OUTLINE")
    $d.AddRect(0, 0, 205.0, 133.0)

    # Center Opening (149 x 89 mm) behind the 165 x 105 mm Smoked Acrylic Rear I/O Insert Plate
    $d.SetLayer("CUT_INNER")
    $d.AddRect(28.0, 22.0, 149.0, 89.0)

    # 3.2 mm Side Window Grooves + Bottom Floor Dado + 165 x 105 Rear Acrylic Overlap Guide
    $d.SetLayer("DADO_GROOVE")
    $d.AddRect(20.0, 14.0, 165.0, 105.0)
    $d.AddRect(5.9, 62.0, 3.2, 71.0)
    $d.AddRect(195.9, 62.0, 3.2, 71.0)
    $d.AddRect(11.0, 6.0, 183.0, 3.2)

    # 6x Pilot holes (Ø2.5 mm) for Rear Acrylic Plate wood screws
    $d.SetLayer("HOLES_DRILL")
    foreach ($pt in @(@(24.0, 18.0), @(102.5, 18.0), @(181.0, 18.0), @(24.0, 115.0), @(102.5, 115.0), @(181.0, 115.0))) {
        $d.AddCircle($pt[0], $pt[1], 2.5)
    }

    $d.SetLayer("ENGRAVE_TEXT")
    $d.AddText(5.0, -9.0, 4.0, "04 WOOD BACK FRAME 205x133x15mm (3mm ACRYLIC INSERT)")
}

function Draw-WoodSideLeft([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.SetLayer("CUT_OUTLINE")
    $d.AddRect(0, 0, 150.0, 62.0)

    # Flush JL V09 BT/USB/IR Cutout (107 x 27 mm centered X=21.5..128.5, Y=17.5..44.5)
    $d.SetLayer("CUT_INNER")
    $d.AddRect(21.5, 17.5, 107.0, 27.0)

    # 2x JL V09 Mounting Ear Pilot Holes (116 mm C-C)
    $d.SetLayer("HOLES_DRILL")
    $d.AddCircle(17.0, 31.0, 2.5)
    $d.AddCircle(133.0, 31.0, 2.5)

    # Top Groove (3.2 W x 4 mm deep) + Bottom Floor Dado (3.2 W x 4 mm deep)
    $d.SetLayer("DADO_GROOVE")
    $d.AddRect(0, 58.0, 150.0, 4.0) # 3.2 mm centered groove along top edge (4 mm deep)
    $d.AddRect(0, 6.0, 150.0, 3.2)  # Bottom floor dado

    $d.SetLayer("ENGRAVE_TEXT")
    $d.AddText(3.0, -9.0, 4.0, "05 WOOD LEFT PLINTH 150x62x15mm (JL V09 + 3.2 GROOVE)")
}

function Draw-WoodSideRight([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.SetLayer("CUT_OUTLINE")
    $d.AddRect(0, 0, 150.0, 62.0)

    $d.SetLayer("DADO_GROOVE")
    $d.AddRect(0, 58.0, 150.0, 4.0) # 3.2 mm centered groove along top edge (4 mm deep)
    $d.AddRect(0, 6.0, 150.0, 3.2)

    $d.SetLayer("ENGRAVE_TEXT")
    $d.AddText(3.0, -9.0, 4.0, "06 WOOD RIGHT PLINTH 150x62x15mm (3.2 GROOVE)")
}

function Draw-PcRearIOInner([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    # 6x Corner/Edge Mounting Screw Holes (Ø3.5 mm)
    $d.SetLayer("HOLES_DRILL")
    foreach ($pt in @(@(4.0, 4.0), @(82.5, 4.0), @(161.0, 4.0), @(4.0, 101.0), @(82.5, 101.0), @(161.0, 101.0))) {
        $d.AddCircle($pt[0], $pt[1], 3.5)
    }

    # ROW 1 (Top Y=83): 4 Binding Post Pairs = 8x Ø8.0 mm (FL, FR, SL, SR)
    foreach ($px in @(20.0, 57.0, 94.0, 131.0)) {
        $d.AddCircle($px, 83.0, 8.0)
        $d.AddCircle($px + 15.0, 83.0, 8.0)
    }

    # ROW 2 (Mid Y=55): 3 Binding Post Pairs = 6x Ø8.0 mm (C-VOICE, C-BODY, SUB)
    foreach ($px in @(34.0, 75.0, 116.0)) {
        $d.AddCircle($px, 55.0, 8.0)
        $d.AddCircle($px + 15.0, 55.0, 8.0)
    }

    # ROW 3 (Bottom Y=25): GX16-4 (Ø16.2), KCD4 Rocker (28.5x21.5), 3.5mm AUX (Ø6.2), USB-C
    $d.AddCircle(32.0, 25.0, 16.2)
    $d.AddCircle(118.0, 25.0, 6.2)
    $d.AddCircle(138.0, 25.0, 2.7)
    $d.AddCircle(150.0, 25.0, 2.7)

    $d.SetLayer("CUT_INNER")
    $d.AddRect(64.0, 14.25, 28.5, 21.5)

    $d.SetLayer("SLOTS")
    $d.AddSlot(144.0, 25.0, 10.0, 4.0)
}

function Draw-PcRearIO([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.SetLayer("CUT_OUTLINE")
    $d.AddRoundRect(0, 0, 165.0, 105.0, 2.0)
    Draw-PcRearIOInner $d $ox $oy
    $d.SetLayer("ENGRAVE_TEXT")
    $d.AddText(3.0, -9.0, 4.0, "07 ACRYLIC REAR I/O PLATE 165x105x3mm")
}

function Draw-PcSideWindow([DxfWriter]$d, [double]$ox, [double]$oy, [string]$label) {
    $d.SetOrigin($ox, $oy)
    $d.SetLayer("CUT_OUTLINE")
    $d.AddRect(0, 0, 158.0, 72.0)
    $d.SetLayer("ENGRAVE_TEXT")
    $d.AddText(3.0, -9.0, 4.0, $label)
}

function Draw-PcTopWindow([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.SetLayer("CUT_OUTLINE")
    $d.AddRoundRect(0, 0, 108.0, 60.0, 3.0)
    $d.SetLayer("ENGRAVE_TEXT")
    $d.AddText(2.0, -9.0, 4.0, "08C ACRYLIC TOP VIEW WINDOW 108x60x3mm")
}

function Draw-InternalTopTierInner([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    # 4x Plumb Corner M3 Standoff Holes (141.0 x 106.0 mm C-C: X=7/148, Y=7/113)
    $d.SetLayer("HOLES_DRILL")
    foreach ($pt in @(@(7.0, 7.0), @(148.0, 7.0), @(7.0, 113.0), @(148.0, 113.0))) {
        $d.AddCircle($pt[0], $pt[1], 3.2)
    }

    # Wire Pass-Through Holes: H1/H2 (Ø10 at Y_dxf=58), H3/H4 (Ø12 at Y_dxf=36)
    $d.AddCircle(56.0, 58.0, 10.0)
    $d.AddCircle(88.0, 58.0, 10.0)
    $d.AddCircle(56.0, 36.0, 12.0)
    $d.AddCircle(88.0, 36.0, 12.0)

    # Laser Screw Slots (3.5 mm wide/tall for M3 tolerance) & Vertical L-Pad Slot
    $d.SetLayer("SLOTS")
    # 6x XH-M562 M3 Screw Slots (3.5 W x 7.0 H at Y_dxf = 90.0; user-verified X positions)
    foreach ($sx in @(38.65, 57.15, 68.15, 86.65, 97.65, 116.15)) {
        $d.AddSlot($sx, 90.0, 3.5, 7.0)
    }
    # 4x TPA3118 Horizontal M3 Screw Slots (8.0 W x 3.5 H at Y_dxf = 61.5 & 33.5)
    foreach ($pt in @(@(108.0, 61.5), @(146.0, 61.5), @(108.0, 33.5), @(146.0, 33.5))) {
        $d.AddSlot($pt[0], $pt[1], 8.0, 3.5)
    }
    # Vertical L-Pad Card Slot (75.5 W x 2.0 H centered at X=77.5, Y_dxf=77.0)
    $d.AddRect(39.75, 76.0, 75.5, 2.0)
    # 4x Zip-Tie Anchor Slots for 2x Flat 4700uF Caps (3.5 W x 2.0 H at Y_dxf=70 & 28)
    foreach ($pt in @(@(16.0, 70.0), @(31.0, 70.0), @(16.0, 28.0), @(31.0, 28.0))) {
        $d.AddRect($pt[0] - 1.75, $pt[1] - 1.0, 3.5, 2.0)
    }
    # 2x Rear Convection & Sub Speaker Wire Slots V1/V2 (16 x 7 at Y_dxf=94.5)
    $d.AddSlot(23.0, 94.5, 16.0, 7.0)
    $d.AddSlot(134.0, 94.5, 16.0, 7.0)
}

function Draw-InternalTopTier([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.SetLayer("CUT_OUTLINE")
    $d.AddRoundRect(0, 0, 155.0, 120.0, 3.0)
    Draw-InternalTopTierInner $d $ox $oy
    $d.SetLayer("ENGRAVE_TEXT")
    $d.AddText(3.0, -9.0, 4.0, "09 INTERNAL TOP TIER 155x120x3mm (3.5 SLOTS)")
}

function Draw-InternalBottomTierInner([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    # 4x Plumb Corner M3 Standoff Holes (141.0 x 106.0 mm C-C: X=12/153, Y=7/113 — 100% PLUMB)
    $d.SetLayer("HOLES_DRILL")
    foreach ($pt in @(@(12.0, 7.0), @(153.0, 7.0), @(12.0, 113.0), @(153.0, 113.0))) {
        $d.AddCircle($pt[0], $pt[1], 3.2)
    }

    $d.SetLayer("SLOTS")
    # 4x CS1..CS4 100x45 DAC Carrier Slots (8.0 W x 3.5 H)
    foreach ($pt in @(@(28.0, 98.0), @(120.0, 98.0), @(28.0, 61.0), @(120.0, 61.0))) {
        $d.AddSlot($pt[0], $pt[1], 8.0, 3.5)
    }
    # 2x XS1..XS2 XL4015 5V Buck Slots (3.5 W x 8.0 H)
    $d.AddSlot(145.5, 92.0, 3.5, 8.0)
    $d.AddSlot(145.5, 46.0, 3.5, 8.0)
    # 2x MX1..MX2 Auto-Mix/B0505S Slots (6.0 W x 3.5 H)
    $d.AddSlot(28.0, 124.0, 6.0, 3.5)
    $d.AddSlot(60.0, 124.0, 6.0, 3.5)
    # 2x AD1..AD2 PCM1808 ADC Slots (6.0 W x 3.5 H)
    $d.AddSlot(76.0, 124.0, 6.0, 3.5)
    $d.AddSlot(103.0, 124.0, 6.0, 3.5)
    # 4x ES1..ES4 ESP32 Anchor Slots (6.0 W x 3.5 H)
    foreach ($pt in @(@(26.0, 18.0), @(69.0, 18.0), @(86.0, 20.0), @(128.0, 20.0))) {
        $d.AddSlot($pt[0], $pt[1], 6.0, 3.5)
    }
}

function Draw-InternalBottomTier([DxfWriter]$d, [double]$ox, [double]$oy) {
    $d.SetOrigin($ox, $oy)
    $d.SetLayer("CUT_OUTLINE")
    $d.AddRoundRect(0, 0, 165.0, 140.0, 3.0)
    Draw-InternalBottomTierInner $d $ox $oy
    $d.SetLayer("ENGRAVE_TEXT")
    $d.AddText(3.0, -9.0, 4.0, "10 INTERNAL BOTTOM TIER 165x140x3mm (3.5 SLOTS)")
}

# ============================================================================
# TABBED SINGLE-JOB SHEETS (1 CLOSED OUTER LOOP + 2.0 mm SEPARATION SLOTS)
# ============================================================================
function Draw-TabbedAcrylic6Plates([DxfWriter]$d) {
    $d.SetOrigin(0, 0)
    $d.SetLayer("CUT_OUTLINE")

    # Single continuous 10-segment closed outer perimeter around all 6 plates (325 x 309 mm)
    $d.AddLine(0.0,   0.0,   325.0, 0.0)
    $d.AddLine(325.0, 0.0,   325.0, 146.0)
    $d.AddLine(325.0, 146.0, 322.0, 146.0)
    $d.AddLine(322.0, 146.0, 322.0, 268.0)
    $d.AddLine(322.0, 268.0, 167.0, 268.0)
    $d.AddLine(167.0, 268.0, 167.0, 247.0)
    $d.AddLine(167.0, 247.0, 108.0, 247.0)
    $d.AddLine(108.0, 247.0, 108.0, 309.0)
    $d.AddLine(108.0, 309.0, 0.0,   309.0)
    $d.AddLine(0.0,   309.0, 0.0,   0.0)

    # 10 closed 2.0 mm separation slots leaving 2.5 mm breakaway tabs inward from corners
    $d.AddRect(2.5,    140.0, 78.75,  2.0)   # Horiz A1 left (Bottom Tier | Rear I/O)
    $d.AddRect(83.75,  140.0, 78.75,  2.0)   # Horiz A1 right
    $d.AddRect(2.5,    247.0, 103.0,  2.0)   # Horiz A2 (Rear I/O | Top Window)
    $d.AddRect(169.5,  72.0,  75.25,  2.0)   # Horiz B1 left (Left Win | Right Win)
    $d.AddRect(247.25, 72.0,  75.25,  2.0)   # Horiz B1 right
    $d.AddRect(169.5,  146.0, 73.75,  2.0)   # Horiz B2 left (Right Win | Top Tier)
    $d.AddRect(245.75, 146.0, 73.75,  2.0)   # Horiz B2 right
    $d.AddRect(165.0,  2.5,   2.0,    68.5)  # Vert spine bottom
    $d.AddRect(165.0,  75.0,  2.0,    64.0)  # Vert spine middle
    $d.AddRect(165.0,  149.0, 2.0,    95.5)  # Vert spine upper

    # Internal cutouts/holes/slots placed at each plate's exact nested origin
    Draw-InternalBottomTierInner $d 0.0   0.0
    Draw-PcRearIOInner           $d 0.0   142.0
    Draw-InternalTopTierInner    $d 167.0 148.0
}

function Draw-TabbedAluminum2Plates([DxfWriter]$d) {
    $d.SetOrigin(0, 0)
    $d.SetLayer("CUT_OUTLINE")

    # Single continuous 6-segment closed outer perimeter around Roof (205x180) + Floor (183x158)
    $d.AddLine(0.0,   0.0,   205.0, 0.0)
    $d.AddLine(205.0, 0.0,   205.0, 180.0)
    $d.AddLine(205.0, 180.0, 183.0, 180.0)
    $d.AddLine(183.0, 180.0, 183.0, 340.0)
    $d.AddLine(183.0, 340.0, 0.0,   340.0)
    $d.AddLine(0.0,   340.0, 0.0,   0.0)

    # 2 closed 2.0 mm separation slots at Y=180..182 (2.0 mm breakaway tabs at X=0..2, 90.5..92.5, 181..183)
    $d.AddRect(2.0,  180.0, 88.5, 2.0)
    $d.AddRect(92.5, 180.0, 88.5, 2.0)

    Draw-AluTopRoofInner     $d 0.0 0.0
    Draw-AluBottomFloorInner $d 0.0 182.0
}

# ============================================================================
# EXPORT INDIVIDUAL & MASTER DXF FILES
# ============================================================================
$summary = @()

function Export-Single([string]$name, [bool]$portalClean, [scriptblock]$drawBlock) {
    $d = [DxfWriter]::new($portalClean)
    & $drawBlock $d
    $full = Join-Path $OutDir $name
    $d.Save($full)
    $script:summary += [PSCustomObject]@{ File = $name; PortalClean = $portalClean; Entities = $d.entityCount; Bytes = (Get-Item $full).Length }
}

# Laser-Cut Acrylic & Aluminum Individual Files (PortalClean = $true)
Export-Single "01_ALU_TOP_ROOF_205x180x3mm.dxf"            $true  { param($d) Draw-AluTopRoof $d 0 0 }
Export-Single "02_ALU_BOTTOM_FLOOR_183x158x3mm.dxf"        $true  { param($d) Draw-AluBottomFloor $d 0 0 }
Export-Single "07_PC_REAR_IO_PLATE_165x105x4mm.dxf"        $true  { param($d) Draw-PcRearIO $d 0 0 }
Export-Single "08_PC_WINDOWS_SIDES_AND_TOP_4mm.dxf"        $true  { param($d)
    Draw-PcSideWindow $d 0 0 "08A"
    Draw-PcSideWindow $d 170 0 "08B"
    Draw-PcTopWindow  $d 340 0
}
Export-Single "09_PC_INTERNAL_TOP_TIER_155x120x3mm.dxf"    $true  { param($d) Draw-InternalTopTier $d 0 0 }
Export-Single "10_PC_INTERNAL_BOTTOM_TIER_165x140x3mm.dxf" $true  { param($d) Draw-InternalBottomTier $d 0 0 }

# Tabbed Single-Job Laser Sheets (1 Closed Outer Contour, Layer 0, Zero Text!)
Export-Single "TABBED_01_ACRYLIC_3mm_ALL6_PLATES_325x309mm.dxf"  $true { param($d) Draw-TabbedAcrylic6Plates $d }
Export-Single "TABBED_02_ALUMINUM_3mm_ALL2_PLATES_205x340mm.dxf" $true { param($d) Draw-TabbedAluminum2Plates $d }

# Wood Carpenter Files (keep DADO_GROOVE & ENGRAVE_TEXT annotations)
Export-Single "03_WOOD_FRONT_WALL_205x133x15mm.dxf"        $false { param($d) Draw-WoodFrontWall $d 0 0 }
Export-Single "04_WOOD_BACK_FRAME_205x133x15mm.dxf"        $false { param($d) Draw-WoodBackFrame $d 0 0 }
Export-Single "05_WOOD_SIDE_LEFT_PLINTH_150x62x15mm.dxf"   $false { param($d) Draw-WoodSideLeft $d 0 0 }
Export-Single "06_WOOD_SIDE_RIGHT_PLINTH_150x62x15mm.dxf"  $false { param($d) Draw-WoodSideRight $d 0 0 }

# Reference Nested Masters
Export-Single "MASTER_01_ALUMINUM_3mm_SHEET.dxf" $true { param($d)
    Draw-AluTopRoof     $d 10 20
    Draw-AluBottomFloor $d 230 20
}
Export-Single "MASTER_02_SMOKED_PC_SINGLE_SHEET.dxf" $true { param($d)
    Draw-InternalBottomTier $d 10 20
    Draw-InternalTopTier    $d 190 20
    Draw-PcRearIO           $d 360 20
    Draw-PcSideWindow $d 10 180 "08A"
    Draw-PcSideWindow $d 185 180 "08B"
    Draw-PcTopWindow  $d 360 180
}
Export-Single "MASTER_03_WOOD_15mm_CARPENTER_SHEET.dxf" $false { param($d)
    Draw-WoodFrontWall $d 10 20
    Draw-WoodBackFrame $d 235 20
    Draw-WoodSideLeft  $d 10 180
    Draw-WoodSideRight $d 180 180
}

$summary | Format-Table -AutoSize
Write-Host "Generated $($summary.Count) Rev 6.3 DXF files in: $OutDir"
