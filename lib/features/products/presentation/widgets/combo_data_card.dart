import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/products/domain/combo_form_rules.dart';
import 'package:casca_app/features/products/presentation/widgets/product_category_field.dart';
import 'package:casca_app/features/products/presentation/widgets/product_photos_field.dart';
import 'package:casca_app/shared/ui/casca_barcode_scanner.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _twoColumnsWidth = 480;

class ComboDataFields {
  ComboDataFields({
    String? name,
    String? price,
    String? description,
    String? barcode,
    this.categoryId,
  }) : name = TextEditingController(text: name),
       price = TextEditingController(text: price),
       description = TextEditingController(text: description),
       barcode = TextEditingController(text: barcode);

  final TextEditingController name;
  final TextEditingController price;
  final TextEditingController description;
  final TextEditingController barcode;
  String? categoryId;

  void dispose() {
    for (final controller in [name, price, description, barcode]) {
      controller.dispose();
    }
  }
}

class ComboDataCard extends ConsumerStatefulWidget {
  const ComboDataCard({
    super.key,
    required this.fields,
    required this.onChanged,
    required this.showMore,
    required this.onToggleMore,
    this.productId,
    this.currentCategoryId,
    this.currentCategoryName,
  });

  final ComboDataFields fields;
  final VoidCallback onChanged;
  final bool showMore;
  final VoidCallback onToggleMore;
  final String? productId;
  final String? currentCategoryId;
  final String? currentCategoryName;

  @override
  ConsumerState<ComboDataCard> createState() => _ComboDataCardState();
}

class _ComboDataCardState extends ConsumerState<ComboDataCard> {
  ComboDataFields get _fields => widget.fields;

  void _setCategory(String? id) {
    setState(() => _fields.categoryId = id);
    widget.onChanged();
  }

  Widget _name() => CascaField(
    label: 'Nombre del combo',
    child: CascaInput(
      controller: _fields.name,
      hintText: 'Por ejemplo: Combo de alitas',
      maxLength: comboNameMaxLength,
      textInputAction: TextInputAction.next,
    ),
  );

  Widget _category() => ProductCategoryField(
    value: _fields.categoryId,
    currentId: widget.currentCategoryId,
    currentName: widget.currentCategoryName,
    onChanged: _setCategory,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return CascaCard(
      padding: const EdgeInsets.all(CascaSpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          const ComboSectionTitle(
            icon: CascaIcons.clipboardList,
            title: 'Información general',
          ),
          LayoutBuilder(
            builder: (context, constraints) =>
                constraints.maxWidth < _twoColumnsWidth
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: CascaSpacing.space4,
                    children: [_name(), _category()],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: CascaSpacing.space4,
                    children: [
                      Expanded(child: _name()),
                      Expanded(child: _category()),
                    ],
                  ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: CascaLink(
              label: widget.showMore ? 'Ocultar detalles' : 'Más detalles',
              color: colors.primary,
              onTap: widget.onToggleMore,
            ),
          ),
          if (widget.showMore) ...[
            ProductPhotosField(productId: widget.productId),
            CascaField(
              label: 'Descripción',
              child: CascaInput(
                controller: _fields.description,
                hintText: 'Descripción del combo',
                maxLength: comboDescriptionMaxLength,
                lines: 3,
              ),
            ),
            CascaField(
              label: 'Código de barras',
              child: CascaInput(
                controller: _fields.barcode,
                hintText: 'Escanea o escribe el código',
                maxLength: comboBarcodeMaxLength,
                action: cascaScanButton(
                  context,
                  ref,
                  controller: _fields.barcode,
                  maxLength: comboBarcodeMaxLength,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ComboSectionTitle extends StatelessWidget {
  const ComboSectionTitle({super.key, required this.icon, required this.title});

  final String icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: CascaSpacing.space2,
      children: [
        CascaIcon(
          icon,
          size: CascaSpacing.space5,
          color: context.casca.textSecondary,
        ),
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    );
  }
}
