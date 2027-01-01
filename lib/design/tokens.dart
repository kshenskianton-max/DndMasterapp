import 'package:material_ui/material_ui.dart';

/// Токены дизайна EasySheet Master (тёмная тема). Без фиолетового.
/// Значения из EasySheet-Master-design.md, раздел 2.
class EsColors {
  const EsColors._();

  static const bg = Color(0xFF121214);
  static const s1 = Color(0xFF1B1B1F);
  static const s2 = Color(0xFF232328);
  static const s3 = Color(0xFF2C2C33);
  static const line = Color(0xFF2E2E35);
  static const pill = Color(0xFF34343C);
  static const ink = Color(0xFFF2F2F4);
  static const t2 = Color(0xFFB9BAC1);
  static const mu = Color(0xFF7D7F89);
  static const fabInk = Color(0xFF121214);

  static const green = Color(0xFF46A758);
  static const amber = Color(0xFFF5A524);
  static const red = Color(0xFFE5484D);
  static const blue = Color(0xFF3E8FD0);
  static const gray = Color(0xFF7D7F89);

  /// Неактивная вкладка нижнего меню.
  static const navInactive = Color(0xFF7D808A);

  /// Палитра меток (по порядку).
  static const labelPalette = <Color>[
    Color(0xFFE5484D),
    Color(0xFFF5A524),
    Color(0xFF46A758),
    Color(0xFF3E8FD0),
    Color(0xFFF2F2F4),
    Color(0xFF7D7F89),
  ];
}

/// Радиусы.
class EsRadius {
  const EsRadius._();

  static const card = 16.0;
  static const questTile = 14.0;
  static const button = 12.0;
  static const field = 12.0;
  static const map = 12.0;
  static const chip = 7.0;
  static const tag = 5.0;
  static const block = 10.0;
  static const sheetTop = 22.0;
  static const fab = 16.0;
  static const headerButton = 11.0;
}

/// Отступы и размеры.
class EsSpace {
  const EsSpace._();

  static const screen = 16.0;
  static const gap = 8.0;
  static const cardPad = 12.0;
  static const headerButton = 32.0;
  static const navHeight = 66.0;
  static const navPillWidth = 46.0;
  static const navPillHeight = 28.0;

  /// Минимальная зона касания.
  static const touch = 44.0;
}

/// Типографика (Inter, локально). Flutter знает только веса 100–900, поэтому
/// веса из ТЗ сведены к ближайшим: 650→600, 720→700, 750/760→800.
/// Начертания объявлены в pubspec.yaml.
class EsType {
  const EsType._();

  static const fontFamily = 'Inter';
  static final tabular = [FontFeature.tabularFigures()];

  /// Заголовок экрана: 19 / 760 / трекинг −0.03em.
  static const screenTitle = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.57,
    color: EsColors.ink,
  );

  /// Заголовок блока: 16 / 720.
  static const blockTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: EsColors.ink,
  );

  /// Название в карточке: 13 / 650.
  static const cardName = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: EsColors.ink,
  );

  /// Основной текст: 12.5 / 400 / высота строки 1.45.
  static const body = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: EsColors.ink,
  );

  /// Подпись в списке: 10.5 / 600 / mu.
  static const listCaption = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    color: EsColors.mu,
  );

  /// Подпись секции: 9.5 / 760 / верхний регистр / трекинг 0.12em.
  static const sectionLabel = TextStyle(
    fontSize: 9.5,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.14,
    color: EsColors.mu,
  );

  /// Бейдж-тег: 8.5 / 750 / верхний регистр.
  static const badge = TextStyle(
    fontSize: 8.5,
    fontWeight: FontWeight.w800,
    color: EsColors.t2,
  );
}

/// Названия, помеченные в ТЗ как «не окончательные».
/// Менять здесь, не в экранах.
class EsLabels {
  const EsLabels._();

  static const navCampaign = 'Кампания';
  static const navNotes = 'Заметки';
  static const navBattle = 'Бой';
  static const navMap = 'Карта';
  static const navLibrary = 'Библиотека';

  static const battleScreen = 'Бой';
  static const battleSizeSmall = 'Мелкий';
  static const battleSizeMedium = 'Средний';
  static const battleSizeLarge = 'Большой';
}
