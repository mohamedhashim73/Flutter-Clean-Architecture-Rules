import 'package:base/core/enums/enums.dart';
import 'package:base/core/services/services.dart';
import 'package:base/core/widgets/widgets.dart';
import 'package:base/model/base/request_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestState extends RequestState {
  const _TestState({super.status, super.message, super.onDone, super.onTap});
}

class _TestActionState extends _TestState with ActionStateMixin {
  const _TestActionState({
    super.status,
    super.message,
    super.onDone,
    super.onTap,
  });
}

class _TestResult {
  final bool success;
  final Map<String, dynamic> data;

  const _TestResult({required this.success, this.data = const {}});
}

class _TestCubit extends Cubit<_TestActionState> {
  _TestCubit() : super(const _TestActionState());

  void emitSuccess(VoidCallback onDone) {
    emit(_TestActionState(status: RequestStatus.success, onDone: onDone));
  }
}

void main() {
  group('RequestLock', () {
    test('allows one request at a time and can be released', () {
      final lock = RequestLock();

      expect(lock.tryAcquire(), isTrue);
      expect(lock.tryAcquire(), isFalse);

      lock.release();

      expect(lock.tryAcquire(), isTrue);
    });
  });

  group('RequestHelper.executeAction', () {
    test('emits loading then success and forwards callbacks', () async {
      final states = <_TestState>[];
      var successCalls = 0;
      var doneCalls = 0;

      void done() {
        doneCalls++;
      }

      await RequestHelper.executeAction<
        _TestState,
        _TestActionState,
        _TestResult
      >(
        emit: states.add,
        state: ({required status, message, onDone, onTap}) => _TestActionState(
          status: status,
          message: message,
          onDone: onDone,
          onTap: onTap,
        ),
        request: () async => const _TestResult(success: true, data: {'id': 7}),
        isSuccess: (result) => result.success,
        responseData: (result) => result.data,
        onSuccess: (json) {
          successCalls++;
          expect(json['id'], 7);
        },
        onDone: done,
      );

      expect(states.map((state) => state.status), [
        RequestStatus.loading,
        RequestStatus.success,
      ]);
      expect(successCalls, 1);
      expect(states.last.onDone, same(done));
      expect(doneCalls, 0);
    });

    test('evaluates responseData once and creates a failure message', () async {
      final states = <_TestState>[];
      var responseDataCalls = 0;

      await RequestHelper.executeAction<
        _TestState,
        _TestActionState,
        _TestResult
      >(
        emit: states.add,
        state: ({required status, message, onDone, onTap}) => _TestActionState(
          status: status,
          message: message,
          onDone: onDone,
          onTap: onTap,
        ),
        request: () async => const _TestResult(
          success: false,
          data: {'message': 'Request failed'},
        ),
        isSuccess: (result) => result.success,
        responseData: (result) {
          responseDataCalls++;
          return result.data;
        },
      );

      expect(responseDataCalls, 1);
      expect(states.last.status, RequestStatus.failure);
      expect(states.last.message, 'Request failed');
      expect(states.last.onDone, isNull);
    });

    test('does not emit after the owner is closed', () async {
      final states = <_TestState>[];

      await RequestHelper.executeAction<
        _TestState,
        _TestActionState,
        _TestResult
      >(
        emit: states.add,
        state: ({required status, message, onDone, onTap}) => _TestActionState(
          status: status,
          message: message,
          onDone: onDone,
          onTap: onTap,
        ),
        request: () async => const _TestResult(success: true),
        isSuccess: (result) => result.success,
        isClosed: () => true,
      );

      expect(states, isEmpty);
    });
  });

  test('DataState identifies action states without exposing their status', () {
    final dataState = DataState<Object?>(
      state: const _TestActionState(
        status: RequestStatus.failure,
        message: 'Action failed',
      ),
    );

    expect(dataState.isActionState, isTrue);
    expect(dataState.status, isNull);
    expect(dataState.error, isNull);
  });

  testWidgets('ActionStateListenerWidget handles terminal action states', (
    tester,
  ) async {
    final cubit = _TestCubit();
    var doneCalls = 0;

    void done() {
      doneCalls++;
    }

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: const MaterialApp(
          home: ActionStateListenerWidget<_TestCubit, _TestActionState>(
            child: SizedBox(),
          ),
        ),
      ),
    );

    cubit.emitSuccess(done);
    await tester.pump();

    expect(doneCalls, 1);
    await cubit.close();
  });
}
