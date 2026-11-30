import 'package:casca_app/core/utils/session_cache.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class KeptScroll extends ConsumerStatefulWidget {
  const KeptScroll({super.key, required this.id, required this.builder});

  final String id;
  final Widget Function(ScrollController controller) builder;

  @override
  ConsumerState<KeptScroll> createState() => _KeptScrollState();
}

class _KeptScrollState extends ConsumerState<KeptScroll> {
  late final Map<String, double> _offsets = ref
      .read(sessionCacheProvider)
      .scrollOffsets;
  late final ScrollController _controller = ScrollController(
    initialScrollOffset: _offsets[widget.id] ?? 0,
    keepScrollOffset: false,
  )..addListener(() => _offsets[widget.id] = _controller.offset);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_controller);
}
