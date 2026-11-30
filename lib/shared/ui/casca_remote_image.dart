import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/config/app_config.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

const double _cropAllowance = 1.5;
const int _decodeStep = 64;

@visibleForTesting
ImageProvider Function(String url)? debugCascaImageProvider;

ImageProvider _imageProvider(String url) {
  return debugCascaImageProvider?.call(url) ?? CachedNetworkImageProvider(url);
}

class CascaRemoteImage extends StatelessWidget {
  const CascaRemoteImage({
    super.key,
    required this.paths,
    this.fit = BoxFit.cover,
    this.iconSize = CascaSpacing.space5,
  });

  final List<String> paths;
  final BoxFit fit;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);

    return LayoutBuilder(
      builder: (context, constraints) =>
          _candidate(context, 0, _decodeWidth(constraints, pixelRatio)),
    );
  }

  int? _decodeWidth(BoxConstraints constraints, double pixelRatio) {
    final side = constraints.biggest.longestSide;
    if (!side.isFinite || side <= 0) return null;
    final pixels = side * pixelRatio * _cropAllowance;
    return (pixels / _decodeStep).ceil() * _decodeStep;
  }

  Widget _candidate(BuildContext context, int index, int? decodeWidth) {
    if (index >= paths.length) {
      return Center(
        child: CascaIcon(
          CascaIcons.cube,
          size: iconSize,
          color: context.casca.textMuted,
        ),
      );
    }

    return Image(
      image: ResizeImage.resizeIfNeeded(
        decodeWidth,
        null,
        _imageProvider('${AppConfig.apiUrl}${paths[index]}'),
      ),
      fit: fit,
      excludeFromSemantics: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) return child;
        return const SizedBox.expand(
          child: CascaSkeleton(
            height: double.infinity,
            borderRadius: BorderRadius.zero,
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) =>
          _candidate(context, index + 1, decodeWidth),
    );
  }
}
