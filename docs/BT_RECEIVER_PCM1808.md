# BT Receiver (`JL V09` / `VHM-314`) + `B0505S-1WR3` + `PCM1808` — Verified Wiring Schematic

> **Related Spec:** [PCM1808 24bit SNR Audio Stereo ADC](file:///d:/Documents/DIY%20Amp/PCM1808%2024bit%20SNR%20Audio%20Stereo%20ADC%20Single-Ended%20Analog-Input%20Decoder.md) | [ESP32-S3-Pico (SKU: 1552780)](file:///d:/Documents/DIY%20Amp/esp32.md) | [CIRCUIT_DIAGRAM.html](file:///d:/Documents/DIY%20Amp/CIRCUIT_DIAGRAM.html) | [WIRING_DIAGRAM.html](file:///d:/Documents/DIY%20Amp/WIRING_DIAGRAM.html)

---

## 1. Active Primary Input Module: Salvaged `JL V09` 5V BT / USB / IR Decoder (From Balaji Jhankar Model 1020)

Multimeter-verified native **`5V`** JieLi (`JL`) multi-mode Bluetooth + USB + FM + IR Remote decoder panel (PCB rev `V09`, plug-in White 4-pin & Red 2-pin JST connectors under hot glue; black mounting bezel with 2 screw ears mounted flush into Tier 1 Left wooden side wall).

### Complete Isolated Wiring Circuit (`XL4015 5V` → `B0505S-1WR3` → `JL V09` → `PCM1808`)

```
[ XL4015 Buck (5.00V) ]
   │  Pin 1 (GND) ────────► [ B0505S-1WR3 ] ──► Pin 3 (ISO GND) ──(Black)──► [ Red Pin 1: GND ]
   │  Pin 2 (+5V) ────────► [  1W 1:1 ISO ] ──► Pin 4 (ISO +5V) ──(Red)────► [ Red Pin 2: 5V  ]
   │                        (1kV Galvanic                                           │
   │                         Isolation!)                                    [ JL V09 BT/USB/IR ]
   │                                                                        [  5V Decoder PCB  ]
   │                                                                          │   │   │    │
   │                                            Front Yellow (ANT) ──X (Cap)  │   │   │    │
   │                                                                          │   │   │    │
   │                                                 Blue   (White Pin 4: LO)─┘   │   │
   │                                                 Yellow (White Pin 3: AG)─────┘   │
   │                                                 Orange (White Pin 2: RO)─────────┘
   │                                                   │       │       │
   │                                                   ▼       ▼       ▼
   │                                               [ VINL ] [ GND ] [ VINR ]  ◄── (Shared/Switched w/ 3.5mm AUX)
   │                                               [  PCM1808 24-Bit ADC   ]
   │                                                BCK◄─GPIO15 | LRC◄─GPIO16 | SCKI◄─GPIO2
   │                                                OUT──► Pico GPIO4 + Slave WROOM D35
```

### Verified Wire-by-Wire Pinout Table (`JL V09`)

| Socket & Pin | PCB Silkscreen | Verified Wire Color | Connects To | Critical Rule |
| :---: | :---: | :---: | :--- | :--- |
| **Red Pin 2** | **`5V`** | **Red** | `B0505S-1WR3` **Pin 4 (`+5V Iso Out`)** | Native `5V` only (never `12V`/`24V`) |
| **Red Pin 1** | **`GND`** | **Black** | `B0505S-1WR3` **Pin 3 (`GND Iso Out`)** | **DO NOT tie to Yellow `AG` or main `GND`!** |
| **White Pin 4** | **`LO`** | **Blue** | `PCM1808` **`VINL`** (Left Analog In) | Shielded/twisted with `AG` |
| **White Pin 3** | **`AG`** | **Yellow** *(in white plug)* | `PCM1808` **`GND`** (Audio Ground) | Separate from Black power `GND` (prevents loop/VCOM short) |
| **White Pin 2** | **`RO`** | **Orange** | `PCM1808` **`VINR`** (Right Analog In) | Shielded/twisted with `AG` |
| **Front Pad** | **`ANT`** | **Yellow** *(front soldered)* | **Unconnected (FM Antenna)** | Snip short & cap with heat-shrink so it cannot touch `RO` |

### LED Display Bench Check & Optional Disable Rule
* **Test first on bench** with `B0505S-1WR3` powered at `5.0V` and Bluetooth paused:
  * **If dead silent & `B0505S` stays cool:** Keep the LED display and cover the window with **dark smoked acrylic / tint film** (kills glare while keeping `940 nm` IR remote 100% functional).
  * **If LED multiplexing whine is heard OR `B0505S` runs warm:** Cleanly snip only the **7 horizontal LED display pins** right above the `NEXT / P/P / PREV` buttons (leave the separate **3-legged black IR receiver dome** untouched). Current drops from `~140 mA` to `~35 mA` with zero display whine.

---

## 2. Alternate / Spare Module: `VHM-314` Blackboard Bluetooth 5.0 Decoder

![VHM-314 Blackboard Bluetooth 5.0 Decoder](file:///d:/Documents/DIY%20Amp/image/PROJECT/vhm314_bluetooth_5_decoder.jpg)

* **VHM-314 Jacks & Pads:** `3.5mm` Stereo Line-Out Jack + `L / G / R` solder pads | Micro-USB `5V` Power In + `BAT (-/+)` `3.7V–5V` pads. Keep as drop-in spare if needed.

---

## 3. 10-Point Reference Summary
1. **Purpose:** Add Bluetooth music input to a DIY amp. Use `PCM1808` only to digitize *true* analog sources, not to re-digitize Bluetooth audio when avoidable.
2. **BT Options:** **`MH-M18`** = Bluetooth 4.2, `5V`, `L/R` analog pads, `MUTE` pin. **`XY-WRBT`** = Bluetooth 5.0, `3.7V–24V` DC, `3.5mm` stereo output, `≥ 90 dB` SNR — better for amp use.
3. **PCM1808:** 24-bit stereo ADC, single-ended analog in, up to `96 kHz`, outputs digital audio via `I2S / Left-Justified`.
4. **Standard 2-Channel Path:** `Phone → BT Module → Amp Input` directly. Keep `PCM1808` on a separate AUX path.
5. **Why Avoid Analog Re-Digitization:** BT module already outputs analog. `PCM1808` converts analog back to digital, forcing another DAC conversion (extra noise/latency).
6. **If Chaining Analog BT into `PCM1808` (for Active 6-Ch Crossovers):** `XY-WRBT L → PCM1808 VINL`, `R → VINR`, `GND → GND`. Power BT module from clean `5V`, `PCM1808` from `3.3V/5V`. Do not share noisy `24V` amp supply.
7. **ESP32-S3 Note:** `ESP32-S3` (`SKU: 1552780` & `Model 28141`) has **Bluetooth 5 LE only**, no Classic Bluetooth (`BR/EDR`), so it cannot do `A2DP` music itself. An external BT module handles music reception.
8. **Grounding:** Common-ground both modules. Ground-loop hum is the most common issue—add a ground-loop isolator or isolated `5V–5V` DC-DC (`B0505S`) on BT power/output if hum appears.
9. **Level Matching:** BT output is line-level (`~1 Vrms`). Keep `PCM1808` input below clipping (`~80%` BT volume if distortion occurs).
10. **Project Verdict (6-Channel Active Crossover Amp):**
    * Unlike a 2-channel stereo amp, our **3× `XH-M562` amps** require the `ESP32-S3-Pico` active crossover (`<100 Hz` Sub, `>100 Hz` Front, `>10 kHz` Piezo) + per-speaker wattage caps.
    * **Best All-Digital Option:** Use an **I2S Bluetooth Classic receiver** (or classic `ESP32-WROOM-32` `A2DP` bridge) feeding digital `I2S` straight into `ESP32-S3-Pico` `GPIO 4` (`DIN`) — **zero ADC re-digitization!**
    * **Simplest Option (`₹150`):** Use **`XY-WRBT`** (`80%` volume) into `PCM1808` `VINL/VINR` (shares ADC with `3.5mm` AUX via a toggle/header) on clean isolated `5V`.
