# Αρχείο Αλλαγών (CHANGELOG) — Midway V-Unit MiSTer Core

**Δημιουργός:** ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ

## [v0.0.1-baseline] — 2026-11-28
### Προστέθηκαν
- Αρχική εισαγωγή του ανέπαφου πηγαίου κώδικα `vunit-20260926.zip` (**r30**, `blahm1d_vunit_20260926.rbf`) από το `blahm1d/MiSTer-cores`.
- Ρύθμιση GitHub Actions cloud build με **Quartus Prime Lite 17.0.2** (`theypsilon/quartus-lite-c5:17.0.2.docker0`) και αυτόματο 4-corner timing audit (`sta_audit_gm1.py`).
- Προσθήκη αρχείων `.mra` στον φάκελο `releases/` με ανεξάρτητο core name `midway_vunit` (`[Pavlidis]`) για παράλληλη A/B δοκιμή στο MiSTer (χωρίς ROMs):
  - `Cruis'n USA (rev L4.4) [Pavlidis].mra`
  - `Cruis'n World (rev L2.5) [Pavlidis].mra`
  - `Off Road Challenge (rev 1.63) [Pavlidis].mra`
- Προσθήκη εγγράφων `README.md`, `CHANGELOG.md` και `apofaseis.md` στα Ελληνικά.
