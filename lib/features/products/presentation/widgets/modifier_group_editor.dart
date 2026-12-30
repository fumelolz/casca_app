import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_option_rows.dart';
import 'package:casca_app/features/products/domain/modifier_group_rules.dart';
import 'package:casca_app/features/products/domain/product_form_rules.dart';
import 'package:casca_app/features/products/presentation/widgets/combo_data_card.dart';
import 'package:casca_app/features/products/presentation/widgets/modifier_group_fields.dart';
import 'package:casca_app/features/products/presentation/widgets/product_form_fields.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_icon_button.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:casca_app/shared/ui/casca_switch.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const double _priceWidth = 132;
const double _countWidth = 120;
const double _handleSize = 32;
const double _singleLineWidth = 460;

class ModifierGroupEditor extends StatelessWidget {
  const ModifierGroupEditor({
    super.key,
    required this.fields,
    required this.onChanged,
  });

  final ModifierGroupFields fields;
  final VoidCallback onChanged;

  void _add() {
    final modifier = ModifierFields();
    fields.modifiers.add(modifier);
    onChanged();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => modifier.nameFocus.requestFocus(),
    );
  }

  void _remove(ModifierFields modifier) {
    fields.modifiers.remove(modifier);
    onChanged();
    WidgetsBinding.instance.addPostFrameCallback((_) => modifier.dispose());
  }

  void _move(int from, int to) {
    fields.modifiers.insert(to, fields.modifiers.removeAt(from));
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      onChanged: onChanged,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          _Section(
            icon: CascaIcons.clipboardList,
            title: 'Información general',
            children: _general(context),
          ),
          _Section(
            icon: CascaIcons.list,
            title: '¿Qué puede elegir el cliente?',
            children: _options(context),
          ),
          _Section(
            icon: CascaIcons.circleCheck,
            title: '¿Cuántas puede elegir?',
            children: _selection(),
          ),
        ],
      ),
    );
  }

  List<Widget> _general(BuildContext context) {
    final colors = context.casca;
    final group = fields.group;

    return [
      CascaField(
        label: 'Nombre',
        child: CascaInput(
          controller: fields.name,
          hintText: 'Por ejemplo: Salsas',
          maxLength: maxModifierNameLength,
        ),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: CascaLink(
          label: fields.showMore ? 'Ocultar detalles' : 'Más detalles',
          color: colors.primary,
          onTap: () {
            fields.showMore = !fields.showMore;
            onChanged();
          },
        ),
      ),
      if (fields.showMore) ...[
        CascaField(
          label: 'Nombre interno',
          child: CascaInput(
            controller: fields.internalName,
            hintText: 'Por ejemplo: Sabor alitas',
            maxLength: maxModifierNameLength,
          ),
        ),
        Text(
          'Solo lo ves tú, para distinguirlo de otro grupo igual.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: colors.textSecondary),
        ),
      ],
      if (group != null)
        _switch(
          title: 'Grupo activo',
          description:
              'Si lo apagas, deja de aparecer al vender en ${group.productCount} ${group.productCount == 1 ? 'producto' : 'productos'}.',
          value: fields.isActive,
          onChanged: (active) => fields.isActive = active,
        ),
    ];
  }

  List<Widget> _options(BuildContext context) {
    final modifiers = fields.modifiers;

    return [
      ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        proxyDecorator: (child, _, _) =>
            Material(type: MaterialType.transparency, child: child),
        itemCount: modifiers.length,
        onReorderItem: _move,
        itemBuilder: (context, index) => Padding(
          key: ObjectKey(modifiers[index]),
          padding: EdgeInsets.only(
            bottom: index == modifiers.length - 1 ? 0 : CascaSpacing.space2,
          ),
          child: _option(context, index, modifiers[index]),
        ),
      ),
      if (modifiers.length < maxModifiers)
        Align(
          alignment: Alignment.centerLeft,
          child: CascaLink(
            label: '+ Añadir opción',
            color: context.casca.primary,
            onTap: _add,
          ),
        ),
    ];
  }

  Widget _option(BuildContext context, int index, ModifierFields modifier) {
    final colors = context.casca;
    final position = index + 1;
    final handle = ReorderableDragStartListener(
      index: index,
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: Semantics(
          label: 'Mover la opción $position',
          child: SizedBox.square(
            dimension: _handleSize,
            child: Center(
              child: CascaIcon(
                CascaIcons.arrowsDownUp,
                color: colors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
    final name = CascaInput(
      controller: modifier.name,
      focusNode: modifier.nameFocus,
      hintText: 'Por ejemplo: Queso extra',
      maxLength: maxModifierNameLength,
    );
    final price = SizedBox(
      width: _priceWidth,
      child: ProductAmountInput(
        controller: modifier.price,
        hintText: 'Sin costo',
        money: true,
        validator: validateOptionalAmount,
      ),
    );
    final action = modifier.id == null
        ? CascaIconButton(
            icon: CascaIcons.trash,
            label: 'Quitar la opción $position',
            onPressed: fields.modifiers.length == 1
                ? null
                : () => _remove(modifier),
          )
        : CascaSwitch(
            value: modifier.isActive,
            semanticLabel: 'Opción $position activa',
            onChanged: (active) {
              modifier.isActive = active;
              onChanged();
            },
          );

    return Container(
      padding: const EdgeInsets.all(CascaSpacing.space2),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border),
        borderRadius: CascaRadius.md,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) =>
            constraints.maxWidth >= _singleLineWidth
            ? Row(
                spacing: CascaSpacing.space2,
                children: [
                  handle,
                  Expanded(child: name),
                  price,
                  action,
                ],
              )
            : Column(
                spacing: CascaSpacing.space2,
                children: [
                  Row(
                    spacing: CascaSpacing.space2,
                    children: [
                      handle,
                      Expanded(child: name),
                    ],
                  ),
                  Row(
                    children: [
                      const SizedBox(width: _handleSize + CascaSpacing.space2),
                      price,
                      const Spacer(),
                      action,
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  List<Widget> _selection() {
    Widget mode(String name, {required bool multiple}) => Expanded(
      child: PosOptionRow(
        name: name,
        price: 0,
        checked: fields.multiple == multiple,
        onlyOne: true,
        onTap: () {
          fields.multiple = multiple;
          onChanged();
        },
      ),
    );

    return [
      Row(
        spacing: CascaSpacing.space3,
        children: [
          mode('Solo una', multiple: false),
          mode('Varias', multiple: true),
        ],
      ),
      _switch(
        title: 'Es obligatorio',
        description: 'No se puede vender sin elegir.',
        value: fields.isRequired,
        onChanged: (isRequired) => fields.isRequired = isRequired,
      ),
      if (fields.multiple) ...[
        if (fields.isRequired)
          _count(
            title: 'Mínimo',
            description: 'Las que debe elegir por lo menos.',
            hint: '1',
            controller: fields.min,
          ),
        _count(
          title: 'Máximo',
          description: 'Déjalo vacío si puede elegir las que quiera.',
          hint: 'Sin límite',
          controller: fields.max,
        ),
        _switch(
          title: 'Puede repetir la misma',
          description: 'Por ejemplo: doble queso. Se cobra cada una.',
          value: fields.allowRepeat,
          onChanged: (allow) => fields.allowRepeat = allow,
        ),
      ],
    ];
  }

  Widget _count({
    required String title,
    required String description,
    required String hint,
    required TextEditingController controller,
  }) => _Setting(
    title: title,
    description: description,
    child: SizedBox(
      width: _countWidth,
      child: CascaInput(
        key: ValueKey(title),
        controller: controller,
        hintText: hint,
        maxLength: 2,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      ),
    ),
  );

  Widget _switch({
    required String title,
    required String description,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => _Setting(
    title: title,
    description: description,
    child: CascaSwitch(
      value: value,
      semanticLabel: title,
      onChanged: (value) {
        onChanged(value);
        this.onChanged();
      },
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.children,
  });

  final String icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return CascaCard(
      padding: const EdgeInsets.all(CascaSpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          ComboSectionTitle(icon: icon, title: title),
          ...children,
        ],
      ),
    );
  }
}

class _Setting extends StatelessWidget {
  const _Setting({
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      spacing: CascaSpacing.space3,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleSmall),
              Text(
                description,
                style: textTheme.bodySmall?.copyWith(
                  color: context.casca.textSecondary,
                ),
              ),
            ],
          ),
        ),
        child,
      ],
    );
  }
}
