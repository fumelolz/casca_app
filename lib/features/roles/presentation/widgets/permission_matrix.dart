import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/roles/data/models/role_models.dart';
import 'package:casca_app/features/roles/domain/permission_rules.dart';
import 'package:casca_app/shared/ui/casca_settings_group.dart';
import 'package:casca_app/shared/ui/casca_switch.dart';
import 'package:casca_app/shared/ui/casca_checkbox.dart';
import 'package:casca_app/shared/ui/casca_filter_bar.dart';
import 'package:material_ui/material_ui.dart';

const double _twoColumnsWidth = 900;

class PermissionMatrix extends StatefulWidget {
  const PermissionMatrix({
    super.key,
    required this.groups,
    required this.selected,
    required this.onChanged,
    this.readOnly = false,
  });

  final List<PermissionGroupModel> groups;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;
  final bool readOnly;

  @override
  State<PermissionMatrix> createState() => _PermissionMatrixState();
}

class _PermissionMatrixState extends State<PermissionMatrix> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final visible = filterGroups(widget.groups, _search);
    final total = widget.selected.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space4,
      children: [
        CascaFilterBar(
          searchHint: 'Buscar permiso...',
          onSearchChanged: (term) => setState(() => _search = term),
        ),
        Text(
          total == 1
              ? '1 permiso seleccionado'
              : '$total permisos seleccionados',
          style: textTheme.bodySmall,
        ),
        if (visible.isEmpty)
          Text(
            'Ningún permiso coincide con la búsqueda.',
            style: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            Widget build(PermissionGroupModel group) => _group(
              context,
              group,
              widget.groups.firstWhere((other) => other.key == group.key),
            );
            final columns = constraints.maxWidth >= _twoColumnsWidth ? 2 : 1;
            if (columns == 1) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: CascaSpacing.space5,
                children: [for (final group in visible) build(group)],
              );
            }
            final split = balanceColumns([
              for (final group in visible) group.permissions.length + 1,
            ], columns);

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: CascaSpacing.space5,
              children: [
                for (var column = 0; column < columns; column++)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: CascaSpacing.space5,
                      children: [
                        for (final index in split[column])
                          build(visible[index]),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _group(
    BuildContext context,
    PermissionGroupModel shown,
    PermissionGroupModel whole,
  ) {
    final canToggleGroup = !widget.readOnly && grantableKeys(whole).isNotEmpty;
    final count = whole.permissions
        .where((permission) => widget.selected.contains(permission.key))
        .length;

    return CascaSettingsGroup(
      label: whole.label,
      rows: [
        CascaSettingsRow(
          title: 'Todos los permisos',
          description: '$count de ${whole.permissions.length} activos',
          trailing: CascaCheckbox(
            value: groupValue(whole, widget.selected),
            semanticLabel: 'Todos los permisos de ${whole.label}',
            onChanged: canToggleGroup
                ? (checked) => widget.onChanged(
                    setGroup(whole, widget.selected, checked: checked),
                  )
                : null,
          ),
        ),
        for (final permission in shown.permissions) _permission(permission),
      ],
    );
  }

  Widget _permission(PermissionModel permission) {
    final active = widget.selected.contains(permission.key);
    final editable = !widget.readOnly && permission.grantable;
    void toggle(bool checked) => widget.onChanged(
      togglePermission(widget.selected, permission.key, checked: checked),
    );

    return CascaSettingsRow(
      title: permission.description,
      description: permission.grantable || widget.readOnly
          ? null
          : 'No puedes asignarlo.',
      trailing: CascaSwitch(
        value: active,
        semanticLabel: permission.description,
        onChanged: editable ? toggle : null,
      ),
      onTap: editable ? () => toggle(!active) : null,
    );
  }
}
