import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'image_store.dart';
import 'widgets.dart';

/// Выбор картинки из галереи. Пикер сам уменьшает её до 2048 пикселей
/// и сжимает в JPEG (качество 85), поэтому файлы остаются небольшими.
/// Возвращает ссылку на сохранённую картинку или null, если выбор отменён.
Future<String?> pickImageRef() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 2048,
    maxHeight: 2048,
    imageQuality: 85,
  );
  if (file == null) return null;
  return ImageStore.save(await file.readAsBytes());
}

/// Меню картинки: выбрать из галереи или убрать текущую.
Future<void> editImage(
  BuildContext context, {
  required String? current,
  required void Function(String? ref) apply,
}) async {
  final choice = await showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(tr(ctx, 'Картинка', 'Image')),
      children: [
        SimpleDialogOption(
          onPressed: () => Navigator.of(ctx).pop('pick'),
          child: Text(tr(ctx, 'Выбрать из галереи', 'Pick from gallery')),
        ),
        if (current != null)
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop('remove'),
            child: Text(tr(ctx, 'Убрать картинку', 'Remove image')),
          ),
      ],
    ),
  );
  if (choice == 'pick') {
    final ref = await pickImageRef();
    if (ref != null) apply(ref);
  } else if (choice == 'remove') {
    apply(null);
  }
}
