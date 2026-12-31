# -*- coding: utf-8 -*-
"""Извлекает русские описания снаряжения из палиховского SRD RU (CC-BY-SA-4.0).

Использование: python3 extract_palihov.py <корень архива srd-dnd-5e-ru> > palihov_gear.json
Сопоставление заголовков абзацев (жирный текст в начале) с id предметов ниже.
"""
import json
import re
import sys
from pathlib import Path

# заголовок абзаца (без точки) -> список id предметов, которым он соответствует
MAP = {
    'Кислота': ['acid-vial'],
    'Алхимический огонь': ['alchemists-fire-flask'],
    'Противоядие': ['antitoxin-vial'],
    'Металлические шарики': ['ball-bearings-bag-of-1000'],
    'Блок и лебёдка': ['block-and-tackle'],
    'Книга': ['book'],
    'Шипы-«чеснок»': ['caltrops'],
    'Свеча': ['candle'],
    'Колчан для арбалетных болтов': ['case-crossbow-bolt'],
    'Контейнер для карт и свитков': ['case-map-or-scroll'],
    'Цепь': ['chain-10-feet'],
    'Набор верхолаза': ['climbers-kit'],
    'Мешочек с компонентами': ['component-pouch'],
    'Ломик': ['crowbar'],
    'Комплект для рыбалки': ['fishing-tackle'],
    'Набор лекаря': ['healers-kit'],
    'Святая вода': ['holy-water-flask'],
    'Охотничий капкан': ['hunting-trap'],
    'Лампа': ['lamp'],
    'Фонарь, бычий глаз': ['lantern-bullseye'],
    'Фонарь, закрытый': ['lantern-hooded'],
    'Замок': ['lock'],
    'Увеличительное стекло': ['magnifying-glass'],
    'Кандалы': ['manacles'],
    'Столовый набор': ['mess-kit'],
    'Масло': ['oil-flask'],
    'Яд, базовый': ['poison-basic-vial'],
    'Сумка': ['pouch'],
    'Колчан': ['quiver'],
    'Ручной таран': ['ram-portable'],
    'Рационы': ['rations-1-day'],
    'Веревка': ['rope-hempen-50-feet'],
    'Торговые весы': ['scale-merchants'],
    'Книга заклинаний': ['spellbook'],
    'Подзорная труба': ['spyglass'],
    'Палатка': ['tent-two-person'],
    'Трутница': ['tinderbox'],
    'Факел': ['torch'],
    # доспехи
    'Стёганый доспех': ['padded-armor'],
    'Кожаный доспех': ['leather-armor'],
    'Проклёпанная кожа': ['studded-leather-armor'],
    'Сыромятный доспех': ['hide-armor'],
    'Кольчужная рубаха': ['chain-shirt'],
    'Чешуйчатый доспех': ['scale-mail'],
    'Кираса': ['breastplate'],
    'Полулаты': ['half-plate-armor'],
    'Колечный доспех': ['ring-mail'],
    'Кольчуга': ['chain-mail'],
    'Пластинчатый доспех': ['splint-armor'],
    'Латный доспех': ['plate-armor'],
    'Щиты': ['shield'],
    # наборы
    'Набор взломщика (16 зм)': ['burglars-pack'],
    'Набор дипломата (39 зм)': ['diplomats-pack'],
    'Набор исследователя подземелий (12 зм)': ['dungeoneers-pack'],
    'Набор артиста (40 зм)': ['entertainers-pack'],
    'Набор путешественника (10 зм)': ['explorers-pack'],
    'Набор священника (19 зм)': ['priests-pack'],
    'Набор учёного (40 зм)': ['scholars-pack'],
    # инструменты
    'Набор для грима': ['disguise-kit'],
    'Набор для фальсификации': ['forgery-kit'],
    'Набор травника': ['herbalism-kit'],
    'Инструменты навигатора': ['navigators-tools'],
    'Инструменты отравителя': ['poisoners-kit'],
    'Воровские инструменты': ['thieves-tools'],
    # транспорт
    'Гребные Суда': ['rowboat', 'keelboat'],
}

# Общие абзацы (для групп предметов): заголовок -> ids
GROUP = {
    'Доспехи для верховых животных': [i for i in [
        'barding-padded', 'barding-leather', 'barding-studded-leather', 'barding-hide',
        'barding-chain-shirt', 'barding-scale-mail', 'barding-breastplate', 'barding-half-plate',
        'barding-ring-mail', 'barding-chain-mail', 'barding-splint', 'barding-plate']],
    'Седла': ['saddle-exotic', 'saddle-military', 'saddle-pack', 'saddle-riding'],
}

HEADER = re.compile(r'^\*\*([^*]+?)\.?\*\*\s*(.*)$', re.S)


def clean(text: str) -> str:
    text = re.sub(r'\s+', ' ', text).strip()
    return text


def main(root: str) -> None:
    base = Path(root) / 'docs' / 'adventuring' / 'equipment'
    out: dict[str, dict] = {}
    for md in sorted(base.glob('*.md')):
        for block in md.read_text(encoding='utf-8').split('\n\n'):
            block = block.strip()
            m = HEADER.match(block)
            if not m:
                continue
            title = m.group(1).strip()
            body = clean(m.group(2))
            if not body:
                continue
            ids = MAP.get(title, [])
            if title in GROUP:
                ids = GROUP[title]
            for item_id in ids:
                out.setdefault(item_id, {'desc': [], 'source': 'palihov'})
                if not out[item_id]['desc']:
                    out[item_id]['desc'] = [f'{title}. {body}']
    json.dump(out, sys.stdout, ensure_ascii=False, indent=1)
    sys.stdout.write('\n')


if __name__ == '__main__':
    main(sys.argv[1])
