import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/core/sync/offline_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const Duration _saveInterval = Duration(minutes: 1);

class ConnectionController extends Notifier<bool> {
  DateTime? _lastContact;
  DateTime? _savedContact;
  bool _counting = false;

  DateTime? get lastContact => _lastContact;

  @override
  bool build() => true;

  Future<void> loadLastContact() async {
    final saved = await ref.read(offlineStorageProvider).readLastContact();
    _lastContact ??= saved;
    _counting = true;
  }

  void countContact() {
    _counting = true;
    _registerContact();
  }

  void reached() {
    if (_counting) _registerContact();
    state = true;
  }

  void _registerContact() {
    final now = DateTime.now();
    final saved = _savedContact;
    _lastContact = now;
    if (saved == null || now.difference(saved).abs() >= _saveInterval) {
      _savedContact = now;
      ref.read(offlineStorageProvider).saveLastContact(now);
    }
  }

  void lost() => state = false;

  void forgetLastContact() {
    _counting = false;
    _lastContact = null;
    _savedContact = null;
  }
}

final connectionProvider = NotifierProvider<ConnectionController, bool>(
  ConnectionController.new,
);

class ConnectionInterceptor extends Interceptor {
  ConnectionInterceptor({required this.onReached, required this.onLost});

  final void Function() onReached;
  final void Function() onLost;

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _check(response);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final response = err.response;
    if (response != null) {
      _check(response);
    } else if (err.type != DioExceptionType.cancel) {
      onLost();
    }
    handler.next(err);
  }

  // Una red con página de acceso responde HTML con estado 200: solo cuenta como
  // conexión una respuesta con el formato del servidor.
  void _check(Response<dynamic> response) {
    if (unreachableStatuses.contains(response.statusCode)) return onLost();
    if (response.data is Map) onReached();
  }
}
