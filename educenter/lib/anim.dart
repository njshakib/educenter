import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

// Light animations only: opacity and position, played once, short duration.
extension EnterAnimation on Widget {
  Widget enter({int index = 0}) {
    // Cap the stagger so later items do not wait too long
    final step = index > 6 ? 6 : index;
    return Animate(
      delay: Duration(milliseconds: step * 70),
      effects: [
        FadeEffect(duration: 350.ms, curve: Curves.easeOut),
        SlideEffect(
          begin: const Offset(0, 0.12),
          end: Offset.zero,
          duration: 350.ms,
          curve: Curves.easeOut,
        ),
      ],
      child: this,
    );
  }
}

// Page route: fade in with a small upward slide
Route<T> fadeSlideRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

// Small press effect: the child shrinks slightly while pressed
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const Pressable({super.key, required this.child, this.onTap});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: widget.child,
      ),
    );
  }
}