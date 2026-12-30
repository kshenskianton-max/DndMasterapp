import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

Directory? _dir;

Future<Directory> _imagesDir() async {
  final existing = _dir;
  if (existing != null) return existing;
  final base = await getApplicationDocumentsDirectory();
  final dir = Directory('${base.path}${Platform.pathSeparator}images');
  if (!await dir.exists()) await dir.create(recursive: true);
  _dir = dir;
  return dir;
}

Future<void> initImages() => _imagesDir();

Future<String> saveImage(Uint8List bytes) async {
  final dir = await _imagesDir();
  final name = '${DateTime.now().microsecondsSinceEpoch}.jpg';
  await File(
    '${dir.path}${Platform.pathSeparator}$name',
  ).writeAsBytes(bytes, flush: true);
  return name;
}

Widget viewImage(String ref, BoxFit fit) {
  final dir = _dir;
  if (dir == null) return const SizedBox.shrink();
  return Image.file(
    File('${dir.path}${Platform.pathSeparator}$ref'),
    fit: fit,
    gaplessPlayback: true,
    errorBuilder: (context, error, stack) => const SizedBox.shrink(),
  );
}

Future<void> deleteImage(String ref) async {
  final dir = _dir;
  if (dir == null) return;
  final file = File('${dir.path}${Platform.pathSeparator}$ref');
  if (await file.exists()) await file.delete();
}
