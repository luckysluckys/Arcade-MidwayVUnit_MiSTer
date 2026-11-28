# Arcade-MidwayVUnit_MiSTer

**Δημιουργός / Συντηρητής έκδοσης βελτιστοποίησης:** ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ  
**Βάση πηγαίου κώδικα:** `blahm1d/MiSTer-cores` — `sources/vunit-20260926.zip` (**r30**, `blahm1d_vunit_20260926.rbf`)  
**Υποστηριζόμενα παιχνίδια:**
- *Cruis'n USA* (rev L4.4)
- *Cruis'n World* (rev L2.5)
- *Off Road Challenge* (rev 1.63)

## Στόχος Έργου
Βελτιστοποίηση της ταχύτητας εκτέλεσης του Midway V-Unit arcade core στο MiSTer FPGA (DE10-Nano / Cyclone V), μέσω:
1. Ανάλυσης RTL (TMS320C31 CPU, page cache / SDRAM, V-Unit 3D rasterizer, DDR3 arbiter, scanout).
2. Προσομοίωσης & profiling με Verilator.
3. Ενσωματωμένου **On-Screen Performance HUD** για ακριβείς μετρήσεις σε πραγματικό DE10-Nano.
4. Στοχευμένων βελτιστοποιήσεων με cloud compilation σε **Quartus Prime Lite 17.0.2** και αυστηρό 4-corner timing audit (`sta_audit_gm1.py`).

## Εγκατάσταση στο MiSTer
- Αντιγράψτε τα περιεχόμενα του `_Arcade/` από το πακέτο `.zip` στον φάκελο `/media/fat/_Arcade/` της SD κάρτας (δεν περιλαμβάνονται ROMs).
- Τα αρχεία `.mra` χρησιμοποιούν το όνομα core `<rbf>midway_vunit</rbf>` και κατάληξη `[Pavlidis]`, ώστε να συνυπάρχουν παράλληλα με την έκδοση `blahm1d_vunit` για άμεση σύγκριση A/B.
