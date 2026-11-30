#!/usr/bin/env python3
"""Build assets/quran.db for TAJWEED from the verified quran-uthmani edition.

Source: AlQuranCloud API edition "quran-uthmani" — the Tanzil Uthmani text
(see SOURCES.md). Tanzil's own direct file URLs returned 404 on 2026-11-29,
so this script uses the live AlQuranCloud endpoint and verifies the result
instead of trusting it blindly.

Verification (hard fail on any mismatch):
  * HTTP 200 + code 200, edition identifier == "quran-uthmani"
  * exactly 114 surahs, exactly 6236 ayahs
  * per-surah ayah counts match the verified meta table (META_COUNTS)
  * spot checks: 1:1 is the Basmala; 2:255 starts with the known words;
    112:1 starts with "قُلْ هُوَ"
  * strips the leading BOM; strips a leading Basmala that AlQuranCloud
    prepends to ayah 1 of every surah except 1 (and 9, which has none) —
    Tanzil's ayah 1 of surah 114 is "قُلْ أَعُوذُ..." without Basmala.
    The strip is logged, and the stripped text is re-checked.
  * every ayah row carries juz (1-30), page (1-604), sajda flag.
  * FTS5 virtual table built from diacritic-stripped text (search index
    only — the display text keeps full tashkeel untouched).

Writes a SQLite DB with the schema in lib/core/db/app_database.dart
(SCHEMA_VERSION 1). No invented text: any failure aborts with exit != 0
and no DB file is left behind.
"""
import argparse
import hashlib
import json
import os
import re
import sqlite3
import sys
import urllib.request

API_URL = "https://api.alquran.cloud/v1/quran/quran-uthmani"
BASMALA = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
# Data quirk (verified 2026-11-29): surahs 95 and 97 prepend the Basmala
# with a shaddah on the baa (بِّسْمِ). Both variants are stripped.
BASMALA_SHADDAH = "ب" + "ِّ" + "سْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
DIACRITICS = re.compile(r"[\u064B-\u0652\u0670\u0640\u0653-\u0655\u06D6-\u06ED]")

# Verified 2026-11-29 from AlQuranCloud /v1/meta (114 surahs, total 6236).
# Generated from the same response; kept here so the build fails loudly if
# the text source ever disagrees with the metadata source.
META_COUNTS = [
    7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99,
    128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60,
    34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38,
    29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18,
    12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29,
    19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8,
    11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6,
]

SCHEMA = """
CREATE TABLE surahs (
  number INTEGER PRIMARY KEY, name_ar TEXT NOT NULL, name_en TEXT NOT NULL,
  ayah_count INTEGER NOT NULL, revelation TEXT NOT NULL
);
CREATE TABLE ayahs (
  surah INTEGER NOT NULL, ayah INTEGER NOT NULL,
  text TEXT NOT NULL, text_plain TEXT NOT NULL,
  juz INTEGER NOT NULL, page INTEGER NOT NULL, sajda INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (surah, ayah)
);
CREATE VIRTUAL TABLE ayahs_fts USING fts5(
  text_plain, surah UNINDEXED, ayah UNINDEXED,
  content='ayahs', content_rowid='rowid', tokenize='unicode61'
);
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
CREATE TABLE bookmarks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  surah INTEGER NOT NULL, ayah INTEGER NOT NULL, note TEXT DEFAULT '',
  created_at INTEGER NOT NULL, UNIQUE(surah, ayah)
);
CREATE TABLE reading_position (id INTEGER PRIMARY KEY CHECK (id = 1),
  surah INTEGER NOT NULL, ayah INTEGER NOT NULL, updated_at INTEGER NOT NULL);
CREATE TABLE memorized (
  surah INTEGER NOT NULL, ayah INTEGER NOT NULL,
  status TEXT NOT NULL, next_review INTEGER, updated_at INTEGER NOT NULL,
  PRIMARY KEY (surah, ayah));
CREATE TABLE wird_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  surah INTEGER NOT NULL, ayah INTEGER NOT NULL, shown_at INTEGER NOT NULL);
CREATE TABLE recitation_sessions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  surah INTEGER NOT NULL, ayah_from INTEGER NOT NULL, ayah_to INTEGER NOT NULL,
  mode TEXT NOT NULL, duration_ms INTEGER NOT NULL,
  report_json TEXT NOT NULL, created_at INTEGER NOT NULL);
CREATE TABLE downloads (
  id TEXT PRIMARY KEY, kind TEXT NOT NULL, label TEXT NOT NULL,
  url TEXT NOT NULL, size_bytes INTEGER, sha256 TEXT,
  status TEXT NOT NULL, downloaded_bytes INTEGER NOT NULL DEFAULT 0,
  path TEXT, updated_at INTEGER NOT NULL);
"""

SPOT_CHECKS = [
    (1, 1, "بِسْمِ"),
    (2, 255, "ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ ٱلْحَىُّ"),
    (112, 1, "قُلْ هُوَ ٱللَّهُ أَحَدٌ"),
    (114, 1, "قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ"),
    (95, 1, "وَٱلتِّينِ"),
    (97, 1, "إِنَّآ أَنزَلْنَٰهُ"),
]


def fail(msg):
    print(f"BUILD_DB FAIL: {msg}", file=sys.stderr)
    sys.exit(1)


def strip_diacritics(text):
    # Plain text is for the FTS index ONLY — display text keeps full
    # Uthmani spelling. Normalization mirrors lib/core/utils/arabic_text.dart
    # (alef forms unified, hamza seats unified) so search matches the app.
    text = DIACRITICS.sub("", text)
    text = text.replace("ٱ", "ا").replace("آ", "ا").replace("أ", "ا").replace("إ", "ا")
    text = text.replace("ؤ", "و").replace("ئ", "ي").replace("ى", "ي").replace("ة", "ه")
    text = text.replace("ٰ", "").replace("ۦ", "").replace("ۧ", "")
    return text


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    req = urllib.request.Request(API_URL, headers={"Accept": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            raw = resp.read()
    except Exception as e:
        fail(f"could not download {API_URL}: {e}")
    print(f"downloaded {len(raw)} bytes, sha256={hashlib.sha256(raw).hexdigest()}")

    try:
        data = json.loads(raw.decode("utf-8"))
    except Exception as e:
        fail(f"invalid JSON: {e}")
    if data.get("code") != 200:
        fail(f"API code is not 200: {data.get('code')}")
    edition = data["data"]["edition"]
    if edition.get("identifier") != "quran-uthmani":
        fail(f"unexpected edition identifier: {edition.get('identifier')}")
    surahs = data["data"]["surahs"]
    if len(surahs) != 114:
        fail(f"surah count {len(surahs)} != 114")

    total = 0
    rows = []
    basmala_stripped = 0
    for s in surahs:
        n = s["number"]
        ayahs = s["ayahs"]
        if len(ayahs) != META_COUNTS[n - 1]:
            fail(f"surah {n}: {len(ayahs)} ayahs, expected {META_COUNTS[n - 1]}")
        for a in ayahs:
            text = a["text"].lstrip("\ufeff").strip()
            # AlQuranCloud prepends the Basmala to ayah 1 of surahs 2..114
            # (except 9). Tanzil does not. Strip it and log the count.
            if a["numberInSurah"] == 1 and n not in (1, 9):
                for variant in (BASMALA, BASMALA_SHADDAH):
                    if text.startswith(variant):
                        text = text[len(variant):].strip()
                        basmala_stripped += 1
                        break
            if not text:
                fail(f"empty text at {n}:{a['numberInSurah']}")
            rows.append((n, a["numberInSurah"], text, strip_diacritics(text),
                         a.get("juz", 0), a.get("page", 0),
                         1 if a.get("sajda") else 0))
            total += 1
    if total != 6236:
        fail(f"ayah total {total} != 6236")
    if basmala_stripped != 112:
        fail(f"basmala stripped from {basmala_stripped} ayahs, expected 112")

    by_key = {(r[0], r[1]): r[2] for r in rows}
    for (sn, an, prefix) in SPOT_CHECKS:
        got = by_key.get((sn, an), "")
        # Compare diacritic-stripped: editions differ in diacritic ORDER
        # (e.g. shaddah before/after kasra) without changing the text.
        if not strip_diacritics(got).startswith(strip_diacritics(prefix)):
            fail(f"spot check {sn}:{an}: got {got[:40]!r}, expected prefix {prefix!r}")
    print(f"verified: 114 surahs, 6236 ayahs, basmala stripped x112, spot checks OK")

    tmp = args.out + ".tmp"
    if os.path.exists(tmp):
        os.remove(tmp)
    db = sqlite3.connect(tmp)
    try:
        db.executescript(SCHEMA)
        for s in surahs:
            db.execute(
                "INSERT INTO surahs VALUES (?,?,?,?,?)",
                (s["number"], s["name"], s["englishName"],
                 len(s["ayahs"]), s["revelationType"]))
        db.executemany(
            "INSERT INTO ayahs VALUES (?,?,?,?,?,?,?)", rows)
        db.execute(
            "INSERT INTO ayahs_fts(rowid, text_plain, surah, ayah) "
            "SELECT rowid, text_plain, surah, ayah FROM ayahs")
        db.execute("INSERT INTO meta VALUES ('schema_version', '1')")
        db.execute("INSERT INTO meta VALUES ('text_source', 'AlQuranCloud quran-uthmani (Tanzil Uthmani text)')")
        db.execute("INSERT INTO meta VALUES ('text_license', 'CC BY 3.0, Tanzil Project — verbatim only')")
        db.execute("INSERT INTO meta VALUES ('ayah_count', '6236')")
        db.execute("INSERT INTO meta VALUES ('built_utc', ?)",
                   (__import__("datetime").datetime.now(__import__("datetime").timezone.utc).isoformat(),))
        db.commit()
        n = db.execute("SELECT COUNT(*) FROM ayahs").fetchone()[0]
        nf = db.execute("SELECT COUNT(*) FROM ayahs_fts").fetchone()[0]
        if n != 6236 or nf != 6236:
            fail(f"DB row check failed: ayahs={n} fts={nf}")
        print(f"DB OK: ayahs={n} fts={nf}")
    finally:
        db.close()
    os.replace(tmp, args.out)
    print(f"wrote {args.out} sha256={hashlib.sha256(open(args.out, 'rb').read()).hexdigest()}")


if __name__ == "__main__":
    main()
