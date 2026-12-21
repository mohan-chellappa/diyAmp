# TPA3118 PBTL Mono Digital Amplifier Board 1X60W 12V-24V

**SKU**: 51968  
**Vendor**: [robu.in](https://robu.in/product/tpa3118-pbtl-mono-digital-amplifier-board-1x60w-12v-24v-power-amplifier-module/)  
**Price**: ₹ 139.00  
**Role in DIY 5.1 Amp**: Dedicated Subwoofer Power Amplifier (High-Current Bass Drive)

---

## 1. Specifications

| Parameter | Value |
| :--- | :--- |
| **Amplifier Chip** | Texas Instruments TPA3118 Class-D |
| **Channel Mode** | PBTL (Parallel Bridge-Tied Load) Mono |
| **Output Power** | 1 × 60W Max (@ 24V into 4Ω / 2Ω) |
| **Operating Voltage** | 4.5V to 24V DC (Optimized for 24V Mean Well Rail) |
| **Applicable Speaker Impedance** | 2Ω to 8Ω (Ideal for heavy 4Ω subwoofers) |
| **Audio Input** | Single-ended Mono Analog Line-In |
| **Dimensions** | 46 mm × 35 mm × 11 mm |
| **Thermal Dissipation** | Bottom copper ground plane pad (low heat, compact) |

---

## 2. Why PBTL Mode is Ideal for Subwoofers

In PBTL (*Parallel Bridge-Tied Load*) mode:
1. Both stereo channels inside the TPA3118 chip are paralleled together.
2. This doubles the current capability of the output MOSFETs.
3. Allows effortless drive into low-impedance subwoofer drivers ($2\Omega\text{ to }4\Omega$) without thermal throttling or bass clipping.
4. Frees up the other 3 stereo XH-M562 boards to handle Front L/R, Center Voice, Center Midrange, and Surrounds cleanly.

---

## 3. Wiring Connections

```
    TPA3118 PBTL Mono Board
  ┌────────────────────────────────────────┐
  │ [Power IN: VCC (+24V)] ◄── From WAGO Red Rail
  │ [Power IN: GND (0V)]   ◄── From WAGO Black Rail
  │                                        │
  │ [Audio IN: Signal (+)] ◄── From ESP32 Sub-Bass Output
  │ [Audio IN: GND (-)]    ◄── From Audio Signal Ground
  │                                        │
  │ [Speaker OUT: (+)]     ──► Subwoofer (+) Terminal
  │ [Speaker OUT: (-)]     ──► Subwoofer (-) Terminal
  └────────────────────────────────────────┘
```
