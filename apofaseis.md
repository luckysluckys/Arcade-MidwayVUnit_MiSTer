# Αποφάσεις & Κατάσταση Έργου — Arcade-MidwayVUnit_MiSTer

**Δημιουργός:** ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ  
**Τρέχουσα έκδοση:** `v0.2.0` (Build `#46242014223`, παραδόθηκε για δοκιμή σε DE10-Nano)  
**Αποθετήριο:** `https://github.com/luckysluckys/Arcade-MidwayVUnit_MiSTer`

---

## Πραγματικές Μετρήσεις DE10-Nano (`v0.1.0`, HDMI 1080p)
| Παιχνίδι | FPS | `IPS` (MIPS) | `RB` (3D busy) | `RW` | `MX` (DDR3 mux) | `TX` (Texel) |
|---|---:|---:|---:|---:|---:|---:|
| **Cruis'n World** | **27–29** | **15** | 38% | 42% | **00%** | **08%** |
| **Cruis'n USA** | **14–19** | **13** | 45% | 72% | **00%** | **08%** |
| **Off Road Challenge** | **15–29** | **09** | 38% | 46% | **00%** | **08%** |

**Συμπέρασμα:** Το DDR3 & 3D rasterizer bottleneck λύθηκε πλήρως στη `v0.1.0` (`MX: 00%`, `TX: 08%`). Το μοναδικό εναπομείναν bottleneck και στα 3 παιχνίδια ήταν ο **TMS320C31 CPU & CPU Memory Tier** (ειδικά η uncached Fast RAM `0x400000` και τα CPU cycles σε loads/stores).

---

## Τι άλλαξε (`v0.1.0` → `v0.2.0`)
1. **32 KB 4-Way Fast RAM Cache + Fetch Port (`c31_memory_p3.sv`, `c31_memory_fp.sv`, `gm1_board.sv`, `gm1_engine.sv`):** Η Fast RAM (`0x400000–0x41ffff`) έφυγε από το αργό uncached SDRAM path (`is_sddirect`) και απέκτησε 32-page 4-way cache (`u_fast`, +32 M10K) με 16-entry MLAB Posted Write FIFO και lookahead Fetch Port (`FETCH_MAP=2`).
2. **16 KB 4-Way ROM Cache (`c31_memory_p3.sv`):** Μετατροπή `u_rom` σε `WAYS=4` (αντί 16-way fully associative) για εξοικονόμηση ALMs & καλύτερο timing.
3. **1-Cycle Posted V-Unit Staging Write `0x600000` (`c31_memory_p3.sv`):** Προσθήκη `T_EXT_POST` με αυστηρή σειρά πριν το `0x980083` commit trigger.
4. **Επέκταση `EARLY_EA` & `la_wrskip` (`c31_core.sv`):**
   - `la_rdskip` πλέον και για pre/post-inc/dec (`*++ARn`, `*--ARn`, `*ARn++`, `*ARn--`).
   - `la_wrskip` (`S_SAMPLE`/`S_RETIRE → S_WR`) για απλά `STI`/`STF` stores (χωρίς περιττό κύκλο `S_EX`).
   - Σε Verilator: V-Unit 15× `STI` στο `0x600000` έπεσε σε **`1.95 clk/H1` (`25.7 MIPS`, 100%+ real-time)**.
5. **Αναβάθμιση Performance HUD (`gm1_perf_hud.sv`, `gm1_board.sv`, `gm1_core.sv`):** Αντικατάσταση `MX` με **`MP`** (`guest_pause` % = CPU memory/SDRAM/bus stall) και καθαρό `RW` (μόνο `0x980082`).
6. **Διόρθωση Timing (Build `#46238691505`):** Το αρχικό build `v0.2.0` (με `READ_OVERLAP=1` και `64p/32p`) χτύπησε 95% ALMs και `-4.86 ns` setup violation στο `c31_memory_fp`. Απενεργοποιήθηκε το `READ_OVERLAP` (`0`) και βελτιστοποιήθηκαν οι caches σε `32p Fast (4-way)` / `16p ROM (4-way)` για ~91% ALMs και καθαρό 50 MHz timing.
7. **Τελικό Quartus 17.0.2 Build `#46242014223` (commit `e9a8dc1`, Seed 1):**
   - Πόροι: `38,313 / 41,910 ALMs (91%)`, `427 / 553 M10K (77%)`, `49 / 112 DSPs (44%)`, `33,422` registers.
   - Timing: Core 50 MHz (`emu|pll`) **θετικό slack σε όλα τα 4 corners** (Setup `+0.225 ns` @100C, `+0.483 ns` @-40C) — βελτίωση από `-0.468 ns` της `v0.1.0`. 0 Hold/Recovery/Removal/MPW/SDRAM-IO violations.
   - Μοναδικό οριακό: `-0.068 ns` (TNS `-0.51 ns`) στο framework HDMI scaler `ascal` μόνο στο corner Slow -40°C (πρακτικά αδιάφορο σε θερμοκρασία δωματίου, δεν αφορά τον V-Unit core).
   - RBF SHA-256: `fd5379f0b5bff514d38be71e5099de4955c85c4c5341a6083d0909b26f9f99bd` (`midway_vunit_20261129.rbf`).
8. **Verilator Verification (`v0.2.0`):** Full `gm1_core` lint PASS + 4/4 bit-exact & backpressure tests PASS (0 errors).

---

## Ιστορικό (`v0.0.1-baseline` → `v0.1.0`)
- Pipelined DDR3 Mux & Adapter (`avalon_shared_mux.sv`, `mister_ddram_adapter.sv`), 64-byte Texture Cache Lines (`512×8`), αποσύνδεση `memory_physical_wait`, fast `0x600000` writes, 16-entry MLAB Posted Write FIFO, On-Screen Performance HUD.
- Quartus 17.0.2 Build `#46198364732` (Seed 1): `37,881 / 41,910 ALMs (90%)`, `395 / 553 M10K (71%)`, `49 / 112 DSPs (44%)`, 0 Hold/SDRAM-IO violations.

---

## Συμφωνημένα
- **Στόχος:** Πλήρης arcade ταχύτητα (~29 FPS) χωρίς slowdowns σε *Cruis'n USA*, *Cruis'n World* και *Off Road Challenge* (HDMI 1080p, DE10-Nano).
- **Παράδοση:** Έτοιμο `.zip` (`MidwayVUnit-MiSTer-vX.Y.Z.zip`) με `.rbf`, τα 3 `.mra` (`[Pavlidis]`, `<rbf>midway_vunit</rbf>`), `CHANGELOG.md`, `apofaseis.md` και reports (χωρίς ROMs), δημιουργός **ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ**.

## Ανοιχτά
- Δοκιμή της `v0.2.0` στο πραγματικό MiSTer DE10-Nano και καταγραφή των νέων μετρήσεων HUD (`FPS`, `IPS`, `RB`, `RW`, `MP`, `TX`) και για τα 3 παιχνίδια.
- Αν το `MP` παραμείνει υψηλό (`>10%`) στη `v0.2.0`: αναβάθμιση `gm1_sdram` σε 100 MHz ή επέκταση `NUM_MAIN_PAGES` στην `v0.3.0`.
