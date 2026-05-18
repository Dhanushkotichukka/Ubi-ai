import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/ubi_colors.dart';
import '../../../assistant/domain/entities/assistant_status.dart';
import '../../../assistant/presentation/providers/assistant_provider.dart';
import '../../../../shared/widgets/ubi_glass_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  late AnimationController _bgPulse;

  @override
  void initState() {
    super.initState();
    _bgPulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bgPulse.dispose();
    super.dispose();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _getGreetingEmoji() {
    final hour = DateTime.now().hour;
    if (hour < 12) return '🌅';
    if (hour < 17) return '☀️';
    return '🌙';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: UbiColors.bgPrimary,
      body: AnimatedBuilder(
        animation: _bgPulse,
        builder: (context, child) {
          return Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topRight,
                radius: 1.4,
                colors: [
                  UbiColors.accentPrimary.withValues(
                      alpha: 0.08 + 0.04 * _bgPulse.value),
                  UbiColors.bgPrimary,
                  const Color(0xFF060608),
                ],
              ),
            ),
            child: child,
          );
        },
        child: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildAppBar(),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const SizedBox(height: 8),
                    _buildGreetingSection(),
                    const SizedBox(height: 28),
                    _buildVoiceHint(),
                    const SizedBox(height: 28),
                    _buildSectionLabel('MODULES'),
                    const SizedBox(height: 14),
                    _buildModuleGrid(),
                    const SizedBox(height: 28),
                    _buildSectionLabel('SYSTEM STATUS'),
                    const SizedBox(height: 14),
                    _buildStatusPanel(),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      floating: true,
      title: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: UbiColors.accentGreen,
              boxShadow: [
                BoxShadow(color: UbiColors.accentGreen.withValues(alpha: 0.7), blurRadius: 8),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'UBI OS',
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 18,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: UbiColors.accentPrimary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: UbiColors.accentPrimary.withValues(alpha: 0.3)),
            ),
            child: Text(
              'v4.0',
              style: GoogleFonts.outfit(
                color: UbiColors.accentPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.shield_outlined, color: UbiColors.accentGold, size: 22),
          onPressed: () => Navigator.pushNamed(context, '/vault'),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildGreetingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_getGreetingEmoji()}  ${_getGreeting()}',
          style: GoogleFonts.outfit(
            color: UbiColors.accentCyan,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            letterSpacing: 1,
          ),
        ).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: 6),
        Text(
          'Welcome back, Sir.',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ).animate().fadeIn(delay: 200.ms).slideX(begin: -0.1, end: 0),
        const SizedBox(height: 8),
        Text(
          'All systems operational. Ready to assist.',
          style: GoogleFonts.outfit(
            color: Colors.white38,
            fontSize: 13,
          ),
        ).animate().fadeIn(delay: 300.ms),
      ],
    );
  }

  Widget _buildVoiceHint() {
    return GestureDetector(
      onTap: () => ref.read(assistantNotifierProvider.notifier).startActiveListening(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              UbiColors.accentPrimary.withValues(alpha: 0.12),
              UbiColors.accentCyan.withValues(alpha: 0.06),
            ],
          ),
          border: Border.all(
            color: UbiColors.accentPrimary.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: UbiColors.accentPrimary.withValues(alpha: 0.2),
              ),
              child: const Icon(Icons.mic, color: UbiColors.accentPrimary, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Voice Command',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    "Say 'Hey Ubi' or tap to speak",
                    style: GoogleFonts.outfit(
                      color: Colors.white38,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.white24, size: 20),
          ],
        ),
      ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1, end: 0),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.outfit(
        color: Colors.white24,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 2,
      ),
    );
  }

  Widget _buildModuleGrid() {
    final modules = [
      _ModuleData(
        icon: Icons.lock_rounded,
        title: 'VAULT',
        subtitle: 'Secure Wallet',
        gradient: [const Color(0xFFFFD700), const Color(0xFFFF8C00)],
        route: '/vault',
        delay: 0,
      ),
      _ModuleData(
        icon: Icons.psychology_rounded,
        title: 'MEMORY',
        subtitle: 'Second Brain',
        gradient: [const Color(0xFF9C27B0), const Color(0xFF6C63FF)],
        route: '/memories',
        delay: 60,
      ),
      _ModuleData(
        icon: Icons.language_rounded,
        title: 'BROWSER',
        subtitle: 'Smart Web',
        gradient: [const Color(0xFF2196F3), const Color(0xFF00BCD4)],
        route: '/browser',
        arguments: 'newtab',
        delay: 120,
      ),
      _ModuleData(
        icon: Icons.chat_bubble_rounded,
        title: 'SESSIONS',
        subtitle: 'Chat History',
        gradient: [const Color(0xFF4CAF50), const Color(0xFF00C853)],
        route: '/chat',
        delay: 180,
      ),
    ];

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 14,
      crossAxisSpacing: 14,
      childAspectRatio: 1.05,
      children: modules.map((m) => _buildModuleCard(m)).toList(),
    );
  }

  Widget _buildModuleCard(_ModuleData m) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, m.route, arguments: m.arguments),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: UbiColors.bgSecondary,
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          boxShadow: [
            BoxShadow(
              color: m.gradient.first.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // Top-right glow
              Positioned(
                top: -20,
                right: -20,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        m.gradient.first.withValues(alpha: 0.2),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: m.gradient,
                        ),
                      ),
                      child: Icon(m.icon, color: Colors.white, size: 22),
                    ),
                    const Spacer(),
                    Text(
                      m.title,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      m.subtitle,
                      style: GoogleFonts.outfit(
                        color: Colors.white38,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(delay: m.delay.ms, duration: 400.ms)
        .slideY(begin: 0.2, end: 0, curve: Curves.easeOutCubic);
  }

  Widget _buildStatusPanel() {
    final assistantState = ref.watch(assistantNotifierProvider);
    final stateLabel = _stateLabel(assistantState.animationState);
    final stateColor = _stateColor(assistantState.animationState);

    return UbiGlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildStatusRow(
            Icons.radio_button_checked,
            'AI Status',
            stateLabel,
            stateColor,
          ),
          const Divider(color: Color(0x14FFFFFF), height: 24),
          _buildStatusRow(
            Icons.memory_rounded,
            'Memory Engine',
            'Supabase · Active',
            UbiColors.accentCyan,
          ),
          const Divider(color: Color(0x14FFFFFF), height: 24),
          _buildStatusRow(
            Icons.shield_rounded,
            'Vault',
            'Encrypted · Ready',
            UbiColors.accentGold,
          ),
        ],
      ),
    ).animate().fadeIn(delay: 500.ms, duration: 400.ms);
  }

  Widget _buildStatusRow(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.12),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: GoogleFonts.outfit(color: Colors.white54, fontSize: 13),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Text(
            value,
            style: GoogleFonts.outfit(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  String _stateLabel(AssistantAnimationState s) {
    switch (s) {
      case AssistantAnimationState.passive: return 'Passive · Ready';
      case AssistantAnimationState.activeListening: return 'Listening...';
      case AssistantAnimationState.thinking: return 'Processing...';
      case AssistantAnimationState.responding: return 'Responding...';
      case AssistantAnimationState.error: return 'Error';
      default: return 'Online';
    }
  }

  Color _stateColor(AssistantAnimationState s) {
    switch (s) {
      case AssistantAnimationState.activeListening: return UbiColors.accentPrimary;
      case AssistantAnimationState.thinking: return const Color(0xFFA855F7);
      case AssistantAnimationState.responding: return UbiColors.accentGreen;
      case AssistantAnimationState.error: return UbiColors.accentRed;
      default: return UbiColors.accentCyan;
    }
  }
}

class _ModuleData {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color> gradient;
  final String route;
  final Object? arguments;
  final int delay;

  const _ModuleData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.route,
    this.arguments,
    required this.delay,
  });
}
