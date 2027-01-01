# Источники данных

`srd_monsters.json` — существа из System Reference Document 5.1 (правила D&D 5e, редакция 2014).

- Содержимое SRD 5.1 © Wizards of the Coast LLC, лицензия Creative Commons Attribution 4.0 (CC-BY-4.0).
- Структура и перевод в JSON: проект 5e-database (github.com/5e-bits/5e-database), лицензия MIT.
- Поля приведены к формату приложения; тексты способностей без изменений.

`srd_items.json` — снаряжение и магические предметы SRD 5.1 (CC-BY-4.0), структура и данные из 5e-database (MIT). Русские названия свойств оружия — из перевода 5e-database (`src/2014/ru`).

Русские поля предметов (`nameRu`, `descRu`, `descSource`) добавлены скриптом `tool/items_ru/merge.py`:
- `nameRu` — русские названия предметов (подготовлены вручную по терминам SRD RU и dnd.su). Названия магических предметов, для которых в dnd.su есть соответствие, взяты из справочника dnd.su (https://dnd.su/items/, `tool/items_ru/names_dndsu.py`); остальные сверены не полностью.
- `descRu` у снаряжения с `descSource: palihov` — русские тексты из палиховского перевода SRD 5.1 (github.com/palikhov/srd-dnd-5e-ru), лицензия CC-BY-SA-4.0, исходный текст SRD 5.1 — CC-BY-4.0 (Wizards of the Coast LLC). Извлечение: `tool/items_ru/extract_palihov.py`.
- `descRu` у магических предметов (`tool/items_ru/magic_desc_ru.json`, `descSource: own`) — русский перевод английского текста SRD 5.1 (© Wizards of the Coast LLC, CC-BY-4.0), выполненный для этого проекта. Имена предметов переведены по терминам SRD RU и dnd.su. Таблицы из описаний переведены в текстовый вид.
- `descRu` у снаряжения с `descSource: own` — описания, написанные самостоятельно по тексту SRD 5.1 (черновик; не копировались из других источников). Факты (свойства оружия, друидические и арканные фокусы, массы и вместимость) проверены по правилам D&D 5e (PHB 2014) и открытым справочникам; полная сверка с Handbook и постами игроков не выполнена, тексты нужно вычитать. Стоимость и вес снаряжения сверены с таблицами палихова (`palikhov/srd-dnd-5e-ru`, `docs/adventuring/equipment`) там, где в них есть строка; числа в описаниях сверены с исходным текстом SRD 5.1.

Русские названия существ (`nameRu` в `srd_monsters.json`) подготовлены по справочнику https://dnd.su/bestiary/ (сверка выполнена не для всех существ). Тексты описаний на dnd.su не копировались; описания способностей остаются на английском (SRD 5.1).

`srd_monsters_ru_part1.json` — русские блоки статистики существ (часть 1) из перевода SRD 5.1 проекта palikhov/srd-dnd-5e-ru (github.com/palikhov/srd-dnd-5e-ru). Лицензия перевода — CC-BY-SA-4.0; исходный текст SRD 5.1 — CC-BY-4.0 (Wizards of the Coast LLC). Файл производный от перевода, поэтому распространяется под CC-BY-SA-4.0. Извлечение: `tool/srd_ru/extract_monsters.py`.

`srd_monsters_ru_part2.json` — русские блоки статистики трёх существ (Бугбир, Огр, Гигантский волчий паук), переведённых вручную по SRD 5.1 (CC-BY-4.0, Wizards of the Coast LLC).

`srd_monsters_ru_part3.json` — русские блоки существ, сопоставленные с `srd_monsters.json` по AC, HP, CR и XP из того же перевода SRD 5.1 (palikhov/srd-dnd-5e-ru, CC-BY-SA-4.0). Сопоставление: `tool/srd_ru/extract_all.py`.


`srd_monsters_ru_part4.json` — 12 существ, переведённых вручную по SRD 5.1 (CC-BY-4.0, Wizards of the Coast LLC).
`srd_monsters_ru_part5.json` — 11 существ, переведённых вручную по SRD 5.1 (CC-BY-4.0, Wizards of the Coast LLC).
`srd_monsters_ru_part6.json` — 31 существо (оборотни, вампиры, драконы, дьяволы, фанатик культа и др.), переведённых вручную по SRD 5.1 (CC-BY-4.0, Wizards of the Coast LLC).

`srd_monsters.json`: у фанатика культа HP исправлен с 22 на 33 по формуле 6d8 + 6 и SRD 5.1 (в Open5e указано 22).

Части 1–3 извлечены из палиховского документа. Тексты способностей и заклинаний всех 280 существ этих частей переписаны заново (собственный перевод по SRD 5.1, CC-BY-4.0) и проверены скриптом `tool/srd_ru/apply_rewrites.py`.

## Шрифт Inter (`assets/fonts/`)

Шрифт Inter © The Inter Project Authors, лицензия SIL Open Font License 1.1 (текст лицензии: `assets/fonts/LICENSE-Inter-OFL.txt`). Файлы TTF сконвертированы из пакета `inter-ui` 4.1.1 (npm) без изменения начертаний.
