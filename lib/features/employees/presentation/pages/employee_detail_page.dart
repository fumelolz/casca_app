import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/employees/data/models/employee_models.dart';
import 'package:casca_app/features/employees/domain/employee_rules.dart';
import 'package:casca_app/features/employees/presentation/providers/employee_providers.dart';
import 'package:casca_app/features/employees/presentation/widgets/cash_register_access_row.dart';
import 'package:casca_app/features/employees/presentation/widgets/employee_detail_header.dart';
import 'package:casca_app/features/employees/presentation/widgets/employee_modals.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/ui/casca_breadcrumb.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_settings_group.dart';
import 'package:casca_app/shared/ui/casca_settings_page.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const double _skeletonHeight = 140;
const String _title = 'Detalle del empleado';

class EmployeeDetailPage extends ConsumerWidget {
  const EmployeeDetailPage({super.key, required this.employeeId});

  final String employeeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void back() => context.go(AppRoutes.employees);
    final detail = ref.watch(employeeDetailProvider(employeeId));
    final employee = detail.value;
    final error = detail.error;
    final session = ref.watch(authControllerProvider.select((s) => s.session));
    bool can(String permission) => session?.hasPermission(permission) ?? false;
    final crumb = CascaCrumb(label: 'Empleados', onTap: back);
    Future<void> refresh() => Future.wait([
      ref.read(employeeDetailProvider(employeeId).notifier).refresh(),
      if (_editsAccess(employee, can))
        ref.read(cashRegisterAccessProvider(employeeId).notifier).refresh(),
    ]);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: employee == null
          ? CascaSettingsPage(
              title: _title,
              subtitle: 'Datos, rol y acceso a cajas.',
              parent: crumb,
              onRefresh: refresh,
              children: [
                if (error == null)
                  const CascaSkeleton(height: _skeletonHeight)
                else
                  CascaSettingsGroup(
                    rows: [
                      CascaSettingsRow(
                        title: apiErrorMessage(
                          error,
                          'No fue posible obtener el empleado.',
                          forbidden:
                              'No tienes permiso para ver a este empleado.',
                        ),
                        trailing: CascaButton(
                          label: 'Reintentar',
                          variant: CascaButtonVariant.secondary,
                          onPressed: () => ref.invalidate(
                            employeeDetailProvider(employeeId),
                          ),
                        ),
                        stackTrailing: true,
                      ),
                    ],
                  ),
              ],
            )
          : CascaSettingsPage(
              title: _title,
              parent: crumb,
              onRefresh: refresh,
              header: EmployeeDetailHeader(
                employee: employee,
                action: can('storeuser.update')
                    ? CascaButton(
                        label: 'Editar',
                        variant: CascaButtonVariant.secondary,
                        onPressed: () => showCascaModal<void>(
                          context: context,
                          builder: (_) => EmployeeFormModal(employee: employee),
                        ),
                      )
                    : null,
              ),
              children: _groups(context, ref, employee, can),
            ),
    );
  }

  bool _editsAccess(EmployeeModel? employee, bool Function(String) can) {
    return employee != null &&
        employee.isActive &&
        !employee.hasFullCashRegisterAccess &&
        can('cashregister.access.manage');
  }

  List<Widget> _groups(
    BuildContext context,
    WidgetRef ref,
    EmployeeModel employee,
    bool Function(String) can,
  ) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final scope = 'estado-${employee.id}';
    final action = ref.watch(employeeActionProvider(scope));
    final createdAt = employee.createdAt;
    final lastLogin = employee.lastLogin;
    final toggles = can('storeuser.update') && canToggleActive(employee);
    final resends = can('storeuser.create') && canResendInvitation(employee);
    Widget value(String label, String text) => CascaSettingsRow(
      title: label,
      trailing: Text(
        text,
        style: textTheme.bodyMedium?.copyWith(
          fontWeight: CascaFontWeight.semibold,
        ),
      ),
      stackTrailing: true,
    );

    void toggle() => ref.read(employeeActionProvider(scope).notifier).run((
      repository,
    ) async {
      await repository.setActive(employee.id, active: !employee.isActive);
      return employee.isActive ? 'Empleado desactivado.' : 'Empleado activado.';
    }, employeeId: employee.id);
    void resend() => ref.read(employeeActionProvider(scope).notifier).run((
      repository,
    ) async {
      final sent = await repository.resendInvitation(employee.id);
      return sent
          ? 'Se envió la invitación a su correo.'
          : 'No se pudo enviar el correo. Inténtalo más tarde.';
    }, employeeId: employee.id);

    final feedback = switch (action) {
      AsyncValue(:final error?) => Text(
        apiErrorMessage(
          error,
          'No fue posible completar la acción.',
          forbidden: 'No tienes permiso para esta acción.',
        ),
        style: textTheme.bodySmall?.copyWith(color: colors.danger),
      ),
      AsyncValue(value: final message?) => Text(
        message,
        style: textTheme.bodySmall?.copyWith(color: colors.success),
      ),
      _ => null,
    };

    return [
      CascaSettingsGroup(
        label: 'Información personal',
        rows: [
          value('Correo electrónico', employee.email),
          if (employee.phone.isNotEmpty) value('Teléfono', employee.phone),
        ],
      ),
      CascaSettingsGroup(
        label: 'Rol y permisos',
        rows: [
          CascaSettingsRow(
            icon: CascaIcons.userShield,
            title: employee.roleName,
            description: 'Rol asignado al empleado.',
            trailing: can('storeuser.update')
                ? CascaButton(
                    label: 'Cambiar rol',
                    variant: CascaButtonVariant.secondary,
                    onPressed: () => showCascaModal<void>(
                      context: context,
                      size: CascaModalSize.sm,
                      builder: (_) => EmployeeRoleModal(employee: employee),
                    ),
                  )
                : null,
          ),
          CashRegisterAccessRow(
            key: ValueKey(employee.id),
            employee: employee,
            canManage: can('cashregister.access.manage'),
          ),
        ],
      ),
      CascaSettingsGroup(
        label: 'Actividad de la cuenta',
        rows: [
          value(
            'Última sesión',
            lastLogin == null ? 'Nunca' : formatDateTime(lastLogin),
          ),
          if (createdAt != null)
            value('Fecha de alta', formatDateTime(createdAt)),
        ],
      ),
      if (toggles || resends)
        CascaSettingsGroup(
          label: 'Administración de la cuenta',
          rows: [
            if (resends)
              CascaSettingsRow(
                title: employee.acceptanceDeclined
                    ? 'Volver a invitar'
                    : 'Reenviar invitación',
                description: 'Envía de nuevo la invitación a su correo.',
                trailing: CascaButton(
                  label: employee.acceptanceDeclined ? 'Invitar' : 'Reenviar',
                  variant: CascaButtonVariant.secondary,
                  loading: action.isLoading,
                  onPressed: resend,
                ),
                footer: toggles ? null : feedback,
              ),
            if (toggles)
              CascaSettingsRow(
                title: employee.isActive
                    ? 'Desactivar empleado'
                    : 'Activar empleado',
                description: employee.isActive
                    ? 'Impide que el empleado acceda al sistema.'
                    : 'Permite que el empleado vuelva a acceder al sistema.',
                trailing: CascaButton(
                  label: employee.isActive ? 'Desactivar' : 'Activar',
                  variant: employee.isActive
                      ? CascaButtonVariant.dangerOutlined
                      : CascaButtonVariant.secondary,
                  loading: action.isLoading,
                  onPressed: toggle,
                ),
                footer: feedback,
              ),
          ],
        ),
    ];
  }
}
