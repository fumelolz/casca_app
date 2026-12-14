import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/auth/business_type_options.dart';
import 'package:casca_app/features/businesses/data/models/invitation_model.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_settings_group.dart';
import 'package:material_ui/material_ui.dart';

class InvitationRow extends StatelessWidget {
  const InvitationRow({
    super.key,
    required this.invitation,
    required this.accepting,
    required this.onAccept,
    required this.onDecline,
  });

  final InvitationModel invitation;
  final bool accepting;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  @override
  Widget build(BuildContext context) {
    return CascaSettingsRow(
      icon: CascaIcons.envelope,
      title: invitation.storeName,
      description:
          '${invitation.tenantName} · '
          '${businessTypeLabel(invitation.businessType)} · '
          'Rol: ${invitation.roleName}. Aceptarla te da acceso a esta '
          'sucursal con ese rol.',
      trailing: Wrap(
        spacing: CascaSpacing.space2,
        runSpacing: CascaSpacing.space2,
        children: [
          CascaButton(
            label: 'Rechazar',
            variant: CascaButtonVariant.secondary,
            onPressed: onDecline,
          ),
          CascaButton(
            label: 'Aceptar invitación',
            loading: accepting,
            onPressed: onAccept,
          ),
        ],
      ),
      stackTrailing: true,
    );
  }
}
