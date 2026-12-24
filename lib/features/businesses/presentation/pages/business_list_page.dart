import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/auth/session_state.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/core/sync/pending_sales_guard.dart';
import 'package:casca_app/features/businesses/domain/business_rules.dart';
import 'package:casca_app/features/businesses/presentation/providers/business_providers.dart';
import 'package:casca_app/features/businesses/presentation/widgets/business_form_modal.dart';
import 'package:casca_app/features/businesses/presentation/widgets/business_stores_group.dart';
import 'package:casca_app/features/businesses/presentation/widgets/invitation_row.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_overlay_loader.dart';
import 'package:casca_app/shared/ui/casca_settings_group.dart';
import 'package:casca_app/shared/ui/casca_settings_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class BusinessListPage extends ConsumerWidget {
  const BusinessListPage({super.key});

  Future<void> _create(
    BuildContext context,
    WidgetRef ref,
    SessionStore previous,
  ) async {
    if (!await ensureSalesSent(context, ref) || !context.mounted) return;
    final created = await showCascaModal<SessionState>(
      context: context,
      size: CascaModalSize.sm,
      builder: (_) => const BusinessFormModal(),
    );
    if (created == null || !context.mounted) return;

    final store = created.activeStore;
    final change = await showCascaConfirm(
      context: context,
      title: 'Negocio creado',
      message:
          '¿Deseas cambiar a la sucursal ${store.name} de '
          '${store.tenantName}?',
      confirmLabel: 'Cambiar de sucursal',
      cancelLabel: 'Quedarme aquí',
    );
    if (change) {
      ref.read(authControllerProvider.notifier).applySession(created);
      if (context.mounted) context.go(AppRoutes.home);
      return;
    }
    await ref
        .read(businessActionProvider.notifier)
        .stayInStore(created, previous);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider.select((s) => s.session));
    if (session == null) return const SizedBox.shrink();

    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final invitations = ref.watch(invitationsProvider);
    final action = ref.watch(businessActionProvider);
    final controller = ref.read(businessActionProvider.notifier);
    final businesses = groupBusinesses(session);
    final pending = invitations.value ?? const [];
    final target = action.switchingTo;
    final error = action.error;
    final failure = action.failure;

    final active = businesses.where((business) => business.isActive);
    final others = businesses.where((business) => !business.isActive).toList();
    Widget group(BusinessGroup business, String? label) => BusinessStoresGroup(
      key: ValueKey(business.tenantId),
      label: label,
      business: business,
      activeStoreId: session.activeStore.id,
      onUseStore: action.busy
          ? null
          : (store) async {
              if (!await ensureSalesSent(context, ref)) return;
              final switched = await controller.switchStore(store);
              if (switched && context.mounted) context.go(AppRoutes.home);
            },
    );

    return Stack(
      children: [
        CascaSettingsPage(
          title: 'Negocios',
          subtitle: 'Cambia de sucursal o agrega otro negocio.',
          action: canCreateBusiness(session)
              ? CascaButton(
                  label: 'Agregar negocio',
                  onPressed: action.busy
                      ? null
                      : () => _create(context, ref, session.activeStore),
                )
              : null,
          onRefresh: () => Future.wait([
            ref.read(authControllerProvider.notifier).refreshSession(),
            ref.read(invitationsProvider.notifier).refresh(),
          ]),
          children: [
            if (error != null && failure != null)
              Text(
                apiErrorMessage(
                  error,
                  failure,
                  forbidden: 'No tienes permiso para esta acción.',
                ),
                style: textTheme.bodyMedium?.copyWith(color: colors.danger),
              ),
            if (invitations.hasError && !invitations.isLoading)
              CascaSettingsGroup(
                label: 'Invitaciones pendientes',
                rows: [
                  CascaSettingsRow(
                    title: 'No fue posible consultar tus invitaciones.',
                    trailing: CascaButton(
                      label: 'Reintentar',
                      variant: CascaButtonVariant.secondary,
                      onPressed: () => ref.invalidate(invitationsProvider),
                    ),
                    stackTrailing: true,
                  ),
                ],
              ),
            if (pending.isNotEmpty)
              CascaSettingsGroup(
                label: 'Invitaciones pendientes',
                rows: [
                  for (final invitation in pending)
                    InvitationRow(
                      key: ValueKey(invitation.id),
                      invitation: invitation,
                      accepting: action.respondingTo == invitation.id,
                      onAccept: action.busy
                          ? null
                          : () =>
                                controller.respond(invitation.id, accept: true),
                      onDecline: action.busy
                          ? null
                          : () => controller.respond(
                              invitation.id,
                              accept: false,
                            ),
                    ),
                ],
              ),
            for (final business in active) group(business, 'Negocio en uso'),
            for (final (index, business) in others.indexed)
              group(business, index == 0 ? 'Otros negocios' : null),
          ],
        ),
        CascaOverlayLoader(
          visible: target != null,
          heading: 'Cambiando de sucursal',
          message: target == null
              ? null
              : '${target.tenantName} · ${target.name}',
        ),
      ],
    );
  }
}
