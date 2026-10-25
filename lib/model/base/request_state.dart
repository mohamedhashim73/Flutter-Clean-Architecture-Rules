import 'dart:ui';
import 'package:base/core/core.dart';

abstract class RequestState {
  final RequestStatus? status;
  final String? message;
  final VoidCallback? onDone;
  final VoidCallback? onTap;

  const RequestState({this.status, this.message, this.onDone, this.onTap});

  /// Handles terminal action feedback.
  ///
  /// This method is intentionally called by [ActionStateListenerWidget], not
  /// by a state constructor or a Cubit. Keeping the side effect in the
  /// listener guarantees one toast/callback per emitted terminal state.
  void handleActionState({MsgType? successMsgType}) {
    switch (status) {
      case RequestStatus.failure:
        if (message != null) {
          AppToast.showToast(
            message: message!,
            type: MsgType.error,
            onTap: onTap,
          );
        }
        break;

      case RequestStatus.success:
        onDone?.call();

        if (message != null) {
          AppToast.showToast(
            message: message!,
            type: successMsgType ?? MsgType.success,
            onTap: onTap,
          );
        }
        break;

      case RequestStatus.loading:
      case null:
        break;
    }
  }
}

/// Marks a state as an action feedback event.
///
/// Action states are handled by [ActionStateListenerWidget] and should be
/// excluded from page-level `BlocBuilder.buildWhen` conditions.
mixin ActionStateMixin on RequestState {}
