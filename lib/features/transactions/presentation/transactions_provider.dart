import 'package:flutter/widgets.dart';

import 'transactions_controller.dart';

final class TransactionsProvider
    extends InheritedNotifier<TransactionsController> {
  const TransactionsProvider({
    super.key,
    required TransactionsController controller,
    required super.child,
  }) : super(notifier: controller);

  static TransactionsController of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<TransactionsProvider>();
    if (provider?.notifier == null) {
      throw StateError('TransactionsProvider not found above this route');
    }
    return provider!.notifier!;
  }

  static TransactionsController? maybeOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<TransactionsProvider>()
          ?.notifier;
}
