part of '../widgets.dart';

/// Listens for terminal [ActionStateMixin] states and performs their feedback
/// exactly once through [RequestState.handleActionState].
///
/// Wrap a feature's page with this widget while keeping action states out of
/// the page-level `BlocBuilder.buildWhen` condition.
class ActionStateListenerWidget<
  B extends StateStreamable<S>,
  S extends RequestState
>
    extends StatelessWidget {
  final Widget child;
  final MsgType? successMsgType;

  const ActionStateListenerWidget({
    super.key,
    required this.child,
    this.successMsgType,
  });

  @override
  Widget build(BuildContext context) {
    return BlocListener<B, S>(
      listenWhen: (previous, current) =>
          current is ActionStateMixin &&
          (current.status == RequestStatus.success ||
              current.status == RequestStatus.failure),
      listener: (context, state) {
        state.handleActionState(successMsgType: successMsgType);
      },
      child: child,
    );
  }
}
