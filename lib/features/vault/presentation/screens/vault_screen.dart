import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/ubi_colors.dart';
import '../../../../shared/widgets/ubi_glass_card.dart';
import '../providers/vault_provider.dart';
import '../../../memory/presentation/providers/memory_provider.dart';
import '../../../assistant/presentation/providers/assistant_provider.dart';
import '../../../../core/utils/ubi_security_utils.dart';

class VaultScreen extends ConsumerStatefulWidget {
  const VaultScreen({super.key});

  @override
  ConsumerState<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends ConsumerState<VaultScreen> {
  final Map<int, bool> _revealedStatus = {};

  @override
  Widget build(BuildContext context) {
    final secretsAsync = ref.watch(vaultNotifierProvider);
    final memoryState = ref.watch(memoryNotifierProvider);

    return Scaffold(
      backgroundColor: UbiColors.bgPrimary,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [UbiColors.bgPrimary, const Color(0xFF0F0F1A)],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              Expanded(
                child: secretsAsync.when(
                  data: (secrets) => memoryState.when(
                    data: (memories) {
                      final secureItems = memories.where((m) => m.isSecure).toList();
                      return _buildContent(secrets, secureItems);
                    },
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text("Error: $e")),
                  ),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text("Error: $e")),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: UbiColors.accentCyan,
        onPressed: () => _showAddDialog(),
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(height: 20),
          Text(
            "SECURE WALLET",
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          Text(
            "M1 Sector • AES-256 Encrypted",
            style: GoogleFonts.outfit(
              color: Colors.amberAccent.withOpacity(0.8),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(Map<String, String> manualSecrets, List<dynamic> voiceSecrets) {
    if (manualSecrets.isEmpty && voiceSecrets.isEmpty) {
      return Center(
        child: Opacity(
          opacity: 0.5,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 80, color: Colors.white),
              const SizedBox(height: 16),
              Text("Vault is empty", style: GoogleFonts.outfit(color: Colors.white)),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        if (voiceSecrets.isNotEmpty) ...[
          _buildSectionHeader("VOICE CAPTURES"),
          ...voiceSecrets.map((m) => _buildSecretCard(m.id.toString(), "SECURE MEMORY", m.content, isVoice: true)),
        ],
        const SizedBox(height: 24),
        if (manualSecrets.isNotEmpty) ...[
          _buildSectionHeader("MANUAL ENTRIES"),
          ...manualSecrets.entries.map((e) => _buildSecretCard(e.key, e.key, e.value)),
        ],
        const SizedBox(height: 100), // Bottom padding
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title,
        style: GoogleFonts.outfit(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5),
      ),
    );
  }

  Widget _buildSecretCard(String id, String title, String value, {bool isVoice = false}) {
    final isRevealed = _revealedStatus[id.hashCode] ?? false;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: UbiGlassCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isVoice ? Colors.purpleAccent.withOpacity(0.1) : Colors.amberAccent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(isVoice ? Icons.mic_none : Icons.vpn_key_outlined, 
                          color: isVoice ? Colors.purpleAccent : Colors.amberAccent, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(
                    isRevealed ? value : "••••••••••••",
                    style: GoogleFonts.robotoMono(color: isRevealed ? UbiColors.accentCyan : Colors.white24, fontSize: 13),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(isRevealed ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.white38, size: 20),
              onPressed: () => _handleReveal(id, value),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.white24, size: 20),
              onPressed: () => _handleDelete(id, isVoice),
            ),
          ],
        ),
      ),
    );
  }

  void _handleReveal(String id, String value) {
    if (_revealedStatus[id.hashCode] == true) {
      setState(() => _revealedStatus[id.hashCode] = false);
      return;
    }

    // Request PIN via Overlay
    final dynamicDigit = UbiSecurityUtils.getDynamicTimeDigit();
    ref.read(assistantNotifierProvider.notifier).togglePinInput(true, hint: "Verification Required (+ Time Digit: $dynamicDigit)");
    
    // In a real app, we'd listen for the PIN success. 
    // Here we simulate the verification locally for UI demonstration.
    _showPinDialog(id);
  }

  void _showPinDialog(String id) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: UbiColors.bgSecondary,
        title: Text("Enter 5-Digit PIN", style: GoogleFonts.outfit(color: Colors.white)),
        content: TextField(
          controller: controller,
          obscureText: true,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: "Base PIN + Time Digit", hintStyle: TextStyle(color: Colors.white24)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              final isValid = UbiSecurityUtils.verifyDynamicPin(controller.text, "1234");
              if (isValid) {
                setState(() => _revealedStatus[id.hashCode] = true);
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Invalid PIN for this time sector.")));
              }
            },
            child: const Text("Verify", style: TextStyle(color: UbiColors.accentCyan)),
          ),
        ],
      ),
    );
  }

  void _handleDelete(String id, bool isVoice) {
    if (isVoice) {
      // Logic for deleting from Supabase/Memory
    } else {
      ref.read(vaultNotifierProvider.notifier).deleteSecret(id);
    }
  }

  void _showAddDialog() {
    final keyController = TextEditingController();
    final valueController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: UbiColors.bgSecondary,
        title: Text("New Manual Entry", style: GoogleFonts.outfit(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: keyController, decoration: const InputDecoration(labelText: "Label"), style: const TextStyle(color: Colors.white)),
            TextField(controller: valueController, decoration: const InputDecoration(labelText: "Secret Value"), obscureText: true, style: const TextStyle(color: Colors.white)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              ref.read(vaultNotifierProvider.notifier).saveSecret(keyController.text, valueController.text);
              Navigator.pop(context);
            },
            child: const Text("Secure It"),
          ),
        ],
      ),
    );
  }
}
