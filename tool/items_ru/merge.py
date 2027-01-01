# -*- coding: utf-8 -*-
"""Сливает русские поля в assets/data/srd_items.json.

Поля: nameRu (всегда), descRu (список абзацев или null), descSource
('palihov' — CC-BY-SA-4.0 из палиховского SRD RU; 'own' — собственный черновик;
null — описания ещё нет).
Запуск из корня репозитория: python3 tool/items_ru/merge.py
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from names import NAMES  # noqa: E402
from names_magic import NAMES_MAGIC  # noqa: E402
from names_dndsu import NAMES_DNDSU  # noqa: E402
from own_gear import OWN  # noqa: E402

PATH = os.path.join(HERE, '..', '..', 'assets', 'data', 'srd_items.json')
PALIHOV = os.path.join(HERE, 'palihov_gear.json')


def main() -> None:
    with open(PATH, encoding='utf-8') as f:
        items = json.load(f)
    with open(PALIHOV, encoding='utf-8') as f:
        palihov = json.load(f)
    names = {**NAMES, **NAMES_MAGIC, **NAMES_DNDSU}
    # Магические описания добавляются отдельными партиями: magic_desc_ru.json.
    magic_path = os.path.join(HERE, 'magic_desc_ru.json')
    magic = {}
    if os.path.exists(magic_path):
        with open(magic_path, encoding='utf-8') as f:
            magic = json.load(f)

    for item in items:
        item_id = item['id']
        item['nameRu'] = names[item_id]
        if item['kind'] == 'equipment':
            if item_id in palihov:
                item['descRu'] = palihov[item_id]['desc']
                item['descSource'] = 'palihov'
            elif item_id in OWN:
                item['descRu'] = [OWN[item_id]]
                item['descSource'] = 'own'
            else:
                item['descRu'] = None
                item['descSource'] = None
        else:
            if item_id in magic:
                item['descRu'] = magic[item_id]['desc']
                item['descSource'] = magic[item_id].get('source', 'own')
            else:
                item['descRu'] = None
                item['descSource'] = None

    with open(PATH, 'w', encoding='utf-8') as f:
        json.dump(items, f, ensure_ascii=False, separators=(',', ':'))
    print(f'items: {len(items)}')
    print('ru names:', sum(1 for i in items if i.get('nameRu')))
    print('ru desc:', sum(1 for i in items if i.get('descRu')))


if __name__ == '__main__':
    main()
