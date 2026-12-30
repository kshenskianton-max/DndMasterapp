import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'image_store_io.dart'
    if (dart.library.js_interop) 'image_store_web.dart'
    as impl;

/// Хранилище картинок карты и поля боя.
///
/// На телефоне и компьютере файлы лежат в папке приложения, в данных
/// хранится только имя файла. В веб-версии файловой системы нет, поэтому
/// картинка хранится как data-URL прямо в данных.
class ImageStore {
  const ImageStore._();

  /// Вызывается один раз при запуске, до показа интерфейса.
  static Future<void> init() => impl.initImages();

  /// Сохраняет JPEG-байты и возвращает ссылку для данных.
  static Future<String> save(Uint8List bytes) => impl.saveImage(bytes);

  /// Виджет картинки по ссылке; при ошибке — пустой блок.
  static Widget view(String ref, {BoxFit fit = BoxFit.cover}) =>
      impl.viewImage(ref, fit);

  /// Удаляет файл по ссылке (на вебе ничего не делает).
  static Future<void> delete(String ref) => impl.deleteImage(ref);
}
