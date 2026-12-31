"""Сопоставляет русские блоки SRD RU со всеми существами из srd_monsters.json.

Блок принимается только если AC, HP, CR и XP совпадают с английскими данными,
а русское название похоже на заголовок блока. Пары с расхождением не попадают
в результат и выводятся в отчёт для ручной проверки.

Использование (из корня репозитория):
  python3 tool/srd_ru/extract_all.py DIR_С_DOCX > assets/data/srd_monsters_ru_extra.json
  python3 tool/srd_ru/extract_all.py DIR_С_DOCX --report  # только отчёт в stderr
"""
import difflib
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
import extract_monsters as ex  # noqa: E402

DOCX = [
    "SRD 51 BESTIARY Monsters A-Z(ru).docx",
    "Non-player characters(ru).docx",
    "SRD 51 BESTIARY MISC CREATURES(ru).docx",
    "SRD 51 BESTIARY MONSTERS GENERAL(ru).docx",
]
ROOT = os.path.join(os.path.dirname(__file__), "..", "..")

# Явные ошибки сопоставления (статы совпали, но блок чужой). Проверено вручную.
MANUAL_REJECT = {
    "giant-owl": "блок «Гигантская ящерица» (статы совпали, имя общее)",
    "giant-rat-diseased": "блок обычной гигантской крысы; больная крыса — отдельная статья",
}


def block_list(lines):
    """Все блоки по порядку: (имя, блок) без потери дубликатов."""
    sizes = [
        j for j in range(1, len(lines))
        if ex.SIZE_RE.match(lines[j]) and not ex.SIZE_RE.match(lines[j - 1])
        and any(l.lower().startswith("класс защиты") for l in lines[j + 1:j + 3])
    ]
    out = []
    for n, j in enumerate(sizes):
        start = j - 1
        end = sizes[n + 1] - 1 if n + 1 < len(sizes) else len(lines)
        out.append((lines[start], lines[start:end]))
    return out


def cr_text(cr):
    v = float(cr)
    return {0.125: "1/8", 0.25: "1/4", 0.5: "1/2"}.get(v, str(int(v)))


def main():
    src = sys.argv[1]
    report_only = "--report" in sys.argv
    blocks = []
    for name in DOCX:
        blocks += block_list(ex.read_lines(os.path.join(src, name)))
    parsed = [(name, ex.parse_block(b)) for name, b in blocks]

    # Уже переведённые вручную или из части 1/2 — пропускаем.
    done = set()
    for f in ["srd_monsters_ru_part1.json", "srd_monsters_ru_part2.json"]:
        with open(os.path.join(ROOT, "assets/data", f), encoding="utf-8") as fh:
            done |= {m["id"] for m in json.load(fh)["monsters"]}

    en = json.load(open(os.path.join(ROOT, "assets/data/srd_monsters.json"), encoding="utf-8"))
    result, review = [], []
    for m in en:
        if m["id"] in done:
            continue
        ru_name = m.get("nameRu", "")
        best = None
        for name, p in parsed:
            if p.get("ac") != m["ac"] or p.get("hp") != m["hp"]:
                continue
            if p.get("cr") != cr_text(m["cr"]) or p.get("xp") != m["xp"]:
                continue
            score = difflib.SequenceMatcher(None, ru_name.lower(), name.lower()).ratio()
            if best is None or score > best[0]:
                best = (score, name, p)
        if best is None:
            review.append((m["id"], ru_name, "нет блока с совпадающими AC/HP/CR/XP"))
            continue
        score, name, p = best
        if score < 0.5:
            review.append((m["id"], ru_name, f"совпали статы, но имя «{name}» (похожесть {score:.2f})"))
            continue
        p = dict(p)
        p["id"] = m["id"]
        p["nameRu"] = name
        p["_matchScore"] = round(score, 2)
        result.append(p)

    # Один заголовок у нескольких существ — почти всегда общий блок (например, «Рой насекомых»).
    from collections import Counter
    uses = Counter(p["nameRu"] for p in result)
    kept = []
    for p in result:
        if p["id"] in MANUAL_REJECT:
            review.append((p["id"], p["nameRu"], MANUAL_REJECT[p["id"]]))
        elif uses[p["nameRu"]] > 1:
            review.append((p["id"], p["nameRu"], f"заголовок «{p['nameRu']}» привязан к нескольким существам"))
        else:
            kept.append(p)
    result = kept

    for mid, ru, why in review:
        print(f"{mid}\t{ru}\t{why}", file=sys.stderr)
    print(f"принято: {len(result)}, на проверку: {len(review)}", file=sys.stderr)
    if report_only:
        return
    for p in result:
        p["typeRu"] = p.pop("typeLine")
        p["abilities"] = dict(zip(["str", "dex", "con", "int", "wis", "cha"], [
            {"score": int(v.split(" ")[0]),
             "mod": int(v.split("(")[1].rstrip(")").replace("−", "-").replace("+", ""))}
            for v in p.get("abilities", [])]))
    json.dump({"_meta": {
        "description": "Русские блоки существ, часть 3: сопоставлены с srd_monsters.json по AC, HP, CR и XP.",
        "source": "palikhov/srd-dnd-5e-ru: SRD 5.1 (перевод)",
        "license": "Перевод: CC-BY-SA-4.0. Исходный текст SRD 5.1: CC-BY-4.0 (Wizards of the Coast LLC).",
        "status": "автоматическое сопоставление и извлечение; не вычитано",
        "generator": "tool/srd_ru/extract_all.py",
        "review": [{"id": a, "nameRu": b, "reason": c} for a, b, c in review],
    }, "monsters": result}, sys.stdout, ensure_ascii=False, indent=1)
    sys.stdout.write("\n")


if __name__ == "__main__":
    main()
