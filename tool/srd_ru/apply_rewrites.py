"""Применяет переписанный текст способностей из tool/srd_ru/rewrite/*.py к частям перевода.

Статы (AC, HP, CR, XP, скорость, чувства и т.д.) не меняются. Если в батче нет ключа
(traits/actions/reactions/legendary), список очищается: в SRD у существа этого раздела нет.
Проверки: нет латиницы в новых строках; число действий совпадает с srd_monsters.json.
"""
import glob
import importlib.util
import json
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(__file__), '..', '..')
DATA = os.path.join(ROOT, 'assets', 'data')
REWRITE_DIR = os.path.join(os.path.dirname(__file__), 'rewrite')
LAT = re.compile(r'[A-Za-z]')
KEYS = ('traits', 'actions', 'reactions', 'legendary')


def load_rewrites():
    merged = {}
    for path in sorted(glob.glob(os.path.join(REWRITE_DIR, 'batch*.py'))):
        spec = importlib.util.spec_from_file_location(os.path.basename(path)[:-3], path)
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        for mid, block in mod.REWRITE.items():
            if mid in merged:
                sys.exit(f'дубликат id в батчах: {mid}')
            merged[mid] = block
    return merged


def main():
    en = {m['id']: m for m in json.load(open(os.path.join(DATA, 'srd_monsters.json')))}
    rewrites = load_rewrites()
    done = set()
    errors = []
    for path in sorted(glob.glob(os.path.join(DATA, 'srd_monsters_ru_part*.json'))):
        doc = json.load(open(path))
        changed = False
        for m in doc['monsters']:
            block = rewrites.get(m['id'])
            if block is None:
                continue
            for key in KEYS:
                items = block.get(key, [])
                for name, text in items:
                    if LAT.search(name) or LAT.search(text):
                        errors.append(f"{m['id']} {key}: латиница в «{name}»")
                want = len(en[m['id']].get(key, []))
                if want != len(items):
                    errors.append(f"{m['id']} {key}: в SRD {want}, в переводе {len(items)}")
                m[key] = [{'name': n, 'text': t} for n, t in items]
            done.add(m['id'])
            changed = True
        if changed:
            open(path, 'w').write(json.dumps(doc, ensure_ascii=False, indent=1))
    missing = set(rewrites) - done
    if missing:
        errors.append(f'нет в частях перевода: {sorted(missing)}')
    for e in errors:
        print('ОШИБКА:', e)
    print(f'переписано существ: {len(done)}')
    if errors:
        sys.exit(1)


if __name__ == '__main__':
    main()
