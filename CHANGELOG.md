# Αρχείο Αλλαγών (CHANGELOG) — Midway V-Unit MiSTer Core

**Δημιουργός:** ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ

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
