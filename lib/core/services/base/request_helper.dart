part of '../services.dart';

class RequestLock {
  bool _isLocked = false;

  /// Returns `true` only for the request that acquired the lock.
  bool tryAcquire() {
    if (_isLocked) return false;

    _isLocked = true;
    return true;
  }

  /// Releases the lock so the next request can run.
  void release() {
    _isLocked = false;
  }
}

class RequestHelper {
  const RequestHelper._();

  static Future<void> execute<S, T extends LoadableResponse, R>({
    required void Function(S state) emit,
    required S Function({String? message, required RequestStatus status}) state,
    required T? Function() current,
    required void Function(T? value) setCurrent,
    required Future<R> Function() request,
    required bool Function(R result) isSuccess,
    required T Function(R result) fromResponse,
    String? Function(R result)? errorMessage,
    T? Function()? cachedCurrent,
    bool refresh = false,
    bool reset = false,
    FutureOr<void> Function(T result)? onSuccess,
    RequestLock? lock,
    bool Function()? isClosed,
  }) async {
    if (lock != null && !lock.tryAcquire()) return;

    try {
      var currentValue = current();

      if (!currentValue.shouldLoad(refresh: refresh, reset: reset)) {
        return;
      }

      if (!refresh && !reset && currentValue == null) {
        final cachedValue = cachedCurrent?.call();

        if (cachedValue != null) {
          currentValue = cachedValue;
          setCurrent(cachedValue);

          _emitIfOpen(
            emit,
            state(status: RequestStatus.success),
            isClosed: isClosed,
          );
        }
      }

      if (reset) {
        currentValue = null;
        setCurrent(null);
      }

      _emitIfOpen(
        emit,
        state(status: RequestStatus.loading),
        isClosed: isClosed,
      );

      try {
        final result = await request();

        if (!isSuccess(result)) {
          _emitIfOpen(
            emit,
            state(
              status: RequestStatus.failure,
              message: errorMessage?.call(result) ?? ErrorHandler.error(result),
            ),
            isClosed: isClosed,
          );
          return;
        }

        final incoming = fromResponse(result);

        final merged = currentValue.mergeIncoming(
          incoming,
          refresh: refresh,
          reset: reset,
        );

        setCurrent(merged);

        await onSuccess?.call(merged);

        _emitIfOpen(
          emit,
          state(status: RequestStatus.success),
          isClosed: isClosed,
        );
      } catch (error) {
        _emitIfOpen(
          emit,
          state(
            status: RequestStatus.failure,
            message: ErrorHandler.error(error),
          ),
          isClosed: isClosed,
        );
      }
    } finally {
      lock?.release();
    }
  }

  static Future<void> executeAction<
    BaseState extends RequestState,
    ActionState extends BaseState,
    R
  >({
    required void Function(BaseState state) emit,
    required ActionState Function({
      required RequestStatus status,
      String? message,
      VoidCallback? onDone,
      VoidCallback? onTap,
    })
    state,
    required Future<R> Function() request,
    required bool Function(R result) isSuccess,
    Object? Function(R result)? responseData,
    String? Function(R result)? errorMessage,
    String? Function(Map<String, dynamic> json)? successMessage,
    FutureOr<void> Function(Map<String, dynamic> json)? onSuccess,
    VoidCallback? onDone,
    VoidCallback? onTap,
    ActionState Function(ActionState base)? extras,
    bool Function()? isClosed,
  }) async {
    _emitIfOpen(emit, state(status: RequestStatus.loading), isClosed: isClosed);

    try {
      final result = await request();
      final data = responseData?.call(result);
      final json = _responseAsMap(data);

      if (isSuccess(result)) {
        await onSuccess?.call(json);

        var successState = state(
          status: RequestStatus.success,
          message: successMessage?.call(json),
          onDone: onDone,
          onTap: onTap,
        );

        if (extras != null) {
          successState = extras(successState);
        }

        _emitIfOpen(emit, successState, isClosed: isClosed);

        return;
      }

      var failureState = state(
        status: RequestStatus.failure,
        message: errorMessage?.call(result) ?? ErrorHandler.error(data),
        onTap: onTap,
      );

      if (extras != null) {
        failureState = extras(failureState);
      }

      _emitIfOpen(emit, failureState, isClosed: isClosed);
    } catch (error) {
      var errorState = state(
        status: RequestStatus.failure,
        message: ErrorHandler.error(error),
        onTap: onTap,
      );

      if (extras != null) {
        errorState = extras(errorState);
      }

      _emitIfOpen(emit, errorState, isClosed: isClosed);
    }
  }

  static Map<String, dynamic> _responseAsMap(Object? data) {
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }

    return <String, dynamic>{};
  }

  static void _emitIfOpen<S>(
    void Function(S state) emit,
    S stateValue, {
    required bool Function()? isClosed,
  }) {
    if (isClosed?.call() != true) {
      emit(stateValue);
    }
  }
}
