-- ============================================================================
-- DIY 7-Channel Active Amplifier — Single Source of Truth (SSOT) MySQL 8.2 Schema
-- 1:1 Mirror of SYSTEM_SPEC.tsv (Append-Only Soft-Delete Architecture)
-- Rule: NEVER UPDATE/DELETE historical truth in-place.
--       On any design change: SET is_deleted = 1, replaced_by = '<new_id>',
--       deleted_reason = '<why>', then INSERT a new row with is_deleted = 0.
-- ============================================================================

CREATE DATABASE IF NOT EXISTS diy_amp_ssot
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE diy_amp_ssot;

CREATE TABLE IF NOT EXISTS system_spec (
  spec_id       VARCHAR(16)  NOT NULL,
  rev           VARCHAR(12)  NOT NULL,
  section       VARCHAR(32)  NOT NULL,
  spec_key      VARCHAR(64)  NOT NULL,
  title         VARCHAR(160) NOT NULL,
  value         TEXT         NOT NULL,
  image_path    VARCHAR(512) NOT NULL DEFAULT '',
  doc_path      VARCHAR(512) NOT NULL DEFAULT '',
  updated_at    DATE         NOT NULL,
  is_deleted    TINYINT(1)   NOT NULL DEFAULT 0 COMMENT '0 = Active SSOT, 1 = Soft-Deleted / Retired History',
  replaced_by   VARCHAR(16)  NOT NULL DEFAULT '' COMMENT 'spec_id of replacement row when is_deleted = 1',
  change_reason VARCHAR(255) NOT NULL DEFAULT '',
  PRIMARY KEY (spec_id),
  INDEX idx_active_key (spec_key, is_deleted),
  INDEX idx_section_active (section, is_deleted)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Active-Only View (Used by PHP 8.2 API endpoints returning 2D JSON arrays)
CREATE OR REPLACE VIEW v_system_spec_active AS
SELECT spec_id, rev, section, spec_key, title, value, image_path, doc_path, updated_at, change_reason
FROM system_spec
WHERE is_deleted = 0
ORDER BY section, spec_id;

-- ============================================================================
-- Sample Data (Exact Mirror of SYSTEM_SPEC.tsv Active & Soft-Deleted Lineage)
-- ============================================================================
INSERT INTO system_spec
  (spec_id, rev, section, spec_key, title, value, image_path, doc_path, updated_at, is_deleted, replaced_by, change_reason)
VALUES
  ('SP-001', '2.0', 'THERMAL', 'cooling_arch', 'Copper Chimney V2 Thermal Stack',
   'Central Ø35mm hollow copper chimney + 4x Ø12mm copper corner pillars + AL6061 finned side wall',
   'image/copper_chimney_v2_hero.jpg', 'AMP_DESIGN_DRAWING.md', '2026-10-12', 1, 'SP-010',
   'Retired: Real listening <=50W (~1.2W/amp); chimney & copper pillars unnecessary'),

  ('SP-004', '2.0', 'PINOUT', 'wroom_slave_i2s', 'Slave WROOM-32 I2S Pins (Old)',
   'D26 BCK in | D25 LRCK in | D35 DIN in | D27 DOUT',
   'image/PROJECT/esp32_wroom32_30pin_slave.jpg', 'esp32.md', '2026-11-20', 1, 'SP-032',
   'Retired: D25 collided with native 8-bit DAC1 needed for TPA3118 Subwoofer'),

  ('SP-010', '3.1', 'THERMAL', 'cooling_arch', 'Rev 3.1 Sealed Passive Cooling (No Chimney)',
   '100% sealed dust-proof box (chimney retired). At <=50W real draw (~1.2W/amp), existing Silver Finned Aluminum Heatsink mounted 10mm above horizontal-pin XH-M562 boards radiates heat passively out the top.',
   'image/PROJECT/internal_3tier_stack_reference.jpg', 'PROJECT.md', '2026-12-08', 0, '',
   'Active Rev 3.1 thermal design'),

  ('SP-011', '3.1', 'ENCLOSURE', 'enclosure_shell', 'Solid Sheesham Wood + Sealed Finned Top',
   'Handcrafted solid Sheesham wood shell (~240x195x125 mm for 8x6" shelves) with bullnose corners, rectangular brass Kolam inlays (zero arches), 4.3" flush Touch LCD, exposed Silver Finned Top, RF-transparent wood sides.',
   'image/PROJECT/diy_amp_compact_200mm_concept.jpg', 'PROJECT.md', '2026-12-08', 0, '',
   'Active Rev 3.1 enclosure design'),

  ('SP-020', '3.1', 'INPUTS', 'primary_bt_source', 'Salvaged JL V09 5V BT/USB/IR Decoder (Primary)',
   'Salvaged from Balaji Jhankar 1020 (Rs 0), mounted flush on Tier 1 Left wood side wall. Isolated via B0505S-1WR3: Red JST Pin1 Black=GND, Pin2 Red=+5V. White 4-pin JST: Blue=LO->VINL, Orange=RO->VINR, Yellow=AG->PCM1808 GND (NEVER tie Black GND & Yellow AG!).',
   'image/K-CUT_B0505S-1WR3_DC-DC_5_to_5V_Isolated_Power_Module.jpg', 'BT_RECEIVER_PCM1808.md', '2026-12-08', 0, '',
   'Replaces SP-007; VHM-314 kept as spare'),

  ('SP-027', '3.1', 'CHANNELS', 'ch7_sub', 'Ch 7: Dedicated 8" Subwoofer (<100 Hz Mono)',
   'Slave WROOM-32 native 8-bit hardware analog DAC1 (GPIO 25 + GND shielded pair, digital LPF <100 Hz) -> 10k/2.2k Pad -> Amp #4 TPA3118 PBTL Mono (1x60W, 4x330uF local caps).',
   'image/PROJECT/aluminum_hemisphere_sound_reflector.jpg', 'TPA3118 PBTL Mono 60W Amp.md', '2026-12-08', 0, '',
   'Replaces SP-005 (dedicated 4th amp)'),

  ('SP-032', '3.1', 'PINOUT', 'wroom_slave_i2s', 'Slave ESP32-WROOM-32 I2S & Sub DAC Pin Map',
   'D32=BCK in | D33=LRCK in | D35=ADC DIN in | D27=DOUT (Surround DAC #3) | GPIO 25 (DAC1)=Subwoofer Analog Out | D16/D17=UART RX/TX from Pico.',
   'image/PROJECT/esp32_wroom32_30pin_slave.jpg', 'esp32.md', '2026-12-08', 0, '',
   'Replaces SP-004 (frees GPIO 25 for Sub DAC1!)')
ON DUPLICATE KEY UPDATE
  is_deleted = VALUES(is_deleted),
  replaced_by = VALUES(replaced_by),
  change_reason = VALUES(change_reason);
