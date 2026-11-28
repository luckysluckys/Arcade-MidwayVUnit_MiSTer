# Αποφάσεις & Κατάσταση Έργου — Arcade-MidwayVUnit_MiSTer

**Δημιουργός:** ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ  
**Τρέχουσα έκδοση:** `v0.1.0` (Συνδυαστικό πακέτο βελτιστοποιήσεων CPU/DDR3/3D + On-Screen Performance HUD)  
**Αποθετήριο:** `https://github.com/luckysluckys/Arcade-MidwayVUnit_MiSTer`

---

## Τι άλλαξε (`v0.0.1-baseline` → `v0.1.0`)
1. **Pipelined DDR3 Mux & Adapter (`avalon_shared_mux.sv`, `mister_ddram_adapter.sv`):** Καταργήθηκε το serial blocking (1 read burst τη φορά) και τα 3–4 dead cycles ανά transaction. Πλέον υποστηρίζονται πολλαπλά outstanding read bursts (έως 56 beats) και back-to-back 1-cycle writes παράλληλα με reads.
2. **64-byte Texture Cache Lines (`gm1_engine.sv`, `vunit_flat_raster.sv`):** `512 × 8 beats` αντί `1024 × 4 beats` (ίδια 32 KB M10K RAM, -37% DDR3 texture reads, -512 FFs / ~500 ALMs εξοικονόμηση). Συνολική επιτάχυνση 3D rasterizer σε Verilator: **2.91× – 2.99×** (`Heavy 1000q: 92.91 ms → 31.05 ms`, `muxStall: 75.9% → 0.2%`).
3. **Αποσύνδεση `memory_physical_wait` + Γρήγορες εγγραφές `0x600000` (`gm1_engine.sv`, `gm1_board.sv`):** Τα 3D framebuffer writes δεν παγώνουν πλέον τον CPU και τα 15-word staging writes δεν περιμένουν `ext_sync` (επιτάχυνση V-Unit polygon submit **2.11×**).
4. **16-entry MLAB Posted Write FIFO (`c31_page_cache.sv`):** Εξαλείφθηκαν τα CPU stalls σε bursts RAM stores με πλήρη read-miss coherency (PASS με 0 errors σε Verilator).
5. **On-Screen Performance HUD (`gm1_perf_hud.sv`, OSD `Perf HUD: On/Off`):** Live εμφάνιση `FPS`, `IPS`, `RB%`, `RW%`, `MX%`, `TX%` στην επάνω αριστερή γωνία.
6. **Fitter Routability (`gm1.qsf`, `build-rbf.yml`):** Ενεργοποιήθηκε `FITTER_AGGRESSIVE_ROUTABILITY_OPTIMIZATION ALWAYS` και αυτόματο seed retry μετά το routing congestion του baseline seed 14 στο Linux Quartus 17.0.2.

## Συμφωνημένα
- **Στόχος:** Πλήρης arcade ταχύτητα χωρίς slowdowns σε *Cruis'n USA*, *Cruis'n World* και *Off Road Challenge* (HDMI 1080p, DE10-Nano).
- **Απόφαση χρήστη:** Ενσωμάτωση όλων των εντοπισμένων βελτιστοποιήσεων (4.1–4.4) μαζί με το On-Screen Performance HUD στην έκδοση `v0.1.0` για άμεση δοκιμή και μέτρηση στο πραγματικό MiSTer.
- **Παράδοση:** Έτοιμο `.zip` με `.rbf`, τα 3 `.mra` (`[Pavlidis]`), `CHANGELOG.md` και ενημερωμένο `apofaseis.md` (χωρίς ROMs), δημιουργός **ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ**.

## Ανοιχτά
- Ολοκλήρωση cloud compilation `v0.1.0` στο GitHub Actions (Quartus 17.0.2) και έλεγχος ALM / M10K / 4-corner STA timing.
- Δοκιμή της `v0.1.0` στο πραγματικό MiSTer DE10-Nano και καταγραφή των τιμών του **Perf HUD** (`FPS`, `IPS`, `RB`, `RW`, `MX`, `TX`) σε *Cruis'n USA*, *Cruis'n World*, *Off Road Challenge*.
- Επόμενος γύρος στοχευμένων βελτιστοποιήσεων (π.χ. 100 MHz DDRAM domain ή CPU store/load pipeline optimizations) με βάση τις πραγματικές ενδείξεις του HUD.
