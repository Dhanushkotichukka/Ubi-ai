import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../core/constants/ubi_colors.dart';

// ── Smart Browser Providers ───────────────────────────────────────────────────
final browserUrlProvider = StateProvider<String>((ref) => 'https://www.google.com');
final browserTitleProvider = StateProvider<String>((ref) => 'New Tab');
final browserLoadingProvider = StateProvider<bool>((ref) => false);
final browserCanGoBackProvider = StateProvider<bool>((ref) => false);
final browserCanGoForwardProvider = StateProvider<bool>((ref) => false);

// ── Quick Access Sites ────────────────────────────────────────────────────────
class _QuickSite {
  final String name;
  final String url;
  final IconData icon;
  final Color color;
  const _QuickSite({required this.name, required this.url, required this.icon, required this.color});
}

const _quickSites = [
  _QuickSite(name: 'YouTube', url: 'https://youtube.com', icon: Icons.play_circle, color: Colors.redAccent),
  _QuickSite(name: 'Google', url: 'https://google.com', icon: Icons.search, color: Colors.blueAccent),
  _QuickSite(name: 'GitHub', url: 'https://github.com', icon: Icons.code, color: Colors.white70),
  _QuickSite(name: 'Flutter Docs', url: 'https://docs.flutter.dev', icon: Icons.library_books, color: Colors.cyanAccent),
  _QuickSite(name: 'Pub.dev', url: 'https://pub.dev', icon: Icons.extension, color: Colors.purpleAccent),
  _QuickSite(name: 'Stack Overflow', url: 'https://stackoverflow.com', icon: Icons.help_outline, color: Colors.orangeAccent),
];

// Global callback: set by SmartBrowserPage when active, cleared on dispose
void Function(String url)? activeBrowserNavigate;
// Global callback: injects JS to click an element matching text
Future<void> Function(String text)? activeBrowserClick;
// Global callback: triggers scrolling
Future<void> Function(String direction)? activeBrowserScroll;
// Global callback: reads visible page text content for AI context
Future<String> Function()? activeBrowserGetContent;

// ── Browser Tab Model ────────────────────────────────────────────────────────
class _BrowserTab {
  final String id;
  String url;
  String title;
  bool isLoading;
  bool canGoBack;
  bool canGoForward;
  late WebViewController controller;
  _BrowserTab({required this.id, String? startUrl})
      : url = startUrl ?? '',
        title = 'New Tab',
        isLoading = false,
        canGoBack = false,
        canGoForward = false;
}

class SmartBrowserPage extends ConsumerStatefulWidget {
  final String? initialUrl;
  const SmartBrowserPage({super.key, this.initialUrl});
  @override
  ConsumerState<SmartBrowserPage> createState() => _SmartBrowserPageState();
}

class _SmartBrowserPageState extends ConsumerState<SmartBrowserPage> {
  final List<_BrowserTab> _tabs = [];
  int _activeTabIndex = 0;
  final _urlController = TextEditingController();
  bool _isUrlBarFocused = false;

  _BrowserTab get _activeTab => _tabs[_activeTabIndex];
  WebViewController get _controller => _activeTab.controller;
  bool get _isPageLoaded => _activeTab.url.isNotEmpty && _activeTab.url != 'about:blank' && !_activeTab.isLoading;

  @override
  void initState() {
    super.initState();
    // Create initial tab
    final startUrl = widget.initialUrl ?? '';
    _tabs.add(_createTab(startUrl));
    _activeTabIndex = 0;
    _urlController.text = startUrl;

    // Register global callbacks
    activeBrowserNavigate = _navigate;
    activeBrowserClick = _clickElement;
    activeBrowserScroll = _handleScrollDirection;
    activeBrowserGetContent = _getPageContentText;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String && args.isNotEmpty && args != _urlController.text) {
      Future.microtask(() => _navigate(args));
    }
  }

  _BrowserTab _createTab(String url) {
    final tab = _BrowserTab(id: DateTime.now().millisecondsSinceEpoch.toString(), startUrl: url);
    tab.controller = _buildController(tab, url);
    return tab;
  }

  void _addTab([String url = '']) {
    setState(() {
      _tabs.add(_createTab(url));
      _activeTabIndex = _tabs.length - 1;
      _syncActiveTabToProviders();
    });
  }

  void _closeTab(int index) {
    if (_tabs.length == 1) { _navigate('newtab'); return; }
    setState(() {
      _tabs.removeAt(index);
      if (_activeTabIndex >= _tabs.length) _activeTabIndex = _tabs.length - 1;
      _syncActiveTabToProviders();
    });
  }

  void _switchTab(int index) {
    setState(() {
      _activeTabIndex = index;
      _syncActiveTabToProviders();
    });
    _urlController.text = _activeTab.url;
  }

  void _syncActiveTabToProviders() {
    Future.microtask(() {
      if (!mounted) return;
      ref.read(browserUrlProvider.notifier).state = _activeTab.url;
      ref.read(browserTitleProvider.notifier).state = _activeTab.title;
      ref.read(browserLoadingProvider.notifier).state = _activeTab.isLoading;
      ref.read(browserCanGoBackProvider.notifier).state = _activeTab.canGoBack;
      ref.read(browserCanGoForwardProvider.notifier).state = _activeTab.canGoForward;
    });
  }

  WebViewController _buildController(_BrowserTab tab, String url) {
    // Separate assignment so ctrl is captured correctly in async closures
    final ctrl = WebViewController();
    ctrl.setJavaScriptMode(JavaScriptMode.unrestricted);
    ctrl.setNavigationDelegate(NavigationDelegate(
      onPageStarted: (u) {
        if (!mounted) return;
        Future.microtask(() {
          if (!mounted) return;
          setState(() {
            tab.isLoading = true;
            tab.url = u == 'about:blank' ? '' : u;
            if (u == 'about:blank') tab.title = 'New Tab';
          });
          _urlController.text = tab.url;
          _syncActiveTabToProviders();
        });
      },
      onPageFinished: (u) async {
        if (!mounted) return;
        final title = await ctrl.getTitle();
        final back = await ctrl.canGoBack();
        final fwd = await ctrl.canGoForward();
        Future.microtask(() {
          if (!mounted) return;
          setState(() {
            tab.isLoading = false;
            tab.canGoBack = back;
            tab.canGoForward = fwd;
            if (u != 'about:blank') {
              tab.url = u;
              tab.title = title ?? 'Page';
            }
          });
          _urlController.text = tab.url;
          _syncActiveTabToProviders();
        });
      },
      onWebResourceError: (error) {
        if (error.isForMainFrame != true) return;
        Future.microtask(() {
          if (!mounted) return;
          setState(() => tab.isLoading = false);
          _syncActiveTabToProviders();
        });
      },
    ));
    if (url.isNotEmpty && url != 'about:blank') ctrl.loadRequest(Uri.parse(url));
    return ctrl;
  }


  void _navigate(String input) {
    String url = input.trim();
    if (url.isEmpty) return;
    if (url == 'newtab') {
      setState(() { _activeTab.url = ''; _activeTab.title = 'New Tab'; });
      _urlController.text = '';
      _syncActiveTabToProviders();
      return;
    }
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      if (url.contains('.') && !url.contains(' ')) {
        url = 'https://$url';
      } else {
        url = 'https://www.google.com/search?q=${Uri.encodeComponent(url)}';
      }
    }
    _controller.loadRequest(Uri.parse(url));
    FocusScope.of(context).unfocus();
    setState(() => _isUrlBarFocused = false);
  }

  /// Extract readable text from the current page for AI summarization
  Future<String> _extractPageText() async {
    try {
      final result = await _controller.runJavaScriptReturningResult(
        "document.body.innerText.substring(0, 3000)"
      );
      return result.toString().replaceAll('"', '');
    } catch (e) {
      return '';
    }
  }

  /// Inject JS for scroll control (voice command: "scroll down")
  Future<void> _scrollDown() => _controller.runJavaScript(
      "window.scrollBy({top: 400, behavior: 'smooth'})");

  Future<void> _scrollUp() => _controller.runJavaScript(
      "window.scrollBy({top: -400, behavior: 'smooth'})");

  Future<void> _scrollToTop() => _controller.runJavaScript(
      "window.scrollTo({top: 0, behavior: 'smooth'})");

  Future<void> _scrollToBottom() => _controller.runJavaScript(
      "window.scrollTo({top: document.body.scrollHeight, behavior: 'smooth'})");

  Future<void> _handleScrollDirection(String direction) async {
    final dir = direction.toLowerCase();
    if (dir.contains("up") || dir.contains("top")) {
      if (dir.contains("top")) await _scrollToTop();
      else await _scrollUp();
    } else {
      if (dir.contains("bottom")) await _scrollToBottom();
      else await _scrollDown();
    }
  }

  /// Get a snapshot of visible text content from the page for AI context
  Future<String> _getPageContentText() async {
    try {
      final result = await _controller.runJavaScriptReturningResult('''
        (function() {
          const items = [];
          // Grab video titles on YouTube
          const titles = document.querySelectorAll('h3, [class*="title"], [class*="video-title"], ytm-compact-video-renderer h4');
          titles.forEach(t => { if (t.innerText) items.push(t.innerText.trim()); });
          // Fallback: grab all links text
          if (items.length === 0) {
            document.querySelectorAll('a').forEach(a => { if (a.innerText && a.innerText.length < 80) items.push(a.innerText.trim()); });
          }
          return JSON.stringify(items.slice(0, 20));
        })()
      ''');
      return result.toString().replaceAll('"', '');
    } catch (e) {
      return '';
    }
  }

  /// Unified click handler — handles both text search and ordinal (first/second/etc.)
  Future<void> _clickElement(String target) async {
    final lower = target.toLowerCase().trim();

    // Ordinal detection
    final ordinals = {'first': 1, '1st': 1, 'second': 2, '2nd': 2, 'third': 3, '3rd': 3, 'fourth': 4, 'last': -1};
    int? ordinalIndex;
    for (final entry in ordinals.entries) {
      if (lower.contains(entry.key)) {
        ordinalIndex = entry.value;
        break;
      }
    }

    if (ordinalIndex != null) {
      await _clickNthElement(ordinalIndex);
    } else {
      await _clickElementByText(lower);
    }
  }

  /// Click the Nth video/link element on the page (ordinal)
  Future<void> _clickNthElement(int n) async {
    final script = '''
      (function() {
        // Priority: YouTube video links, then any links
        let candidates = Array.from(document.querySelectorAll(
          'ytm-compact-video-renderer a, .large-media-item a, [class*="video"] a, a[href*="watch"], a[href*="shorts"]'
        ));
        if (candidates.length === 0) {
          candidates = Array.from(document.querySelectorAll('a[href], button'));
        }
        // Remove duplicates by href
        const seen = new Set();
        candidates = candidates.filter(el => {
          const key = el.href || el.innerText;
          if (seen.has(key)) return false;
          seen.add(key);
          return true;
        });
        const index = ${n == -1 ? 'candidates.length - 1' : (n - 1).toString()};
        const el = candidates[index];
        if (el) {
          el.scrollIntoView({behavior: 'smooth', block: 'center'});
          setTimeout(() => el.click(), 400);
          return true;
        }
        return false;
      })();
    ''';
    await _controller.runJavaScript(script);
  }

  /// Click element by matching visible text, then walk up to nearest clickable parent
  Future<void> _clickElementByText(String text) async {
    final cleanText = text.toLowerCase().replaceAll("'", "\\'").replaceAll('"', '\\"');
    final script = '''
      (function() {
        const searchText = '$cleanText';
        const all = Array.from(document.querySelectorAll('*'));
        let bestEl = null;
        let bestLen = Infinity;

        for (const el of all) {
          if ('SCRIPT,STYLE,NOSCRIPT,HEAD'.includes(el.tagName)) continue;
          const t = (el.innerText || el.textContent || '').toLowerCase().trim();
          if (t.includes(searchText) && t.length < bestLen) {
            bestLen = t.length;
            bestEl = el;
          }
        }

        if (!bestEl) return false;

        // Walk UP to find the nearest clickable parent
        let clickTarget = bestEl;
        for (let i = 0; i < 8; i++) {
          const tag = clickTarget.tagName;
          const role = clickTarget.getAttribute('role');
          if (tag === 'A' || tag === 'BUTTON' || role === 'button' || role === 'link') break;
          if (!clickTarget.parentElement) break;
          clickTarget = clickTarget.parentElement;
        }

        clickTarget.scrollIntoView({behavior: 'smooth', block: 'center'});
        setTimeout(() => clickTarget.click(), 400);
        return true;
      })();
    ''';
    await _controller.runJavaScript(script);
  }

  @override
  void dispose() {
    if (activeBrowserNavigate == _navigate) activeBrowserNavigate = null;
    if (activeBrowserClick == _clickElement) activeBrowserClick = null;
    if (activeBrowserScroll == _handleScrollDirection) activeBrowserScroll = null;
    if (activeBrowserGetContent == _getPageContentText) activeBrowserGetContent = null;
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showQuickAccess = _activeTab.url.isEmpty || _activeTab.url == 'about:blank';
    final isLoading = _activeTab.isLoading;
    final canGoBack = _activeTab.canGoBack;
    final canGoForward = _activeTab.canGoForward;
    final title = _activeTab.title;

    return Scaffold(
      backgroundColor: UbiColors.bgPrimary,
      body: SafeArea(
        child: Column(
          children: [
            _buildTabBar(),
            _buildBrowserBar(isLoading, canGoBack, canGoForward, title),
            if (isLoading && !showQuickAccess)
              LinearProgressIndicator(color: UbiColors.accentPrimary, backgroundColor: Colors.transparent, minHeight: 2),
            if (showQuickAccess) _buildQuickAccess(),
            if (!showQuickAccess)
              Expanded(
                child: Stack(
                  children: [
                    // All tab webviews stacked; only active is visible
                    for (int i = 0; i < _tabs.length; i++)
                      Offstage(
                        offstage: i != _activeTabIndex,
                        child: WebViewWidget(controller: _tabs[i].controller),
                      ),
                    Positioned(right: 16, bottom: 16, child: _buildScrollControls()),
                  ],
                ).animate().fadeIn(duration: 200.ms),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      height: 38,
      color: const Color(0xFF0D0D14),
      child: Row(
        children: [
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _tabs.length,
              itemBuilder: (_, i) {
                final tab = _tabs[i];
                final isActive = i == _activeTabIndex;
                return GestureDetector(
                  onTap: () => _switchTab(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(top: 4, left: 4, right: 2),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    constraints: const BoxConstraints(maxWidth: 140, minWidth: 80),
                    decoration: BoxDecoration(
                      color: isActive ? UbiColors.bgSecondary : Colors.transparent,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                      border: isActive ? Border.all(color: UbiColors.accentPrimary.withValues(alpha: 0.4), width: 1) : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Expanded(
                          child: Text(
                            tab.title,
                            style: GoogleFonts.outfit(
                              color: isActive ? Colors.white : Colors.white38,
                              fontSize: 11,
                              fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _closeTab(i),
                          child: Icon(Icons.close, size: 12, color: isActive ? Colors.white54 : Colors.white24),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // New Tab Button
          IconButton(
            icon: const Icon(Icons.add, size: 18, color: Colors.white54),
            onPressed: () => _addTab(),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
        ],
      ),
    );
  }

  Widget _buildBrowserBar(bool isLoading, bool canGoBack, bool canGoForward, String title) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      decoration: BoxDecoration(
        color: UbiColors.bgSecondary,
        border: Border(bottom: BorderSide(color: UbiColors.borderSubtle)),
      ),
      child: Column(
        children: [
          // Title row
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios, size: 18),
                color: Colors.white70,
                onPressed: () => Navigator.pop(context),
              ),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.outfit(
                      color: Colors.white70, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Summarize button
              IconButton(
                icon: const Icon(Icons.auto_awesome, size: 18),
                color: Colors.purpleAccent,
                tooltip: 'AI Summarize',
                onPressed: () async {
                  final text = await _extractPageText();
                  if (text.isNotEmpty && context.mounted) {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: UbiColors.bgSecondary,
                      shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                      builder: (_) => _PageTextExtractSheet(text: text),
                    );
                  }
                },
              ),
            ],
          ),
          // URL Bar
          Row(
            children: [
              // Back / Forward
              IconButton(
                icon: const Icon(Icons.arrow_back, size: 18),
                color: canGoBack ? Colors.white : Colors.white24,
                onPressed: canGoBack ? () => _controller.goBack() : null,
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward, size: 18),
                color: canGoForward ? Colors.white : Colors.white24,
                onPressed: canGoForward ? () => _controller.goForward() : null,
              ),
              // URL TextField
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isUrlBarFocused = true),
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: UbiColors.bgGlass,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: _isUrlBarFocused
                              ? UbiColors.accentPrimary
                              : UbiColors.borderSubtle),
                    ),
                    child: TextField(
                      controller: _urlController,
                      style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
                      textInputAction: TextInputAction.go,
                      onTap: () {
                        setState(() => _isUrlBarFocused = true);
                    _urlController.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: _urlController.text.length);
                      },
                      onSubmitted: _navigate,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Search or enter URL',
                        hintStyle: GoogleFonts.outfit(color: Colors.white38, fontSize: 13),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        prefixIcon: Icon(
                          Icons.search,
                          size: 16,
                          color: isLoading ? Colors.purpleAccent : Colors.white38,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Reload
              IconButton(
                icon: Icon(isLoading ? Icons.close : Icons.refresh, size: 18),
                color: Colors.white54,
                onPressed: isLoading
                    ? () => _controller.loadRequest(Uri.parse('about:blank'))
                    : () => _controller.reload(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAccess() {
    return Expanded(
      child: Container(
        color: UbiColors.bgPrimary,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('QUICK ACCESS',
                  style: GoogleFonts.outfit(
                      color: Colors.white38,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2)),
              const SizedBox(height: 16),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.9,
                children: _quickSites.asMap().entries.map((entry) {
                  final site = entry.value;
                  return GestureDetector(
                    onTap: () => _navigate(site.url),
                    child: Container(
                      decoration: BoxDecoration(
                        color: UbiColors.bgGlass,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: site.color.withValues(alpha: 0.2)),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: site.color.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(site.icon, color: site.color, size: 24),
                          ),
                          const SizedBox(height: 8),
                          Text(site.name,
                              style: GoogleFonts.outfit(
                                  color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(delay: (entry.key * 80).ms, duration: 400.ms)
                      .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1));
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScrollControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ScrollButton(icon: Icons.keyboard_double_arrow_up, onTap: _scrollToTop),
        const SizedBox(height: 6),
        _ScrollButton(icon: Icons.keyboard_arrow_up, onTap: _scrollUp),
        const SizedBox(height: 6),
        _ScrollButton(icon: Icons.keyboard_arrow_down, onTap: _scrollDown),
        const SizedBox(height: 6),
        _ScrollButton(icon: Icons.keyboard_double_arrow_down, onTap: _scrollToBottom),
      ],
    );
  }
}

// ── Scroll Button ─────────────────────────────────────────────────────────────
class _ScrollButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ScrollButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.black54,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white12),
        ),
        child: Icon(icon, color: Colors.white70, size: 16),
      ),
    );
  }
}

// ── AI Page Text Sheet ────────────────────────────────────────────────────────
class _PageTextExtractSheet extends StatelessWidget {
  final String text;
  const _PageTextExtractSheet({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Colors.purpleAccent, size: 20),
              const SizedBox(width: 8),
              Text('Page Content Extracted',
                  style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          Text('Say "Summarize this page" to UBI to get an AI summary.',
              style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 16),
          Container(
            height: 200,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SingleChildScrollView(
              child: Text(text,
                  style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12)),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
