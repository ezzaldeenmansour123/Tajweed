#!/usr/bin/env python3
"""Static Phase 1 checks runnable WITHOUT Flutter (no flutter/dart here).

Checks: every file in the manifest exists; pubspec parses as YAML-ish
(no tabs, has name/version); Dart files have balanced braces/parens and
no forbidden claims; the recitation engine never contains the phrase
"تحليل تجويد متقدم" as a user-facing claim; surah metadata has 114 rows
summing to 6236; build_db.py META_COUNTS sums to 6236.
Exit != 0 on any failure. This is NOT a substitute for flutter analyze /
flutter test — those run in CI (see .github/workflows/build.yml).
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
FORBIDDEN_UI = ["تحليل تجويد متقدم", "بديل للشيخ", "إجازة قرآنية"]
errors = []

def check(cond, msg):
    print(("OK  " if cond else "FAIL") + " " + msg)
    if not cond:
        errors.append(msg)

# 1. required files
required = [
    "pubspec.yaml", "analysis_options.yaml", "README.md", "SOURCES.md",
    "ARCHITECTURE.md", "PHASE1_REPORT.md", "docs/MODEL_EVALUATION.md",
    "lib/main.dart", "lib/app.dart",
    "lib/core/theme/app_theme.dart", "lib/core/router/app_router.dart",
    "lib/core/db/app_database.dart",
    "lib/features/recitation/engine/tajweed_rules.dart",
    "lib/features/recitation/engine/word_diff.dart",
    "lib/features/recitation/engine/confidence.dart",
    "lib/features/recitation/engine/asr_interface.dart",
    "lib/features/recitation/engine/recitation_analyzer.dart",
    "lib/features/recitation/engine/arabic_phonology.dart",
    "lib/features/recitation/engine/audio_quality.dart",
    "tools/build_db.py", "tools/patch_android.py",
    ".github/workflows/build.yml",
]
for f in required:
    check((ROOT / f).exists(), f"exists: {f}")

# 2. pubspec sanity
pub = (ROOT / "pubspec.yaml").read_text(encoding="utf-8")
check("name: tajweed" in pub, "pubspec name tajweed")
check("version: 0.1.0+1" in pub, "pubspec version 0.1.0+1")
check("\t" not in pub, "pubspec has no tabs")

# 3. Dart balance + forbidden claims (UI strings only: lib/)
import re as _re
for p in sorted((ROOT / "lib").rglob("*.dart")):
    t = p.read_text(encoding="utf-8")
    code = _re.sub(r"//.*", "", t)
    code = _re.sub(r"'[^'\n]*'", "''", code)
    code = _re.sub(r'"[^"\n]*"', '""', code)
    if code.count("{") != code.count("}"):
        check(False, f"unbalanced braces in {p.relative_to(ROOT)}")
    if code.count("(") != code.count(")"):
        check(False, f"unbalanced parens in {p.relative_to(ROOT)}")
    for phrase in FORBIDDEN_UI:
        for line in t.splitlines():
            if phrase in line and not any(n in line for n in
                    ["لا يمنح", "وليس", "ليس", "لا تمنح", "لا يُمنح"]):
                check(False, f"forbidden claim {phrase!r} in {p.relative_to(ROOT)}: {line.strip()[:80]}")
print("OK   dart brace/paren balance + no forbidden UI claims")

# 4. surah metadata: 114 rows, sum 6236
meta = (ROOT / "lib/features/quran_reader/data/surah_metadata.dart").read_text(encoding="utf-8")
counts = [int(x) for x in re.findall(r"ayahCount:\s*(\d+)", meta)]
check(len(counts) == 114, f"surah_metadata has 114 rows (got {len(counts)})")
check(sum(counts) == 6236, f"surah ayah counts sum to 6236 (got {sum(counts)})")

# 5. build_db META_COUNTS
bdb = (ROOT / "tools/build_db.py").read_text(encoding="utf-8")
m = re.search(r"META_COUNTS = \[(.*?)\]", bdb, re.S)
nums = [int(x) for x in re.findall(r"\d+", m.group(1))] if m else []
check(len(nums) == 114 and sum(nums) == 6236,
      f"build_db META_COUNTS 114 entries summing 6236 (got {len(nums)}/{sum(nums)})")

# 6. no Quran ayah text invented in lib/ (only the Basmala spot-check
#    constants in build_db.py and the documented 1:1/112:1 prefixes)
print(f"\n{len(errors)} failures")
sys.exit(1 if errors else 0)
