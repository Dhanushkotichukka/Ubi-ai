import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../domain/entities/assistant_status.dart';
import '../providers/assistant_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../voice/data/datasources/voice_service.dart';
import 'pin_entry_overlay.dart';
import 'package:ubi/core/constants/ubi_colors.dart';
import 'package:ubi/core/globals.dart';

class AssistantOverlay extends ConsumerStatefulWidget {
  const AssistantOverlay({super.key});

  @override
  ConsumerState<AssistantOverlay> createState() => _AssistantOverlayState();
}

class _AssistantOverlayState extends ConsumerState<AssistantOverlay>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        ref.read(assistantNotifierProvider.notifier).init();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    _rotateController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      ref.read(voiceDataSourceProvider).stopListening();
      ref.read(voiceDataSourceProvider).stop();
      ref.read(assistantNotifierProvider.notifier).enterStoppedMode();
    } else if (state == AppLifecycleState.resumed) {
      ref.read(assistantNotifierProvider.notifier).startPassiveListening();
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(assistantNotifierProvider);
    final authState = ref.watch(authNotifierProvider);

    if (!status.isVisible || authState.value != true) {
      return const SizedBox.shrink();
    }

    return Stack(
      children: [
        _buildFloatingOrb(status),
        if (status.showPinInput)
          PinEntryOverlay(
            hint: status.secureHint ?? 'Enter Secret Code',
            onConfirm: (pin) {
              ref.read(assistantNotifierProvider.notifier).submitPin(pin);
            },
            onCancel: () {
              ref.read(assistantNotifierProvider.notifier).togglePinInput(false);
            },
          ),
      ],
    );
  }

  Widget _buildFloatingOrb(AssistantStatus status) {
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 600),
      curve: Curves.elasticOut,
      left: status.position.dx,
      top: status.position.dy,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: (details) {
          final current = ref.read(assistantNotifierProvider).position;
          ref
              .read(assistantNotifierProvider.notifier)
              .moveAssistant(current + details.delta);
        },
        onPanEnd: (details) {
          final current = ref.read(assistantNotifierProvider).position;
          final screenWidth = MediaQuery.of(context).size.width;
          final targetX =
              current.dx < (screenWidth / 2) ? 16.0 : (screenWidth - 86.0);
          ref
              .read(assistantNotifierProvider.notifier)
              .moveAssistant(Offset(targetX, current.dy));
        },
        onTap: () {
          final notifier = ref.read(assistantNotifierProvider.notifier);
          final currentStatus = ref.read(assistantNotifierProvider);
          if (currentStatus.animationState == AssistantAnimationState.activeListening ||
              currentStatus.animationState == AssistantAnimationState.thinking ||
              currentStatus.animationState == AssistantAnimationState.responding) {
            ref.read(voiceDataSourceProvider).stopListening();
            ref.read(voiceDataSourceProvider).stop();
            notifier.enterStoppedMode();
          } else {
            notifier.startActiveListening();
          }
        },
        onLongPress: () {
          ref.read(voiceDataSourceProvider).stopListening();
          ref.read(assistantNotifierProvider.notifier).startActiveListening();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (status.message != null)
              _buildMessageBubble(status.message!, status.animationState),
            if (status.message != null) const SizedBox(height: 10),
            _buildArcReactorOrb(status),
          ],
        ),
      ),
    );
  }

  // ── PREMIUM MESSAGE BUBBLE ───────────────────────────────────────────────────
  Widget _buildMessageBubble(String message, AssistantAnimationState animState) {
    final bubbleColor = _getStateColor(animState);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      constraints: const BoxConstraints(maxWidth: 240),
      decoration: BoxDecoration(
        color: UbiColors.bgSecondary,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(4),
        ),
        border: Border.all(
          color: bubbleColor.withValues(alpha: 0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: bubbleColor.withValues(alpha: 0.15),
            blurRadius: 20,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: bubbleColor,
                  boxShadow: [
                    BoxShadow(color: bubbleColor.withValues(alpha: 0.6), blurRadius: 4),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Text(
                _getStateLabel(animState),
                style: GoogleFonts.outfit(
                  color: bubbleColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: GoogleFonts.outfit(
              color: UbiColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w400,
              height: 1.4,
            ),
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 250.ms)
        .slideY(begin: 0.15, end: 0, curve: Curves.easeOutCubic);
  }

  // ── ARC REACTOR ORB ─────────────────────────────────────────────────────────
  Widget _buildArcReactorOrb(AssistantStatus status) {
    final stateColor = _getStateColor(status.animationState);
    final isListening = status.animationState == AssistantAnimationState.activeListening;
    final isThinking = status.animationState == AssistantAnimationState.thinking;
    final isResponding = status.animationState == AssistantAnimationState.responding;

    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer glow pulse
          AnimatedBuilder(
            animation: _pulseController,
            builder: (_, __) => Container(
              width: 72 + (isListening || isThinking ? 16 * _pulseController.value : 0),
              height: 72 + (isListening || isThinking ? 16 * _pulseController.value : 0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: stateColor.withValues(
                      alpha: isListening || isThinking
                          ? 0.3 + 0.2 * _pulseController.value
                          : 0.15,
                    ),
                    blurRadius: isListening ? 30 : 20,
                    spreadRadius: isListening ? 8 : 3,
                  ),
                ],
              ),
            ),
          ),

          // Rotating arc ring (visible when thinking)
          if (isThinking)
            AnimatedBuilder(
              animation: _rotateController,
              builder: (_, __) => Transform.rotate(
                angle: _rotateController.value * 2 * pi,
                child: CustomPaint(
                  size: const Size(68, 68),
                  painter: _ArcRingPainter(color: stateColor),
                ),
              ),
            ),

          // Mid ring
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: stateColor.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
          ),

          // Core orb
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  _getOrbInnerColor(status.animationState),
                  UbiColors.bgPrimary,
                ],
              ),
              border: Border.all(
                color: stateColor.withValues(alpha: 0.8),
                width: 2,
              ),
            ),
          ),

          // Icon or wave bars
          if (isListening)
            _buildWaveBars(stateColor)
          else
            _buildStateIcon(status.animationState, stateColor),
        ],
      ),
    );
  }

  Widget _buildWaveBars(Color color) {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (_, __) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(5, (i) {
            final phase = (i / 4.0);
            final wave = sin(_waveController.value * pi + phase * 2 * pi);
            final barHeight = 10.0 + 14.0 * ((wave + 1) / 2);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 3,
              height: barHeight,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildStateIcon(AssistantAnimationState state, Color color) {
    IconData icon;
    switch (state) {
      case AssistantAnimationState.passive:
        icon = Icons.blur_circular_rounded;
        break;
      case AssistantAnimationState.thinking:
        icon = Icons.auto_awesome;
        break;
      case AssistantAnimationState.responding:
        icon = Icons.waves_rounded;
        break;
      case AssistantAnimationState.locked:
        icon = Icons.lock_rounded;
        break;
      case AssistantAnimationState.error:
        icon = Icons.error_outline_rounded;
        break;
      case AssistantAnimationState.success:
        icon = Icons.check_circle_outline_rounded;
        break;
      default:
        icon = Icons.blur_circular_rounded;
    }
    return Icon(icon, color: color, size: 26);
  }

  Color _getStateColor(AssistantAnimationState state) {
    switch (state) {
      case AssistantAnimationState.passive:
        return UbiColors.accentBlue;
      case AssistantAnimationState.activeListening:
        return UbiColors.accentPrimary;
      case AssistantAnimationState.thinking:
        return const Color(0xFFA855F7);
      case AssistantAnimationState.responding:
        return UbiColors.accentGreen;
      case AssistantAnimationState.error:
        return UbiColors.accentRed;
      case AssistantAnimationState.success:
        return UbiColors.accentGreen;
      case AssistantAnimationState.locked:
        return UbiColors.accentGold;
      default:
        return UbiColors.accentPrimary;
    }
  }

  Color _getOrbInnerColor(AssistantAnimationState state) {
    switch (state) {
      case AssistantAnimationState.passive:
        return const Color(0xFF0A1628);
      case AssistantAnimationState.activeListening:
        return const Color(0xFF1A0D2E);
      case AssistantAnimationState.thinking:
        return const Color(0xFF160D2A);
      case AssistantAnimationState.responding:
        return const Color(0xFF0A2010);
      case AssistantAnimationState.error:
        return const Color(0xFF2E0A0A);
      case AssistantAnimationState.locked:
        return const Color(0xFF1A1502);
      default:
        return UbiColors.bgPrimary;
    }
  }

  String _getStateLabel(AssistantAnimationState state) {
    switch (state) {
      case AssistantAnimationState.passive: return 'STANDBY';
      case AssistantAnimationState.activeListening: return 'LISTENING';
      case AssistantAnimationState.thinking: return 'PROCESSING';
      case AssistantAnimationState.responding: return 'UBI';
      case AssistantAnimationState.error: return 'ERROR';
      case AssistantAnimationState.success: return 'DONE';
      case AssistantAnimationState.locked: return 'SECURE';
      default: return 'UBI';
    }
  }
}

// ── ARC RING PAINTER ────────────────────────────────────────────────────────
class _ArcRingPainter extends CustomPainter {
  final Color color;
  const _ArcRingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    // Draw 3 arcs with gaps
    for (int i = 0; i < 3; i++) {
      final start = (i * 2 * pi / 3);
      paint.color = color.withValues(alpha: 0.8 - i * 0.2);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        pi / 2.2,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ArcRingPainter old) => old.color != color;
}
