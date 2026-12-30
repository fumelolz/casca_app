import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_photo.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:material_ui/material_ui.dart';

const double _photoSize = 72;

class PosPanelProduct extends StatelessWidget {
  const PosPanelProduct({super.key, required this.item, required this.price});

  final PosCatalogItemModel item;
  final double price;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      spacing: CascaSpacing.space3,
      children: [
        if (item.thumbnailPaths.isNotEmpty)
          PosPhoto(paths: item.thumbnailPaths, size: _photoSize),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CascaSpacing.space1,
            children: [
              Text(item.displayName, style: textTheme.titleMedium),
              Text(
                formatMoney(price),
                style: textTheme.titleMedium?.copyWith(
                  color: context.casca.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
