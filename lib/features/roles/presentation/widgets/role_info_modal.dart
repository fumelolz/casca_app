import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/roles/domain/permission_rules.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:material_ui/material_ui.dart';

const int _descriptionLines = 3;

typedef RoleInfo = ({String name, String description});

class RoleInfoModal extends StatefulWidget {
  const RoleInfoModal({super.key, required this.info, required this.creating});

  final RoleInfo info;
  final bool creating;

  @override
  State<RoleInfoModal> createState() => _RoleInfoModalState();
}

class _RoleInfoModalState extends State<RoleInfoModal> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.info.name);
  late final _description = TextEditingController(
    text: widget.info.description,
  );
  late bool _showDescription = widget.info.description.isNotEmpty;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _accept() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop<RoleInfo>((
      name: _name.text.trim(),
      description: _showDescription ? _description.text.trim() : '',
    ));
  }

  @override
  Widget build(BuildContext context) {
    return CascaModal(
      title: widget.creating ? 'Nuevo rol' : 'Editar rol',
      actions: [
        CascaButton(
          label: 'Cancelar',
          variant: CascaButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        CascaButton(label: 'Aceptar', onPressed: _accept),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CascaSpacing.space4,
          children: [
            CascaField(
              label: 'Nombre',
              child: CascaInput(
                controller: _name,
                autofocus: true,
                hintText: 'Por ejemplo: Supervisor de turno',
                maxLength: maxRoleName,
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Escribe el nombre del rol.'
                    : null,
                onFieldSubmitted: (_) => _accept(),
              ),
            ),
            if (_showDescription)
              CascaField(
                label: 'Descripción',
                child: CascaInput(
                  controller: _description,
                  hintText: 'Para qué sirve este rol',
                  maxLength: maxRoleDescription,
                  lines: _descriptionLines,
                ),
              )
            else
              Align(
                alignment: Alignment.centerLeft,
                child: CascaLink(
                  label: 'Agregar descripción',
                  color: context.casca.textSecondary,
                  onTap: () => setState(() => _showDescription = true),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
