import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/business_type_options.dart';
import 'package:casca_app/core/auth/session_state.dart';
import 'package:casca_app/features/businesses/domain/business_rules.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_settings_group.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:material_ui/material_ui.dart';

const Duration _expandDuration = Duration(milliseconds: 200);

class BusinessStoresGroup extends StatefulWidget {
  const BusinessStoresGroup({
    super.key,
    required this.business,
    required this.activeStoreId,
    required this.onUseStore,
    this.label,
  });

  final BusinessGroup business;
  final String activeStoreId;
  final ValueChanged<SessionStore>? onUseStore;
  final String? label;

  @override
  State<BusinessStoresGroup> createState() => _BusinessStoresGroupState();
}

class _BusinessStoresGroupState extends State<BusinessStoresGroup> {
  late bool _expanded = widget.business.isActive;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final business = widget.business;
    final onUseStore = widget.onUseStore;

    return CascaSettingsGroup(
      label: widget.label,
      rows: [
        Semantics(
          button: true,
          expanded: _expanded,
          child: CascaSettingsRow(
            icon: CascaIcons.building,
            title: business.tenantName,
            description:
                '${businessTypeLabel(business.businessType)} · '
                '${linkedStoresLabel(business.stores.length)}',
            onTap: () => setState(() => _expanded = !_expanded),
            footer: CascaStatusChip(
              label: business.isActive ? 'Negocio activo' : 'Disponible',
              tone: business.isActive
                  ? CascaChipTone.success
                  : CascaChipTone.neutral,
            ),
            trailing: AnimatedRotation(
              turns: _expanded ? 0.5 : 0,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : _expandDuration,
              child: CascaIcon(
                CascaIcons.chevronDown,
                size: CascaSpacing.space4,
                color: colors.textSecondary,
              ),
            ),
          ),
        ),
        if (_expanded)
          for (final store in business.stores)
            _StoreRow(
              store: store,
              active: store.id == widget.activeStoreId,
              onUse: onUseStore == null ? null : () => onUseStore(store),
            ),
      ],
    );
  }
}

class _StoreRow extends StatelessWidget {
  const _StoreRow({
    required this.store,
    required this.active,
    required this.onUse,
  });

  final SessionStore store;
  final bool active;
  final VoidCallback? onUse;

  @override
  Widget build(BuildContext context) {
    return CascaSettingsRow(
      icon: CascaIcons.store,
      title: store.name,
      description: active
          ? 'Estás trabajando en esta sucursal.'
          : 'Cambia a esta sucursal para operar en ella.',
      trailing: active
          ? const CascaStatusChip(
              label: 'Sucursal en uso',
              tone: CascaChipTone.success,
            )
          : CascaButton(
              label: 'Usar esta sucursal',
              variant: CascaButtonVariant.secondary,
              onPressed: onUse,
            ),
      stackTrailing: true,
    );
  }
}
