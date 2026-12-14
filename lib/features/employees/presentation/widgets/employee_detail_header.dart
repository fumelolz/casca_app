import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/features/employees/data/models/employee_models.dart';
import 'package:casca_app/features/employees/domain/employee_rules.dart';
import 'package:casca_app/features/employees/presentation/widgets/employee_status_chip.dart';
import 'package:material_ui/material_ui.dart';

const double _avatarSize = CascaSpacing.space8 * 2;

class EmployeeDetailHeader extends StatelessWidget {
  const EmployeeDetailHeader({super.key, required this.employee, this.action});

  final EmployeeModel employee;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      spacing: CascaSpacing.space4,
      children: [
        ExcludeSemantics(
          child: Container(
            width: _avatarSize,
            height: _avatarSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Text(
              employeeInitials(employee.name),
              style: textTheme.titleLarge?.copyWith(
                color: colors.primary,
                fontWeight: CascaFontWeight.semibold,
              ),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CascaSpacing.space1,
            children: [
              Text(employee.name, style: textTheme.titleLarge),
              Text(
                employee.roleName,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              EmployeeStatusChip(employee: employee),
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}
