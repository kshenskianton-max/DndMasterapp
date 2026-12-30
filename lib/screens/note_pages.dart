import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Список заметок с поиском и фильтром по категории.
class NotesPage extends StatefulWidget {
  const NotesPage({super.key, required this.store});

  final AppStore store;

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  String _query = '';
  NoteCategory? _category;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final notes = widget.store.activeCampaign?.notes ?? const <Note>[];
        final visible = filterNotes(notes, query: _query, category: _category);
        return Scaffold(
          appBar: AppBar(title: Text(tr(context, 'Заметки', 'Notes'))),
          floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: Text(tr(context, 'Заметка', 'Note')),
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
                  labelText: tr(context, 'Поиск', 'Search'),
                ),
              ),
              const SizedBox(height: appGap),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(tr(context, 'Все', 'All')),
                    selected: _category == null,
                    onSelected: (_) => setState(() => _category = null),
                  ),
                  for (final category in NoteCategory.values)
                    ChoiceChip(
                      label: Text(noteCategoryLabel(context, category)),
                      selected: _category == category,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                ],
              ),
              const SizedBox(height: appGap),
              if (visible.isEmpty)
                HintText(tr(context, 'Заметок нет', 'No notes')),
              for (final note in visible)
                AppCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => NotePage(
                        store: widget.store,
                        note: note,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        note.title,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        noteCategoryLabel(context, note.category),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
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

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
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
        ],
      ),
    );
  }
}
