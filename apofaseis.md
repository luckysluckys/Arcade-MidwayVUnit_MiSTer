# Αποφάσεις & Κατάσταση Έργου — Arcade-MidwayVUnit_MiSTer

**Δημιουργός:** ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ  
**Τρέχουσα έκδοση:** `v0.0.1-baseline` (Baseline r30 cloud build setup)  
**Αποθετήριο:** `https://github.com/luckysluckys/Arcade-MidwayVUnit_MiSTer`

---

## Τι άλλαξε
- Εισήχθη αυτούσιος ο πηγαίος κώδικας `sources/vunit-20260926.zip` (r30 / `blahm1d_vunit_20260926.rbf`) από το `blahm1d/MiSTer-cores`.
- Στήθηκε το GitHub Actions workflow `.github/workflows/build-rbf.yml` για cloud compilation με Quartus Prime Lite 17.0.2, 4-corner STA έλεγχο (`sta_audit_gm1.py`) και αυτόματο πακετάρισμα `.zip` (`.rbf`, `.mra`, `CHANGELOG.md`, `apofaseis.md`, reports).
- Δημιουργήθηκαν τα 3 `.mra` αρχεία (`Cruis'n USA`, `Cruis'n World`, `Off Road Challenge`) με `<rbf>midway_vunit</rbf>` και ετικέτα `[Pavlidis]` για παράλληλη σύγκριση A/B με το αυθεντικό core.

## Συμφωνημένα
- **Πρόβλημα προς επίλυση (δεδομένα χρήστη σε DE10-Nano):**
  - Δοκιμασμένο core: `blahm1d_vunit_20260926.rbf` (r30).
  - Έξοδος: HDMI 1080p.
  - Συμπτώματα: Γενικά πιο αργή ταχύτητα από το κανονικό arcade speed **και** επιπλέον slowdowns όταν υπάρχουν πολλά αυτοκίνητα/αντικείμενα στην οθόνη, σε **όλα** τα παιχνίδια (*Cruis'n USA*, *Cruis'n World*, *Off Road Challenge*).
- **Μεθοδολογία:**
  1. Baseline cloud build σε Quartus 17.0.2 (τρέχον βήμα).
  2. Βαθιά RTL ανάλυση & Verilator profiling (TMS320C31 CPU CPI, page cache / SDRAM, 3D rasterizer, DDR3 arbiter, scanout).
  3. Διαγνωστικό build με **On-Screen Performance HUD** για μέτρηση στο πραγματικό MiSTer.
  4. Στοχευμένες βελτιστοποιήσεις, μία αλλαγή τη φορά, με παράδοση `.zip` (χωρίς ROMs), `CHANGELOG.md` και ενημερωμένο `apofaseis.md`.
- **Δημόσιο αποθετήριο:** `luckysluckys/Arcade-MidwayVUnit_MiSTer`.

## Ανοιχτά
- Επιβεβαίωση επιτυχούς ολοκλήρωσης του baseline Quartus 17.0.2 cloud build (ALM, M10K, DSP, 4-corner STA timing).
- Βαθιά ανάλυση RTL & Verilator profiling για εντοπισμό του ακριβούς bottleneck (Βήμα 2).
- Σχεδιασμός και υλοποίηση On-Screen Performance HUD με ελάχιστο αποτύπωμα ALM (δεδομένης της ~95% πληρότητας του Cyclone V) (Βήμα 3).
