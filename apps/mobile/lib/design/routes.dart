/// The route for "this thing grows into a page" (B-D2): our own fade with a
/// shared element, plus the iOS edge-swipe back.
library;

import 'package:flutter/cupertino.dart' show CupertinoRouteTransitionMixin;
import 'package:flutter/material.dart';

import 'motion.dart';

class ExpandRoute<T> extends PageRoute<T> with CupertinoRouteTransitionMixin<T> {
  ExpandRoute({required this.builder, required this.enter});
  final WidgetBuilder builder;
  final Widget Function(BuildContext, Animation<double>, Widget) enter;

  @override
  Widget buildContent(BuildContext context) => builder(context);
  @override
  String? get title => null;
  @override
  bool get maintainState => true;
  @override
  Duration get transitionDuration => Dur.hero;
  @override
  Duration get reverseTransitionDuration => Dur.heroBack;

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    // While a finger drags, the page slides with it instead of fading.
    final dragging = popGestureInProgress;
    final page = enter(context, dragging ? kAlwaysCompleteAnimation : animation, child);
    if (Theme.of(context).platform != TargetPlatform.iOS) return page;
    return CupertinoRouteTransitionMixin.buildPageTransitions<T>(
        this, context, dragging ? animation : kAlwaysCompleteAnimation, secondaryAnimation, page);
  }
}
