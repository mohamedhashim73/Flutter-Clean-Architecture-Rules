part of 'errors.dart';

class ErrorHandler {
  static String error(
    Object? error, {
    String? Function(Object error)? messageResolver,
  }) {
    try {
      LoggingService.showMsg(
        'ErrorHandler received error of type '
        '${error?.runtimeType ?? 'null'}',
      );
    } catch (_) {}

    try {
      if (error != null && messageResolver != null) {
        final message = messageResolver(error);

        if (message != null && message.trim().isNotEmpty) {
          return message.trim();
        }
      }

      if (error is Map) {
        final message =
            error['message'] ?? error['error_description'] ?? error['error'];

        if (message is String && message.trim().isNotEmpty) {
          return message.trim();
        }
      }

      if (error is String && error.trim().isNotEmpty) {
        return error.trim();
      }
    } catch (_) {}

    return AppStrings.kSomethingWentWrong;
  }
}
