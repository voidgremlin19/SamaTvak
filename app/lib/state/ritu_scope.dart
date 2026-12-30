import 'package:flutter/widgets.dart';

import 'ritu_controller.dart';

class RituScope extends InheritedNotifier<RituController> {
  const RituScope({
    super.key,
    required RituController controller,
    required super.child,
  }) : super(notifier: controller);

  static RituController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<RituScope>();
    assert(scope != null, 'RituScope is missing above this context.');
    return scope!.notifier!;
  }
}
