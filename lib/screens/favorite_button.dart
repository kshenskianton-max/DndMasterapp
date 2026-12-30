import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../widgets.dart';

/// Ключ записи справочника для избранного и недавних.
String monsterKey(String id) => 'm:$id';
String itemKey(String id) => 'i:$id';

/// Звёздочка избранного в шапке страницы существа или предмета.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.store, required this.itemKey});

  final AppStore store;
  final String itemKey;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final on = store.isFavorite(itemKey);
        return IconButton(
          tooltip: on
              ? tr(context, 'Убрать из избранного', 'Remove from favorites')
              : tr(context, 'В избранное', 'Add to favorites'),
          icon: Icon(on ? Icons.star : Icons.star_outline),
          onPressed: () => store.toggleFavorite(itemKey),
        );
      },
    );
  }
}
