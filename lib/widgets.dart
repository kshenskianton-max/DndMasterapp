import 'package:material_ui/material_ui.dart';

import 'data.dart';
import 'models.dart';

/// Базовый отступ между элементами (как lssGap в EasySheet).
const double appGap = 12;

/// Выбор текста по языку интерфейса: русский или английский.
String tr(BuildContext context, String ru, String en) {
  return Localizations.localeOf(context).languageCode == 'ru' ? ru : en;
}

String levelModeLabel(BuildContext context, LevelMode mode) {
  return switch (mode) {
    LevelMode.xp => tr(context, 'По опыту', 'By XP'),
    LevelMode.milestone => tr(context, 'По этапам', 'By milestones'),
  };
}

String questKindLabel(BuildContext context, QuestKind kind) {
  return switch (kind) {
    QuestKind.main => tr(context, 'Основной', 'Main'),
    QuestKind.side => tr(context, 'Побочный', 'Side'),
  };
}

String questStatusLabel(BuildContext context, QuestStatus status) {
  return switch (status) {
    QuestStatus.active => tr(context, 'Активен', 'Active'),
    QuestStatus.completed => tr(context, 'Выполнен', 'Completed'),
    QuestStatus.failed => tr(context, 'Провален', 'Failed'),
  };
}

String noteCategoryLabel(BuildContext context, NoteCategory category) {
  return switch (category) {
    NoteCategory.npc => tr(context, 'NPC', 'NPC'),
    NoteCategory.place => tr(context, 'Места', 'Places'),
    NoteCategory.organization => tr(context, 'Организации', 'Organizations'),
    NoteCategory.plot => tr(context, 'Сюжет', 'Plot'),
    NoteCategory.other => tr(context, 'Прочее', 'Other'),
  };
}

String themeModeLabel(BuildContext context, AppThemeMode mode) {
  return switch (mode) {
    AppThemeMode.dark => tr(context, 'Тёмная', 'Dark'),
    AppThemeMode.light => tr(context, 'Светлая', 'Light'),
    AppThemeMode.neutralLight => tr(
      context,
      'Нейтральная светлая',
      'Neutral light',
    ),
    AppThemeMode.neutralDark => tr(
      context,
      'Нейтральная тёмная',
      'Neutral dark',
    ),
  };
}

String classLabel(BuildContext context, String classKey) {
  for (final info in dndClasses) {
    if (info.key == classKey) return tr(context, info.ru, info.en);
  }
  return classKey;
}

String formatDateTime(DateTime value) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(value.day)}.${two(value.month)}.${value.year} '
      '${two(value.hour)}:${two(value.minute)}';
}

/// Карточка: компактная, нажатие открывает подробности.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(12),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.title, this.actions = const []});

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: appGap, bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleSmall),
          ),
          ...actions,
        ],
      ),
    );
  }
}

class HintText extends StatelessWidget {
  const HintText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final label = actionLabel;
    final action = onAction;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: muted),
            const SizedBox(height: appGap),
            Text(message, textAlign: TextAlign.center),
            if (label != null && action != null) ...[
              const SizedBox(height: appGap),
              FilledButton(onPressed: action, child: Text(label)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Диалог подтверждения опасного действия. Возвращает true при согласии.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(tr(dialogContext, 'Отмена', 'Cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Диалог ввода одной строки. Возвращает текст или null при отмене.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  required String label,
  String initial = '',
  bool multiline = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _PromptDialog(
      title: title,
      label: label,
      initial: initial,
      multiline: multiline,
    ),
  );
}

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.label,
    required this.initial,
    required this.multiline,
  });

  final String title;
  final String label;
  final String initial;
  final bool multiline;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 1,
        maxLines: widget.multiline ? 5 : 1,
        decoration: InputDecoration(labelText: widget.label),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tr(context, 'Отмена', 'Cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: Text(tr(context, 'Сохранить', 'Save')),
        ),
      ],
    );
  }
}

/// Изменение опыта: число (минус — списание) и причина.
typedef XpChange = ({int amount, String reason});

Future<XpChange?> showXpDialog(BuildContext context, {required String title}) {
  return showDialog<XpChange>(
    context: context,
    builder: (_) => _XpDialog(title: title),
  );
}

class _XpDialog extends StatefulWidget {
  const _XpDialog({required this.title});

  final String title;

  @override
  State<_XpDialog> createState() => _XpDialogState();
}

class _XpDialogState extends State<_XpDialog> {
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _reason = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = int.tryParse(_amount.text.trim());
    if (amount == null || amount == 0) return;
    Navigator.of(context).pop((amount: amount, reason: _reason.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _amount,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            decoration: InputDecoration(
              labelText: tr(
                context,
                'Опыт (минус — вычесть)',
                'XP (minus to subtract)',
              ),
            ),
          ),
          TextField(
            controller: _reason,
            decoration: InputDecoration(
              labelText: tr(context, 'Причина', 'Reason'),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tr(context, 'Отмена', 'Cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(tr(context, 'Применить', 'Apply')),
        ),
      ],
    );
  }
}
