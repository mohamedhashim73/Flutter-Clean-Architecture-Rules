part of '../services.dart';

class DataState<T> {
  final RequestStatus? status;
  final String? error;
  final LoadableResponse<T>? response;
  final bool _isActionState;

  DataState({
    this.response,
    RequestState? state,
    RequestStatus? status,
    String? error,
  }) : _isActionState = state is ActionStateMixin,
       status = state is ActionStateMixin ? status : state?.status ?? status,
       error = state is ActionStateMixin ? error : state?.message ?? error;

  /// Whether the source state is an action state.
  ///
  /// Page builders should filter these states from their `buildWhen` so an
  /// action feedback event does not replace the page data view.
  bool get isActionState => _isActionState;

  bool get isError => status == RequestStatus.failure;

  bool get isLoading => status == RequestStatus.loading;

  bool get isSuccess =>
      status == RequestStatus.success ||
      hasData ||
      (_isActionState && status == null && response != null);

  bool get isEmpty => !hasData;

  bool get hasData {
    final value = response?.data;

    if (value == null) return false;

    if (value is Iterable) return value.isNotEmpty;

    if (value is Map) return value.isNotEmpty;

    if (value is String) return value.isNotEmpty;

    return true;
  }
}
