import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import '../engine.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Список заметок: поиск, фильтр по категории, разворачиваемые карточки.
class NotesPage extends StatefulWidget {
  const NotesPage({super.key, required this.store});

  final AppStore store;

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  String _query = '';
  NoteCategory? _category;
  final Set<String> _open = {};
  final Set<String> _revealed = {};

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final campaign = widget.store.activeCampaign;
        final notes = campaign?.notes ?? const <Note>[];
        final blocks = campaign?.plot.blocks ?? const <PlotBlock>[];
        final visible = filterNotes(notes, query: _query, category: _category);
        final unlinked = notes.where((n) => n.blockIds.isEmpty).length;
        return Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'Заметки', 'Notes')),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(22),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  tr(
                    context,
                    '${notes.length} карточек · $unlinked без привязки',
                    '${notes.length} cards · $unlinked unlinked',
                  ),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: Text(tr(context, '+ Заметка', '+ Note')),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => NotePage(store: widget.store),
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(appGap),
            children: [
              TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  labelText: tr(context, 'Поиск по имени и тексту', 'Search'),
                ),
              ),
              const SizedBox(height: appGap),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(
                      '${tr(context, 'Все', 'All')} · ${notes.length}',
                    ),
                    selected: _category == null,
                    onSelected: (_) => setState(() => _category = null),
                  ),
                  for (final category in NoteCategory.values)
                    ChoiceChip(
                      label: Text(
                        '${noteCategoryLabel(context, category)} · '
                        '${notes.where((n) => n.category == category).length}',
                      ),
                      selected: _category == category,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                ],
              ),
              const SizedBox(height: appGap),
              if (visible.isEmpty)
                HintText(tr(context, 'Заметок пока нет', 'No notes yet')),
              for (final category in NoteCategory.values)
                if (visible.any((n) => n.category == category)) ...[
                  SectionTitle(
                    title:
                        '${noteCategoryLabel(context, category)} · '
                        '${visible.where((n) => n.category == category).length}',
                  ),
                  for (final note in visible)
                    if (note.category == category)
                      _NoteCard(
                        note: note,
                        blocks: blocks,
                        open: _open.contains(note.id),
                        revealed: _revealed.contains(note.id),
                        onToggle: () => setState(() {
                          if (!_open.remove(note.id)) _open.add(note.id);
                        }),
                        onReveal: () => setState(() {
                          if (!_revealed.remove(note.id)) {
                            _revealed.add(note.id);
                          }
                        }),
                        onEdit: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                NotePage(store: widget.store, note: note),
                          ),
                        ),
                      ),
                ],
              // Отступ, чтобы «+ Заметка» не перекрывала последний элемент.
              const SizedBox(height: 120),
            ],
          ),
        );
      },
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.blocks,
    required this.open,
    required this.revealed,
    required this.onToggle,
    required this.onReveal,
    required this.onEdit,
  });

  final Note note;
  final List<PlotBlock> blocks;
  final bool open;
  final bool revealed;
  final VoidCallback onToggle;
  final VoidCallback onReveal;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final linked = [
      for (var i = 0; i < blocks.length; i++)
        if (note.blockIds.contains(blocks[i].id)) (i + 1, blocks[i]),
    ];
    return AppCard(
      onTap: onToggle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(note.title, style: textTheme.titleSmall)),
              Text(
                noteCategoryLabel(context, note.category),
                style: textTheme.labelSmall,
              ),
              Icon(open ? Icons.expand_less : Icons.expand_more),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            note.body,
            maxLines: open ? null : 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          if (linked.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                border: Border.all(color: EsColors.amber),
                borderRadius: BorderRadius.circular(EsRadius.chip),
              ),
              child: Text(
                tr(context, 'без привязки', 'unlinked'),
                style: textTheme.labelSmall?.copyWith(color: EsColors.amber),
              ),
            )
          else
            Text(
              tr(
                context,
                'блок ${linked.first.$1} · ${linked.first.$2.title}',
                'block ${linked.first.$1} · ${linked.first.$2.title}',
              ),
              style: textTheme.labelSmall,
            ),
          if (open) ...[
            const SizedBox(height: 8),
            if (note.body.isNotEmpty)
              Text(note.body, style: textTheme.bodyMedium),
            if (note.secret.isNotEmpty) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: onReveal,
                icon: Icon(
                  revealed ? Icons.lock_open : Icons.lock_outline,
                  size: 18,
                ),
                label: Text(
                  revealed
                      ? tr(context, 'Скрыть секрет', 'Hide secret')
                      : tr(
                          context,
                          'Показать секрет · только мастер',
                          'Show secret · GM only',
                        ),
                ),
              ),
              if (revealed)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(note.secret, style: textTheme.bodyMedium),
                ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (number, block) in linked)
                  Chip(
                    avatar: CircleAvatar(
                      radius: 9,
                      backgroundColor: scheme.primary,
                      child: Text('$number', style: textTheme.labelSmall),
                    ),
                    label: Text(block.title.isEmpty ? '—' : block.title),
                  ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                onPressed: onEdit,
                child: Text(tr(context, 'Изменить', 'Edit')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Создание и редактирование заметки.
class NotePage extends StatefulWidget {
  const NotePage({super.key, required this.store, this.note});

  final AppStore store;
  final Note? note;

  @override
  State<NotePage> createState() => _NotePageState();
}

class _NotePageState extends State<NotePage> {
  late final TextEditingController _title = TextEditingController(
    text: widget.note?.title ?? '',
  );
  late final TextEditingController _body = TextEditingController(
    text: widget.note?.body ?? '',
  );
  late NoteCategory _category = widget.note?.category ?? NoteCategory.other;
  late final TextEditingController _secret = TextEditingController(
    text: widget.note?.secret ?? '',
  );

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _secret.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    widget.store.saveNote(
      Note(
        id: widget.note?.id ?? newId(),
        title: title,
        body: _body.text,
        category: _category,
        updatedAt: DateTime.now(),
        blockIds: widget.note?.blockIds ?? const [],
        secret: _secret.text.trim(),
      ),
    );
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final note = widget.note;
    if (note == null) return;
    final ok = await confirmDialog(
      context,
      title: tr(context, 'Удалить заметку?', 'Delete note?'),
      message: note.title,
      confirmLabel: tr(context, 'Удалить', 'Delete'),
    );
    if (!ok) return;
    widget.store.deleteNote(note.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.note == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isNew
              ? tr(context, 'Новая заметка', 'New note')
              : tr(context, 'Заметка', 'Note'),
        ),
        actions: [
          if (!isNew)
            IconButton(
              tooltip: tr(context, 'Удалить', 'Delete'),
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
          IconButton(
            tooltip: tr(context, 'Сохранить', 'Save'),
            icon: const Icon(Icons.check),
            onPressed: _save,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(appGap),
        children: [
          TextField(
            controller: _title,
            autofocus: isNew,
            decoration: InputDecoration(
              labelText: tr(context, 'Название', 'Title'),
            ),
          ),
          const SizedBox(height: appGap),
          DropdownButtonFormField<NoteCategory>(
            initialValue: _category,
            decoration: InputDecoration(
              labelText: tr(context, 'Категория', 'Category'),
            ),
            items: [
              for (final category in NoteCategory.values)
                DropdownMenuItem<NoteCategory>(
                  value: category,
                  child: Text(noteCategoryLabel(context, category)),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _category = value);
            },
          ),
          const SizedBox(height: appGap),
          TextField(
            controller: _body,
            minLines: 4,
            maxLines: 12,
            decoration: InputDecoration(
              labelText: tr(context, 'Текст', 'Text'),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: appGap),
          TextField(
            controller: _secret,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: tr(
                context,
                'Секрет (только мастер)',
                'Secret (GM only)',
              ),
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
    );
  }
}
