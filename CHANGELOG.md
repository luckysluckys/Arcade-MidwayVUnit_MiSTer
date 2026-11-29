# Αρχείο Αλλαγών (CHANGELOG) — Midway V-Unit MiSTer Core

**Δημιουργός:** ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ

## [v0.2.0] — 2026-11-28
### Βελτιώσεις Απόδοσης CPU & Memory Tier (βάσει πραγματικών μετρήσεων HUD σε DE10-Nano)
Οι δοκιμές της `v0.1.0` στο πραγματικό MiSTer έδειξαν ότι το DDR3 bottleneck μηδενίστηκε (`MX: 00%`, `TX: 08%`), ενώ το κύριο bottleneck παρέμεινε ο **TMS320C31 CPU & Memory Tier** (`IPS: 09` στο *Off Road Challenge*, `13` στο *Cruis'n USA*, `15` στο *Cruis'n World*).

- **64 KB 4-Way Fast RAM Page Cache + Fetch Port (`c31_memory_p3.sv`, `c31_memory_fp.sv`, `gm1_board.sv`, `gm1_engine.sv`):**
  - Η περιοχή **Fast RAM** (`0x400000–0x41ffff`, 512 KB) ήταν πλήρως uncached (`is_sddirect`), πληρώνοντας ~18–20 SDRAM cycles ανά access.
  - Προστέθηκε 64-page (64 KB), 4-way set-associative `c31_page_cache` (`u_fast`, +64 M10K) με 16-entry MLAB Posted Write FIFO **και** true-dual-port lookahead Fetch Port (`FETCH_MAP=2`) για 0-cycle fetches αν εκτελείται κώδικας από Fast RAM.
  - Σε Verilator, εντατικά loops στη Fast RAM επιταχύνθηκαν **~3×** (`4.2 → 12.5 MIPS` σε 100% write-bound loop, `20+ MIPS` σε τυπικά loops).
- **Διπλασιασμός ROM Cache σε 32 KB 4-Way (`c31_memory_p3.sv`):**
  - Αναβάθμιση `NUM_ROM_PAGES` από `16` (fully associative) σε `32` (`WAYS=4`, +16 M10K) — διπλάσια χωρητικότητα ROM cache με μικρότερο/ταχύτερο 4-way tag compare.
- **1-Cycle Posted V-Unit Staging Write (`c31_memory_p3.sv`):**
  - Προσθήκη κατάστασης `T_EXT_POST` για 1-cycle posted accept εγγραφών στη `0x600000` με αυστηρή διατήρηση σειράς πριν το `0x980083` commit trigger.
  - Σε συνδυασμό με το `la_wrskip`, η υποβολή 15-word πολυγώνων στο `0x600000` έφτασε **`1.95 clk/H1` (`25.7 MIPS`, 100%+ real-time)** σε Verilator (**3.65×** ταχύτερο από baseline `r30`, **1.73×** ταχύτερο από `v0.1.0`).
- **Επέκταση `EARLY_EA` σε Pre/Post-Inc/Dec & `la_wrskip` για `STI`/`STF` (`c31_core.sv`):**
  - Επέκταση του `la_rdskip` στα πολύ συχνά modes `*++ARn`, `*--ARn`, `*ARn++`, `*ARn--` (`0x02–0x05`, `0x0c–0x0d`, `0x14–0x15`), εξοικονομώντας 1 κύκλο `S_DISP` ανά load/op.
  - Προσθήκη `la_wrskip` (`S_SAMPLE`/`S_RETIRE → S_WR`) για απλά `STI`/`STF` stores, παρακάμπτοντας τον περιττό κύκλο `S_EX` (πλήρης bit-exact επαλήθευση με Verilator).
- **Ενεργοποίηση `READ_OVERLAP = 1` (`gm1_board.sv`, `c31_core.sv`):**
  - Ασφαλής ενεργοποίηση read-ahead για 2nd-operand reads (`LDI||LDI`, `LDF||LDF`, `ADDI3`, `MPYF3`, `ADDF3`) με registered `rq_ealo` + `rd1_ealo_valid` gating (αποτροπή stale address μετά από `la_rdskip`), υποστήριξη Fast RAM και 4-way caches.

### Βελτιώσεις Performance HUD
- **Αναβάθμιση HUD σε `MP:XX` (CPU Memory/Bus Pause %) & καθαρό `RW:XX` (`gm1_perf_hud.sv`, `gm1_board.sv`, `gm1_core.sv`):**
  - Αντικατάσταση της ένδειξης `MX` (μόνιμα `00%` μετά τη `v0.1.0`) με **`MP`** (`guest_pause` του `c31_memory_fp` = % wall-time που ο CPU περιμένει cache miss / SDRAM / ext).
  - Καθαρισμός `RW` ώστε να μετράει μόνο το renderer-busy poll (`0x980082`).

---

## [v0.1.0] — 2026-11-28
### Βελτιώσεις Απόδοσης (επαληθευμένες με Verilator)
- **Πλήρως Pipelined DDR3 Mux & Adapter (`avalon_shared_mux.sv`, `mister_ddram_adapter.sv`):**
  - Υποστήριξη πολλαπλών ταυτόχρονων read bursts (έως 56 beats εν πτήσει, 8-entry read-order queue) ώστε να λειτουργεί πραγματικά το `TEXTURE_FILL_DEPTH=4` του `vunit_memory_arbiter`.
  - Υποστήριξη back-to-back 1-cycle framebuffer writes παράλληλα με εκκρεμή reads (μηδενικά dead cycles).
  - Πτώση του `muxStall` από **73–76%** σε **0.2%** και του `fbW` από **43–44%** σε **4.5%** στις Verilator δοκιμές.
- **Αναβάθμιση Texture Cache σε 64-byte γραμμές (`gm1_engine.sv`, `vunit_flat_raster.sv`):**
  - Αλλαγή από `1024 × 4 beats (32B)` σε `512 × 8 beats (64B)` (ίδια 32 KB M10K μνήμη, **-37% λιγότερα DDR3 texture reads**, και **~512 FFs / ~500 ALMs εξοικονόμηση**).
  - Προσαρμογή του `sp_step` row-ahead prefetch σε 64 texels.
  - Συνολική επιτάχυνση 3D rasterizer σε Verilator: **2.91×** (Race 600q: `38.91 ms → 13.35 ms`) έως **2.99×** (Heavy 1000q: `92.91 ms → 31.05 ms`).
- **Αποσύνδεση CPU από Renderer DDR3 `physical_wait` & Γρήγορες εγγραφές V-Unit Staging (`gm1_engine.sv`, `gm1_board.sv`):**
  - Τα 3D framebuffer writes δεν μπλοκάρουν πλέον το `bus_run_enable` του CPU.
  - Οι εγγραφές στη 15-word staging buffer του V-Unit (`0x600000`) ολοκληρώνονται χωρίς `ext_sync` stall (το commit trigger `0x980083` παραμένει πλήρως συγχρονισμένο).
  - Επιτάχυνση V-Unit polygon submission σε Verilator: **2.11×** (`7.11 → 3.37 clk/H1`).
- **16-Entry MLAB Posted Write FIFO (`c31_page_cache.sv`):**
  - Αντικατάσταση του 1-deep posted write buffer (`pw_valid`) με 16-entry MLAB FIFO (~40 ALMs, 0 M10K) και πλήρη read-miss coherency (επαληθευμένο με 0 errors σε Verilator).
  - Επιτάχυνση 3D transform mix από `77.4%` σε `85.7%` και εξάλειψη stalls σε bursts RAM stores.

### Νέες Λειτουργίες
- **On-Screen Performance HUD (`gm1_perf_hud.sv`, OSD `Perf HUD: On/Off`):**
  - Ελαφρύ overlay 2 γραμμών στην επάνω αριστερή γωνία (<200 ALMs, 0 M10K) με live μετρήσεις ανά 1.0 s: `FPS` (πραγματικά game flips/s με χρωματική ένδειξη), `IPS` (CPU MIPS), `RB` (% απασχόλησης 3D rasterizer), `RW` (% αναμονής CPU στον rasterizer), `MX` (% DDR3 mux stall), `TX` (% texel wait).

### Build & Timing
- Ενεργοποίηση `FITTER_AGGRESSIVE_ROUTABILITY_OPTIMIZATION ALWAYS` στο `gm1.qsf` και αυτόματου seed retry στο GitHub Actions workflow.

---

## [v0.0.1-baseline] — 2026-11-28
### Προστέθηκαν
- Αρχική εισαγωγή του ανέπαφου πηγαίου κώδικα `vunit-20260926.zip` (**r30**, `blahm1d_vunit_20260926.rbf`) από το `blahm1d/MiSTer-cores`.
- Ρύθμιση GitHub Actions cloud build με **Quartus Prime Lite 17.0.2** και αυτόματο 4-corner timing audit (`sta_audit_gm1.py`).
- Προσθήκη αρχείων `.mra` (`[Pavlidis]`, `<rbf>midway_vunit</rbf>`) για *Cruis'n USA*, *Cruis'n World*, *Off Road Challenge*.
