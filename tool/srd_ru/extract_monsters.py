"""Извлекает русские блоки статистики из SRD RU для стартовых монстров.

Источник: palikhov/srd-dnd-5e-ru, файл docs/SRD 51 BESTIARY Monsters A-Z(ru).docx
(перевод SRD 5.1, лицензия перевода CC-BY-SA-4.0; SRD 5.1 — CC-BY-4.0).

Использование:
  python3 tool/srd_ru/extract_monsters.py A-Z.docx NPC.docx MISC.docx > assets/data/srd_monsters_ru_part1.json
Скрипт только читает docx (zip + XML) и печатает JSON; ничего не скачивает.
"""
import json
import re
import sys
import zipfile

# id из assets/data/srd_monsters.json -> варианты заголовка в SRD RU (регистр не важен).
TARGETS = {
    "acolyte": ["Послушник", "Аколит"],
    "bandit": ["Разбойник", "Бандит"],
    "bandit-captain": ["Капитан разбойников", "Капитан бандитов", "Бандитский капитан"],
    "brown-bear": ["Бурый медведь"],
    "bugbear": ["Бугбир", "Багбир"],
    "cultist": ["Культист"],
    "dire-wolf": ["Ужасный волк", "Свирепый волк"],
    "giant-rat": ["Гигантская крыса"],
    "giant-spider": ["Гигантский паук"],
    "giant-wolf-spider": ["Гигантский волчий паук"],
    "gnoll": ["Гнолл"],
    "goblin": ["Гоблин"],
    "hobgoblin": ["Хобгоблин"],
    "ogre": ["Огр"],
    "orc": ["Орк"],
    "skeleton": ["Скелет"],
    "wolf": ["Волк"],
    "zombie": ["Зомби"],
}

# Строка размера и типа: «Средний гуманоид (...), мировоззрение». Запятая отличает её
# от названий вроде «Гигантская крыса».
SIZE_RE = re.compile(r"^(Крошечн|Маленьк|Средн|Больш|Огромн|Гигантск)\S*\s.*,")
ABIL = ["СИЛ", "ЛОВ", "ТЕЛ", "ИНТ", "МУД", "ХАР"]
SECTION_TITLES = {"Действия", "Реакции", "Легендарные Действия"}


def read_lines(path):
    xml = zipfile.ZipFile(path).read("word/document.xml").decode("utf-8")
    text = re.sub(r"</w:p>", "\n", xml)
    text = re.sub(r"<[^>]+>", "", text)
    return [l.strip() for l in text.split("\n") if l.strip()]


def find_blocks(lines):
    """Возвращает {имя_заголовка: (индекс, строки блока)}.

    Блок начинается со строки имени, за которой идёт строка размера и типа
    («Маленький гуманоид ...»). Конец блока — начало следующего блока.
    """
    # Заголовок блока: имя, строка размера и «Класс защиты» в ближайших строках.
    # Без последнего условия строки текста вида «Большой ...,» дают ложные блоки.
    sizes = [
        j for j in range(1, len(lines))
        if SIZE_RE.match(lines[j]) and not SIZE_RE.match(lines[j - 1])
        and any(l.lower().startswith("класс защиты") for l in lines[j + 1:j + 3])
    ]
    blocks = {}
    for n, j in enumerate(sizes):
        start = j - 1
        end = sizes[n + 1] - 1 if n + 1 < len(sizes) else len(lines)
        blocks.setdefault(lines[start].lower(), (start, lines[start:end]))
    return blocks


def split_inline(lines):
    """Отделяет «Опасность ...», которая в NPC-блоках стоит в одной строке с языками."""
    out = []
    for line in lines:
        m = re.search(r"\s((?:Опасность|Вызов) \S+ \([\d\s]+опыта\))", line)
        if m and not re.match(r"(Опасность|Вызов) ", line):
            out.append(line[: m.start()].strip())
            out.append(m.group(1))
        else:
            out.append(line)
    return out


def parse_block(block):
    out = {"typeLine": block[1], "traits": [], "actions": [], "reactions": [], "legendary": []}
    section = "traits"
    body = split_inline(block[2:])
    k = 0
    for line in body:
        if line in SECTION_TITLES:
            section = {"Действия": "actions", "Реакции": "reactions", "Легендарные Действия": "legendary"}[line]
            continue
        m = re.match(r"^Класс защиты (\d+)(.*)$", line, re.I)
        if m:
            out["ac"] = int(m.group(1))
            # В NPC-блоках на той же строке стоят хиты и скорость: отрезаем.
            note = re.split(r"\s+(?:Хиты|Скорость)\b", m.group(2))[0]
            out["acNote"] = note.strip(" ()")
            hp = re.search(r"Хиты (\d+) \(([^)]*)\)", line)
            if hp:
                out["hp"] = int(hp.group(1))
                out["hpFormula"] = hp.group(2)
            sp = re.search(r"Скорость ([^.]*)", line)
            if sp:
                out["speed"] = sp.group(1).strip()
            continue
        m = re.match(r"^Хиты (\d+) \((.*)\)$", line, re.I)
        if m:
            out["hp"] = int(m.group(1))
            out["hpFormula"] = m.group(2)
            continue
        if line.lower().startswith("скорость "):
            out["speed"] = line[len("Скорость "):].rstrip(".")
            continue
        if line in ABIL and k == 0:
            # Шесть заголовков характеристик, затем шесть значений.
            out["abilities"] = []
            continue
        if re.match(r"^\d+ \([+−\-]?\d+\)$", line) and len(out.get("abilities", [])) < 6:
            out["abilities"].append(line)
            continue
        for key, label in (("saves", "Спасброски"), ("skills", "Навыки"), ("senses", "Чувства"), ("languages", "Языки")):
            if re.match(label + " ", line, re.I):
                out[key] = line[len(label) + 1:]
                break
        else:
            # «Опасность» или «Вызов» (NPC-блоки); XP может содержать пробел-разделитель тысяч.
            m = re.match(r"^(?:Опасность|Вызов) (\S+) \(([\d\s]+) опыта\)", line, re.I)
            if m:
                out["cr"] = m.group(1)
                out["xp"] = int(m.group(2).replace(" ", ""))
                continue
            m = re.match(r"^([^.]+)\. (.*)$", line)
            # Новая запись — только если до точки короткое название с заглавной буквы.
            # Иначе это продолжение или описательный абзац.
            is_entry = bool(m) and len(m.group(1).split()) <= 5 and " - " not in m.group(1) \
                and not m.group(1)[0].islower() and not re.search(r"\b(это|обычно|является)\b", m.group(1))
            if is_entry and section in ("traits", "actions", "reactions", "legendary"):
                out[section].append({"name": m.group(1), "text": m.group(2)})
            elif section in ("traits", "actions", "reactions", "legendary") and out[section]:
                out[section][-1]["text"] += " " + line
            elif section in ("traits", "actions", "reactions", "legendary"):
                out[section].append({"name": "", "text": line})
    return out


def main():
    # Файлы перебираются по порядку; первый найденный блок побеждает.
    all_blocks = [find_blocks(read_lines(path)) for path in sys.argv[1:]]
    result, missing = [], []
    for mid, variants in TARGETS.items():
        hit = None
        for blocks in all_blocks:
            for v in variants:
                if v.lower() in blocks:
                    hit = blocks[v.lower()]
                    break
            if hit:
                break
        if hit is None:
            missing.append(mid)
            continue
        _, block = hit
        parsed = parse_block(block)
        parsed["id"] = mid
        parsed["nameRu"] = block[0]
        parsed["abilities"] = dict(zip(["str", "dex", "con", "int", "wis", "cha"], [
            {"score": int(v.split(" ")[0]), "mod": int(v.split("(")[1].rstrip(")").replace("−", "-").replace("+", ""))}
            for v in parsed.get("abilities", [])]))
        parsed["typeRu"] = parsed.pop("typeLine")
        result.append(parsed)
    json.dump({"source": "palikhov/srd-dnd-5e-ru, SRD 5.1 (перевод CC-BY-SA-4.0)",
               "monsters": result, "missing": missing}, sys.stdout, ensure_ascii=False, indent=1)
    sys.stdout.write("\n")


if __name__ == "__main__":
    main()
