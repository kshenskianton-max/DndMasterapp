# -*- coding: utf-8 -*-
"""Собирает magic_desc_ru.json из партий magic/b*.py.

Формат: {id: {"desc": [абзацы], "source": "own"}}.
Строки таблиц (с «|») превращаются в читаемый текст «ячейка — ячейка».
Запуск из корня: python3 tool/items_ru/build_magic.py
"""
import glob
import importlib
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, 'magic'))
OUT = os.path.join(HERE, 'magic_desc_ru.json')


def table_row(line: str) -> str:
    cells = [c.strip() for c in line.strip().strip('|').split('|')]
    return ' — '.join(c for c in cells if c)


def paragraphs(body: str) -> list:
    out = []
    for raw in body.split('\n'):
        line = raw.strip()
        if not line:
            continue
        if re.fullmatch(r'\|[\s\-|]+\|', line):
            continue
        if line.startswith('|'):
            line = table_row(line)
        elif line.startswith('* '):
            line = '• ' + line[2:]
        line = re.sub(r'(?<![А-Яа-яЁёA-Za-z])(\d*)д(\d+)', r'\1к\2', line)
        line = line.replace('Вальхалл', 'Валгалл').replace('дворф', 'дварф')
        out.append(line)
    return out


def main() -> None:
    result = {}
    for path in sorted(glob.glob(os.path.join(HERE, 'magic', 'b*.py'))):
        mod = importlib.import_module(os.path.basename(path)[:-3])
        for item_id, (_rarity, body) in mod.D.items():
            if item_id in result:
                raise SystemExit(f'duplicate id: {item_id}')
            result[item_id] = {'desc': paragraphs(body), 'source': 'own'}
    with open(OUT, 'w', encoding='utf-8') as f:
        json.dump(result, f, ensure_ascii=False, indent=1)
    print('magic descriptions:', len(result))


if __name__ == '__main__':
    main()
