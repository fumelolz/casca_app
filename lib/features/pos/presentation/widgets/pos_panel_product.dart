import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_remote_image.dart';
import 'package:material_ui/material_ui.dart';

const double _photoRatio = 2;

class PosPanelProduct extends StatelessWidget {
  const PosPanelProduct({
    super.key,
    required this.item,
    required this.price,
    this.included = '',
  });

  final PosCatalogItemModel item;
  final double price;
  final String included;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space3,
      children: [
        if (item.imagePaths.isNotEmpty)
          ClipRRect(
            borderRadius: CascaRadius.md,
            child: AspectRatio(
              aspectRatio: _photoRatio,
              child: ColoredBox(
                color: colors.backgroundHover,
                child: CascaRemoteImage(paths: item.imagePaths),
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: CascaSpacing.space3,
          children: [
            Expanded(
              child: Text(item.displayName, style: textTheme.titleMedium),
            ),
            Text(
              formatMoney(price),
              style: textTheme.titleMedium?.copyWith(color: colors.primary),
            ),
          ],
        ),
        if (included.isNotEmpty)
          Text(
            included,
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
      ],
    );
  }
}
