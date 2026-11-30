import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

class SessionCache {
  final _links = <KeepAliveLink>{};
  final scrollOffsets = <String, double>{};

  void keep(Ref ref) {
    final link = ref.keepAlive();
    _links.add(link);
    ref.onDispose(() => _links.remove(link));
  }

  void clear() {
    final links = [..._links];
    _links.clear();
    scrollOffsets.clear();
    for (final link in links) {
      link.close();
    }
  }
}

final sessionCacheProvider = Provider<SessionCache>((ref) => SessionCache());
