import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_remote_image.dart';
import 'package:material_ui/material_ui.dart';

class ComboProductPhoto extends StatelessWidget {
  const ComboProductPhoto({
    super.key,
    required this.paths,
    this.size = CascaSpacing.space8,
  });

  final List<String> paths;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: CascaRadius.sm,
      child: SizedBox.square(
        dimension: size,
        child: ColoredBox(
          color: context.casca.backgroundHover,
          child: CascaRemoteImage(paths: paths),
        ),
      ),
    );
  }
}
