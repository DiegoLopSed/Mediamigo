//* Transición deslizante para pantallas de autenticación.
import 'package:flutter/material.dart';

PageRouteBuilder<T> slidePageRoute<T>({
  required Widget page,
  Offset begin = const Offset(1, 0),
}) {
  return PageRouteBuilder<T>(
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, animation, _, child) {
      final tween = Tween(begin: begin, end: Offset.zero).chain(
        CurveTween(curve: Curves.easeInOutCubic),
      );
      return SlideTransition(
        position: animation.drive(tween),
        child: FadeTransition(opacity: animation, child: child),
      );
    },
    transitionDuration: const Duration(milliseconds: 400),
  );
}
