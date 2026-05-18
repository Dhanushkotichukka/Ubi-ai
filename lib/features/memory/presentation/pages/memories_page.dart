import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../data/models/memory_entity.dart';
import '../../../../core/services/supabase_memory_service.dart';
import '../../../../core/services/security_service.dart';
import '../../../../core/services/service_providers.dart';
import '../../../../core/constants/ubi_colors.dart';

// ── Provider (Phase 2B Fix) ─────────────────────────────────────────────────
// Uses getAllMemories() instead of searchMemories("") for the full list view.
final memoryNotifierProvider = FutureProvider.autoDispose<List<MemoryEntity>>((ref) async {
  final service = ref.read(supabaseMemoryServiceProvider);
  return service.getAllMemories();
});

class MemoriesPage extends ConsumerStatefulWidget {
  const MemoriesPage({super.key});

  @override
  ConsumerState<MemoriesPage> createState() => _MemoriesPageState();
}

class _MemoriesPageState extends ConsumerState<MemoriesPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isSecureUnlocked = false;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_handleTabSelection);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleTabSelection() {
    if (_tabController.index == 1 && !_isSecureUnlocked) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showPinDialog());
    }
    setState(() {});
  }

  Future<void> _showPinDialog() async {
    final previousIndex = _tabController.previousIndex;
    final pinController = TextEditingController();
    final hint = ref.read(securityServiceProvider).getHint();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: UbiColors.bgSecondary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock, size: 40, color: Colors.amberAccent),
              const SizedBox(height: 16),
              Text('Secure Vault',
                  style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Enter Time-Based PIN ($hint)',
                  style: GoogleFonts.outfit(
                      color: Colors.white54, fontSize: 12)),
              const SizedBox(height: 20),
              TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                obscureText: true,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 8),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.amberAccent)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.amberAccent, width: 2)),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _tabController.animateTo(previousIndex);
                      },
                      child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amberAccent,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      onPressed: () {
                        final isValid =
                            ref.read(securityServiceProvider).verifyPin(pinController.text);
                        if (isValid) {
                          setState(() => _isSecureUnlocked = true);
                          Navigator.pop(ctx);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                              content: Text('Incorrect PIN. Access Denied.'),
                              backgroundColor: Colors.redAccent));
                          pinController.clear();
                        }
                      },
                      child: const Text('Unlock'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: UbiColors.bgPrimary,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              UbiColors.bgPrimary,
              UbiColors.bgSecondary.withValues(alpha: 0.8),
              const Color(0xFF0A0A15),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildSearchBar(),
              _buildTabBar(),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _MemoryListView(
                        type: 'general',
                        isSecure: false,
                        searchQuery: _searchQuery,
                        onEdit: (m) => _showAddEditDialog(m)),
                    _isSecureUnlocked
                        ? _MemoryListView(
                            type: 'secret',
                            isSecure: true,
                            searchQuery: _searchQuery,
                            onEdit: (m) => _showAddEditDialog(m))
                        : _buildLockedVault(),
                    _MemoryListView(
                        type: 'reminder',
                        isSecure: false,
                        searchQuery: _searchQuery,
                        onEdit: (m) => _showAddEditDialog(m)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditDialog(null),
        backgroundColor: UbiColors.accentPrimary,
        label: Text('Add Memory',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        icon: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white70),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('MEMORY BANK',
                    style: GoogleFonts.outfit(
                        color: UbiColors.accentCyan,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2)),
                Text('Second Brain',
                    style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white54),
            onPressed: () => ref.invalidate(memoryNotifierProvider),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: UbiColors.bgGlass,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: UbiColors.borderSubtle),
        ),
        child: TextField(
          controller: _searchController,
          style: GoogleFonts.outfit(color: Colors.white),
          onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
          decoration: InputDecoration(
            hintText: 'Search memories...',
            hintStyle: GoogleFonts.outfit(color: Colors.white38),
            prefixIcon: const Icon(Icons.search, color: Colors.white38),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close, color: Colors.white38),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    })
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: UbiColors.bgGlass,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: UbiColors.borderSubtle),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: UbiColors.accentPrimary.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: UbiColors.accentPrimary, width: 1),
        ),
        labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 12),
        unselectedLabelStyle: GoogleFonts.outfit(fontSize: 12),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white38,
        tabs: const [
          Tab(icon: Icon(Icons.psychology, size: 18), text: 'General'),
          Tab(icon: Icon(Icons.lock, size: 18), text: 'Secure'),
          Tab(icon: Icon(Icons.alarm, size: 18), text: 'Reminders'),
        ],
      ),
    );
  }

  Widget _buildLockedVault() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.lock, size: 60, color: Colors.amberAccent)
              .animate()
              .scale(duration: 600.ms, curve: Curves.easeOutBack),
          const SizedBox(height: 16),
          Text('Secure Vault Locked',
              style: GoogleFonts.outfit(
                  color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Sensitive credentials are protected',
              style: GoogleFonts.outfit(color: Colors.white38, fontSize: 13)),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showPinDialog,
            icon: const Icon(Icons.lock_open),
            label: const Text('Unlock Vault'),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amberAccent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddEditDialog(MemoryEntity? memory) async {
    final contentController = TextEditingController(text: memory?.content ?? '');
    bool isSecure = _tabController.index == 1;

    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: UbiColors.bgSecondary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(memory == null ? 'New Memory' : 'Edit Memory',
                  style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: contentController,
                maxLines: 4,
                style: GoogleFonts.outfit(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'What should I remember?',
                  hintStyle: GoogleFonts.outfit(color: Colors.white38),
                  filled: true,
                  fillColor: UbiColors.bgGlass,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: UbiColors.borderSubtle)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          BorderSide(color: UbiColors.accentPrimary, width: 2)),
                ),
              ),
              const SizedBox(height: 12),
              StatefulBuilder(builder: (_, setLocal) {
                return SwitchListTile(
                  title: Text('Secure Storage',
                      style: GoogleFonts.outfit(color: Colors.white, fontSize: 14)),
                  subtitle: Text('Stored in encrypted vault',
                      style: GoogleFonts.outfit(color: Colors.white38, fontSize: 12)),
                  value: isSecure,
                  activeColor: Colors.amberAccent,
                  onChanged: (v) => setLocal(() => isSecure = v),
                  contentPadding: EdgeInsets.zero,
                );
              }),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('Cancel',
                          style: GoogleFonts.outfit(color: Colors.white54)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: UbiColors.accentPrimary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      onPressed: () async {
                        if (contentController.text.trim().isEmpty) return;
                        final newMem = memory?.copyWith(
                                content: contentController.text.trim()) ??
                            (MemoryEntity()
                              ..content = contentController.text.trim()
                              ..timestamp = DateTime.now()
                              ..isSecure = isSecure
                              ..type = isSecure ? 'secret' : 'general');
                        await ref
                            .read(supabaseMemoryServiceProvider)
                            .storeMemory(newMem);
                        ref.invalidate(memoryNotifierProvider);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Text('Save',
                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Memory List View ─────────────────────────────────────────────────────────
class _MemoryListView extends ConsumerWidget {
  final String type;
  final bool isSecure;
  final String searchQuery;
  final void Function(MemoryEntity) onEdit;

  const _MemoryListView({
    required this.type,
    required this.isSecure,
    required this.searchQuery,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memoriesAsync = ref.watch(memoryNotifierProvider);

    return memoriesAsync.when(
      data: (all) {
        var filtered = all.where((m) {
          if (isSecure) return m.isSecure;
          if (m.isSecure) return false;
          if (type == 'reminder') {
            return m.type == 'reminder' ||
                m.content.toLowerCase().contains('remind') ||
                m.content.toLowerCase().contains('birthday');
          }
          return m.type != 'reminder';
        }).toList();

        if (searchQuery.isNotEmpty) {
          filtered = filtered
              .where((m) => m.content.toLowerCase().contains(searchQuery))
              .toList();
        }

        if (filtered.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.inbox_outlined,
                    size: 60,
                    color: Colors.white24),
                const SizedBox(height: 16),
                Text(searchQuery.isEmpty ? 'No memories yet' : 'No matches found',
                    style: GoogleFonts.outfit(color: Colors.white38, fontSize: 16)),
                if (searchQuery.isEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Say "Remember that..." or tap +',
                      style: GoogleFonts.outfit(color: Colors.white24, fontSize: 13)),
                ],
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          itemCount: filtered.length,
          itemBuilder: (context, i) {
            final mem = filtered[i];
            return _MemoryCard(memory: mem, onEdit: onEdit)
                .animate()
                .fadeIn(delay: (i * 50).ms, duration: 300.ms)
                .slideX(begin: 0.1, end: 0);
          },
        );
      },
      loading: () => const Center(
          child: CircularProgressIndicator(color: Colors.purpleAccent)),
      error: (e, _) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
            const SizedBox(height: 12),
            Text('Failed to load memories',
                style: GoogleFonts.outfit(color: Colors.white70)),
            const SizedBox(height: 8),
            Text(e.toString(),
                style: GoogleFonts.outfit(
                    color: Colors.white38, fontSize: 12),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ref.invalidate(memoryNotifierProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Memory Card ──────────────────────────────────────────────────────────────
class _MemoryCard extends ConsumerWidget {
  final MemoryEntity memory;
  final void Function(MemoryEntity) onEdit;

  const _MemoryCard({required this.memory, required this.onEdit});

  Color get _typeColor {
    if (memory.isSecure) return Colors.amberAccent;
    if (memory.type == 'reminder') return Colors.cyanAccent;
    return Colors.purpleAccent;
  }

  IconData get _typeIcon {
    if (memory.isSecure) return Icons.lock;
    if (memory.type == 'reminder') return Icons.alarm;
    return Icons.psychology;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: UbiColors.bgGlass,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _typeColor.withValues(alpha: 0.2), width: 1),
        boxShadow: [
          BoxShadow(
            color: _typeColor.withValues(alpha: 0.05),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => onEdit(memory),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _typeColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(_typeIcon, color: _typeColor, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        memory.isSecure ? '•••••••••••••' : memory.content,
                        style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            DateFormat('MMM d, h:mm a').format(memory.timestamp),
                            style: GoogleFonts.outfit(
                                color: Colors.white38, fontSize: 11),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _typeColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              memory.type.toUpperCase(),
                              style: GoogleFonts.outfit(
                                  color: _typeColor,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert,
                      color: Colors.white38, size: 18),
                  color: UbiColors.bgSecondary,
                  onSelected: (v) async {
                    if (v == 'delete' && memory.remoteId != null) {
                      await ref
                          .read(supabaseMemoryServiceProvider)
                          .deleteMemory(memory.remoteId!);
                      ref.invalidate(memoryNotifierProvider);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(children: [
                        const Icon(Icons.edit, color: Colors.white54, size: 16),
                        const SizedBox(width: 8),
                        Text('Edit',
                            style: GoogleFonts.outfit(color: Colors.white)),
                      ]),
                      onTap: () => onEdit(memory),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(children: [
                        const Icon(Icons.delete, color: Colors.redAccent, size: 16),
                        const SizedBox(width: 8),
                        Text('Delete',
                            style:
                                GoogleFonts.outfit(color: Colors.redAccent)),
                      ]),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
