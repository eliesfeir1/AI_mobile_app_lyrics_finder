import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../state/providers.dart';

/// Animated splash: logo, name and a circular progress ring. Always dark so it
/// looks the same regardless of the phone theme.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({
    super.key,
    this.duration = const Duration(milliseconds: 2400),
  });
  final Duration duration;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _timer = Timer(widget.duration, _next);
  }

  void _next() {
    if (!mounted) return;
    final lang = ref.read(settingsProvider).languageCode;
    context.go(lang == null ? '/language' : '/search');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF14121F);
    final accent = AppColors.dark.accent;
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        // Full width: without this the Column shrinks to its widest child and
        // sits at the left edge of the screen.
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(flex: 5),
              ScaleTransition(
                scale: Tween(begin: 0.97, end: 1.04).animate(
                  CurvedAnimation(
                    parent: _ctrl.drive(
                      TweenSequence([
                        TweenSequenceItem(
                          tween: Tween(begin: 0.0, end: 1.0),
                          weight: 1,
                        ),
                        TweenSequenceItem(
                          tween: Tween(begin: 1.0, end: 0.0),
                          weight: 1,
                        ),
                      ]),
                    ),
                    curve: Curves.easeInOut,
                  ),
                ),
                child: Container(
                  width: 148,
                  height: 148,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(46),
                  ),
                  child: const Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(Icons.search_rounded, size: 84, color: bg),
                      Positioned(
                        left: 56,
                        top: 50,
                        child: Icon(
                          Icons.music_note_rounded,
                          size: 28,
                          color: bg,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),
              Text(
                'Lyrics Finder',
                style: AppFonts.heading(
                  const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.2,
                    color: Color(0xFFF4F3FA),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'باحث الكلمات',
                style: AppFonts.heading(
                  TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: accent,
                  ),
                  arabic: true,
                ),
              ),
              const Spacer(flex: 4),
              Semantics(
                label: 'Loading',
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: AnimatedBuilder(
                    animation: _ctrl,
                    builder: (_, _) => CustomPaint(
                      painter: _RingPainter(
                        progress: _ctrl.value,
                        track: const Color(0xFF2A2840),
                        color: accent,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Getting your songs ready…',
                style: TextStyle(fontSize: 14, color: Color(0xFFB5B3C8)),
              ),
              const SizedBox(height: 56),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.track,
    required this.color,
  });
  final double progress;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke
      ..color = color;
    // A sweep that grows and shrinks while the ring spins.
    final grow = (math.sin(progress * math.pi * 2 - math.pi / 2) + 1) / 2;
    final sweep = math.pi * 2 * (0.15 + 0.6 * grow);
    canvas.drawArc(
      rect,
      progress * math.pi * 2 - math.pi / 2,
      sweep,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
