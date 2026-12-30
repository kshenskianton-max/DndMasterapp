import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'image_store.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ImageStore.init();
  final prefs = await SharedPreferences.getInstance();
  final store = await AppStore.open(prefs);
  runApp(DndMasterApp(store: store));
}
