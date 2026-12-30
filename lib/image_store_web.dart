import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Декодированные картинки, чтобы не разбирать base64 при каждой перерисовке.
final Map<String, Uint8List> _decoded = {};

Future<void> initImages() async {}

Future<String> saveImage(Uint8List bytes) async =>
    'data:image/jpeg;base64,${base64Encode(bytes)}';

Widget viewImage(String ref, BoxFit fit) {
  if (!ref.startsWith('data:')) return const SizedBox.shrink();
  final bytes = _decoded.putIfAbsent(ref, () {
    final comma = ref.indexOf(',');
    return base64Decode(ref.substring(comma + 1));
  });
  return Image.memory(
    bytes,
    fit: fit,
    gaplessPlayback: true,
    errorBuilder: (context, error, stack) => const SizedBox.shrink(),
  );
}

Future<void> deleteImage(String ref) async {
  _decoded.remove(ref);
}
