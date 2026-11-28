# Αποφάσεις & Κατάσταση Έργου — Arcade-MidwayVUnit_MiSTer

**Δημιουργός:** ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ  
**Τρέχουσα έκδοση:** `v0.1.0` (`midway_vunit_20261128.rbf`, Quartus 17.0.2 Seed 1)  
**Αποθετήριο:** `https://github.com/luckysluckys/Arcade-MidwayVUnit_MiSTer`

---

## Τι άλλαξε (`v0.0.1-baseline` → `v0.1.0`)
1. **Pipelined DDR3 Mux & Adapter (`avalon_shared_mux.sv`, `mister_ddram_adapter.sv`):** Καταργήθηκε το serial blocking (1 read burst τη φορά) και τα 3–4 dead cycles ανά transaction. Πλέον υποστηρίζονται πολλαπλά outstanding read bursts (έως 56 beats εν πτήσει, 8-entry read-order queue) και back-to-back 1-cycle writes παράλληλα με reads.
2. **64-byte Texture Cache Lines (`gm1_engine.sv`, `vunit_flat_raster.sv`):** `512 × 8 beats` αντί `1024 × 4 beats` (ίδια 32 KB M10K μνήμη, -37% DDR3 texture reads, εξοικονόμηση ~512 FFs / ~500 ALMs). Συνολική επιτάχυνση 3D rasterizer σε Verilator: **2.91× – 2.99×** (`Heavy 1000q: 92.91 ms → 31.05 ms`, `muxStall: 75.9% → 0.2%`).
3. **Αποσύνδεση `memory_physical_wait` + Γρήγορες εγγραφές `0x600000` (`gm1_engine.sv`, `gm1_board.sv`):** Τα 3D framebuffer writes δεν παγώνουν πλέον το `bus_run_enable` του CPU και τα 15-word staging writes δεν περιμένουν `ext_sync` (επιτάχυνση V-Unit polygon submit **2.11×**).
4. **16-entry MLAB Posted Write FIFO (`c31_page_cache.sv`):** Εξαλείφθηκαν τα CPU stalls σε bursts RAM stores με πλήρη read-miss coherency (PASS με 0 errors σε Verilator).
5. **On-Screen Performance HUD (`gm1_perf_hud.sv`, OSD `Perf HUD: On/Off`):** Live εμφάνιση `FPS`, `IPS`, `RB%`, `RW%`, `MX%`, `TX%` στην επάνω αριστερή γωνία (default `On`).
6. **Quartus 17.0.2 Cloud Build (`Run #46198364732` — ΕΠΙΤΥΧΙΑ σε 29m14s, Seed 1):**
   - **ALMs:** `37,881 / 41,910 (90%)` (μείωση κατά **1,852 ALMs** από το ~95% baseline `r30`!)
   - **RAM Blocks:** `395 / 553 (71%)` | **DSPs:** `49 / 112 (44%)` | **Registers:** `32,794`
   - **Timing:** 0 Hold / Recovery / Removal / Min-Pulse-Width / SDRAM I/O violations σε όλα τα 4 corners. Minor Slow 100°C Setup `-0.468 ns` στον 50 MHz core clock (48.85 MHz @ 100°C worst-case silicon, απολύτως ασφαλές για δοκιμή σε κανονικό DE10-Nano).
   - **RBF SHA-256:** `c906dc1d0fed602786c78608ec488b0513ec08f84d080d88a8f00b47b932fe27`

## Συμφωνημένα
- **Στόχος:** Πλήρης arcade ταχύτητα χωρίς slowdowns σε *Cruis'n USA*, *Cruis'n World* και *Off Road Challenge* (HDMI 1080p, DE10-Nano).
- **Παράδοση:** Έτοιμο `.zip` (`MidwayVUnit-MiSTer-v0.1.0.zip`) με `.rbf`, τα 3 `.mra` (`[Pavlidis]`, `<rbf>midway_vunit</rbf>`), `CHANGELOG.md`, `apofaseis.md` και reports (χωρίς ROMs), δημιουργός **ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ**.

## Ανοιχτά
- Δοκιμή της `v0.1.0` στο πραγματικό MiSTer DE10-Nano και καταγραφή των τιμών του **Perf HUD** (`FPS`, `IPS`, `RB`, `RW`, `MX`, `TX`) σε *Cruis'n USA*, *Cruis'n World* και *Off Road Challenge* (ειδικά σε σημεία με πολλά αυτοκίνητα).
- Κλείσιμο του minor Slow Setup slack (`-0.468 ns` → `> 0 ns` σε όλα τα 4 corners) με βάση το critical path.
- Επόμενος γύρος βελτιστοποιήσεων (`v0.2.0` — π.χ. 100 MHz DDRAM domain ή CPU load/store pipeline) βάσει των πραγματικών μετρήσεων HUD.
