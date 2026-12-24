import 'package:casca_app/core/auth/auth_repository.dart';
import 'package:casca_app/core/auth/register_request.dart';
import 'package:casca_app/core/auth/session_state.dart';
import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/core/network/connection_provider.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/sync/offline_storage.dart';
import 'package:casca_app/core/utils/session_cache.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AuthStatus {
  initializing,
  connectionFailed,
  authenticated,
  unauthenticated,
}

class AuthState {
  const AuthState._(this.status, this.session, {this.offline = false});

  const AuthState.initializing() : this._(AuthStatus.initializing, null);

  const AuthState.connectionFailed()
    : this._(AuthStatus.connectionFailed, null);

  const AuthState.authenticated(SessionState session, {bool offline = false})
    : this._(AuthStatus.authenticated, session, offline: offline);

  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated, null);

  final AuthStatus status;
  final SessionState? session;
  final bool offline;
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    listenSelf((previous, next) {
      if (_owner(previous) != _owner(next)) {
        ref.read(sessionCacheProvider).clear();
      }
      _remember(next);
    });
    ref.listen(sessionExpiredProvider, (previous, next) {
      state = const AuthState.unauthenticated();
    });
    Future.microtask(restoreSession);
    return const AuthState.initializing();
  }

  (String?, String?) _owner(AuthState? auth) {
    final session = auth?.session;
    return (session?.account.id, session?.activeStore.id);
  }

  void _remember(AuthState auth) {
    final session = auth.session;
    final storage = ref.read(offlineStorageProvider);
    if (auth.status == AuthStatus.unauthenticated ||
        (session != null && !allowsOfflineSales(session))) {
      ref.read(connectionProvider.notifier).forgetLastContact();
      storage.clearSession();
    } else if (session != null && !auth.offline) {
      ref.read(connectionProvider.notifier).countContact();
      storage.saveSession(session);
    }
  }

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  Future<void> restoreSession() async {
    if (state.status == AuthStatus.connectionFailed) {
      state = const AuthState.initializing();
    }
    try {
      final session = await _repository.me();
      state = AuthState.authenticated(session);
    } on ApiException catch (error) {
      final transient =
          error.type == ApiErrorType.network ||
          error.type == ApiErrorType.server ||
          error.type == ApiErrorType.unknown;
      state = transient
          ? await _savedSession() ?? const AuthState.connectionFailed()
          : const AuthState.unauthenticated();
    } catch (_) {
      state = const AuthState.unauthenticated();
    }
  }

  Future<AuthState?> _savedSession() async {
    final storage = ref.read(offlineStorageProvider);
    final session = await storage.readSession();
    if (session == null || await storage.readShift() == null) return null;
    final connection = ref.read(connectionProvider.notifier);
    await connection.loadLastContact();
    connection.lost();
    return AuthState.authenticated(session, offline: true);
  }

  Future<void> signIn({required String email, required String password}) async {
    final session = await _repository.login(email: email, password: password);
    state = AuthState.authenticated(session);
  }

  Future<void> register(RegisterRequest request) async {
    final session = await _repository.registerAdmin(request);
    state = AuthState.authenticated(session);
  }

  void applySession(SessionState session) {
    if (state.status != AuthStatus.authenticated) return;
    state = AuthState.authenticated(session);
  }

  Future<void> refreshSession() async {
    try {
      applySession(await _repository.me());
    } on ApiException {
      return;
    }
  }

  Future<void> signOut() async {
    try {
      await _repository.logout();
    } finally {
      state = const AuthState.unauthenticated();
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
