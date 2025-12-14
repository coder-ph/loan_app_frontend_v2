import 'package:flutter/material.dart';
import 'package:loan_app/core/utils/animation_utils.dart';

class CustomGestureDetector extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onSwipeLeft;
  final VoidCallback? onSwipeRight;
  final VoidCallback? onSwipeUp;
  final VoidCallback? onSwipeDown;
  final bool enableScaleAnimation;
  final bool enableRippleEffect;
  final double scaleFactor;

  const CustomGestureDetector({
    super.key,
    required this.child,
    this.onTap,
    this.onDoubleTap,
    this.onLongPress,
    this.onSwipeLeft,
    this.onSwipeRight,
    this.onSwipeUp,
    this.onSwipeDown,
    this.enableScaleAnimation = true,
    this.enableRippleEffect = false,
    this.scaleFactor = 0.95,
  });

  @override
  State<CustomGestureDetector> createState() => _CustomGestureDetectorState();
}

class _CustomGestureDetectorState extends State<CustomGestureDetector>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  Offset? _tapPosition;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: AppAnimations.fast,
    );
    
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: widget.scaleFactor,
    ).animate(_animationController);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    _tapPosition = details.globalPosition;
    if (widget.enableScaleAnimation) {
      _animationController.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    if (widget.enableScaleAnimation) {
      _animationController.reverse();
    }
    if (widget.enableRippleEffect && _tapPosition != null) {
      GestureAnimations.createRippleEffect(context, _tapPosition!);
    }
  }

  void _handleTapCancel() {
    if (widget.enableScaleAnimation) {
      _animationController.reverse();
    }
  }

  void _handleHorizontalDrag(DragEndDetails details) {
    if (details.primaryVelocity == null) return;
    
    if (details.primaryVelocity! < -1000) {
      // Swipe Left
      widget.onSwipeLeft?.call();
    } else if (details.primaryVelocity! > 1000) {
      // Swipe Right
      widget.onSwipeRight?.call();
    }
  }

  void _handleVerticalDrag(DragEndDetails details) {
    if (details.primaryVelocity == null) return;
    
    if (details.primaryVelocity! < -1000) {
      // Swipe Up
      widget.onSwipeUp?.call();
    } else if (details.primaryVelocity! > 1000) {
      // Swipe Down
      widget.onSwipeDown?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget content = widget.child;
    
    if (widget.enableScaleAnimation) {
      content = ScaleTransition(
        scale: _scaleAnimation,
        child: content,
      );
    }

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.onTap,
      onDoubleTap: widget.onDoubleTap,
      onLongPress: widget.onLongPress,
      onHorizontalDragEnd: widget.onSwipeLeft != null || widget.onSwipeRight != null 
          ? _handleHorizontalDrag 
          : null,
      onVerticalDragEnd: widget.onSwipeUp != null || widget.onSwipeDown != null 
          ? _handleVerticalDrag 
          : null,
      behavior: HitTestBehavior.opaque,
      child: content,
    );
  }
}

// Specialized gesture detectors for common use cases
class SwipeableCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onSwipeLeft;
  final VoidCallback? onSwipeRight;
  final VoidCallback? onTap;

  const SwipeableCard({
    super.key,
    required this.child,
    this.onSwipeLeft,
    this.onSwipeRight,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CustomGestureDetector(
      onTap: onTap,
      onSwipeLeft: onSwipeLeft,
      onSwipeRight: onSwipeRight,
      enableScaleAnimation: true,
      child: child,
    );
  }
}

class LongPressReveal extends StatefulWidget {
  final Widget child;
  final Widget revealedChild;
  final Duration revealDuration;

  const LongPressReveal({
    super.key,
    required this.child,
    required this.revealedChild,
    this.revealDuration = const Duration(milliseconds: 300),
  });

  @override
  State<LongPressReveal> createState() => _LongPressRevealState();
}

class _LongPressRevealState extends State<LongPressReveal> {
  bool _isRevealed = false;

  @override
  Widget build(BuildContext context) {
    return CustomGestureDetector(
      onLongPress: () {
        setState(() {
          _isRevealed = !_isRevealed;
        });
      },
      onTap: () {
        if (_isRevealed) {
          setState(() {
            _isRevealed = false;
          });
        }
      },
      child: AnimatedCrossFade(
        duration: widget.revealDuration,
        crossFadeState: _isRevealed 
            ? CrossFadeState.showSecond 
            : CrossFadeState.showFirst,
        firstChild: widget.child,
        secondChild: widget.revealedChild,
      ),
    );
  }
}