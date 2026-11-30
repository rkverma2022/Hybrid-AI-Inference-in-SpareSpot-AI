import 'package:flutter/material.dart';

/// ──────────────────────────────────────────────────────────────────────────
/// LearnHybridAiScreen
///
/// A five-section interactive educational screen that explains SpareSpot AI,
/// Hybrid Inference, and DeepTai to customers, shop owners, and contributors.
/// Sections are presented as a vertical scroll of bold full-bleed hero cards,
/// each expandable for deeper detail.  All content is statically in English
/// (the technical depth makes automated translation impractical here).
/// ──────────────────────────────────────────────────────────────────────────

class LearnHybridAiScreen extends StatefulWidget {
  const LearnHybridAiScreen({super.key});

  @override
  State<LearnHybridAiScreen> createState() => _LearnHybridAiScreenState();
}

class _LearnHybridAiScreenState extends State<LearnHybridAiScreen>
    with TickerProviderStateMixin {
  late final AnimationController _heroAnim;
  late final Animation<double> _heroFade;

  // Track which section's detail card is expanded.
  final Set<int> _expanded = {};

  @override
  void initState() {
    super.initState();
    _heroAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _heroFade = CurvedAnimation(parent: _heroAnim, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _heroAnim.dispose();
    super.dispose();
  }

  void _toggle(int index) => setState(() {
    if (_expanded.contains(index)) {
      _expanded.remove(index);
    } else {
      _expanded.add(index);
    }
  });

  // ── Colour palette ────────────────────────────────────────────────────────
  static const _navy = Color(0xFF0D1B2A);
  static const _ink = Color(0xFF1A2940);
  static const _teal = Color(0xFF00BFA6);
  static const _amber = Color(0xFFFFC107);
  static const _indigo = Color(0xFF5C6BC0);
  static const _coral = Color(0xFFFF6B6B);
  static const _cardBg = Color(0xFF152233);

  // ── Section data ──────────────────────────────────────────────────────────
  static const List<_SectionMeta> _sections = [
    _SectionMeta(
      index: 0,
      icon: Icons.explore_outlined,
      accent: _teal,
      tag: 'WHAT IT IS',
      title: 'SpareSpot AI — The Idea',
      subtitle:
          'A motorcycle spare-parts shop, re-imagined with AI that works without internet.',
    ),
    _SectionMeta(
      index: 1,
      icon: Icons.device_hub_outlined,
      accent: _indigo,
      tag: 'WHY HYBRID',
      title: 'Why Hybrid Inference?',
      subtitle:
          'The cheapest model that can answer confidently — that is Hybrid AI.',
    ),
    _SectionMeta(
      index: 2,
      icon: Icons.memory_outlined,
      accent: _amber,
      tag: 'HOW IT WORKS',
      title: 'Hybrid AI Powering SpareSpot',
      subtitle:
          'From your voice query to the exact bin on the shelf — the full pipeline.',
    ),
    _SectionMeta(
      index: 3,
      icon: Icons.rocket_launch_outlined,
      accent: _coral,
      tag: 'FUTURE',
      title: 'Future with DeepTai & Hybrid AI',
      subtitle:
          'Federated RLHF, real Gemma weights, and trustworthy XAI at scale.',
    ),
    _SectionMeta(
      index: 4,
      icon: Icons.tune_outlined,
      accent: _teal,
      tag: 'CUSTOMIZE',
      title: 'On-Device Customization',
      subtitle:
          'Teach the app your shop\'s domain — in Hinglish, photos, or service bundles.',
    ),
  ];

  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? _navy : const Color(0xFFF0F4F8);

    return Scaffold(
      backgroundColor: bg,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(isDark),
          SliverToBoxAdapter(child: _buildHeroBanner(isDark)),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (ctx, i) => _buildSectionCard(_sections[i], isDark),
              childCount: _sections.length,
            ),
          ),
          SliverToBoxAdapter(child: _buildFooter(isDark)),
          const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
        ],
      ),
    );
  }

  // ── App bar ───────────────────────────────────────────────────────────────
  Widget _buildAppBar(bool isDark) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 0,
      backgroundColor: isDark ? _ink : Colors.white,
      foregroundColor: isDark ? Colors.white : _navy,
      elevation: 0,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _teal.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'HYBRID AI',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color.fromARGB(255, 31, 43, 41),
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
    );
  }

  // ── Hero banner ───────────────────────────────────────────────────────────
  Widget _buildHeroBanner(bool isDark) {
    return FadeTransition(
      opacity: _heroFade,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0D3B4F), Color(0xFF0A5C52)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: _teal.withValues(alpha: 0.25),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.psychology_outlined, color: _teal, size: 32),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'SpareSpot AI',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Multimodal Spare Part Locator\nHybrid AI Logic · On-Device · Run Anywhere',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: const [
                _Chip(label: '⚡ 25–65 ms offline', color: _teal),
                _Chip(label: '🌐 Cloud fallback', color: _indigo),
                _Chip(label: '🔒 DeepTai Trust', color: _amber),
                _Chip(label: '🤖 RLHF learning', color: _coral),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Section card ──────────────────────────────────────────────────────────
  Widget _buildSectionCard(_SectionMeta meta, bool isDark) {
    final isOpen = _expanded.contains(meta.index);
    final cardColor = isDark ? _cardBg : Colors.white;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOpen
              ? meta.accent.withValues(alpha: 0.6)
              : Colors.transparent,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _toggle(meta.index),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: meta.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(meta.icon, color: meta.accent, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meta.tag,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: meta.accent,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          meta.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : _navy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          meta.subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white54 : Colors.black54,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isOpen ? Icons.expand_less : Icons.expand_more,
                    color: meta.accent,
                  ),
                ],
              ),
            ),
          ),
          if (isOpen)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: _buildSectionDetail(meta.index, isDark),
            ),
        ],
      ),
    );
  }

  // ── Detail bodies ─────────────────────────────────────────────────────────
  Widget _buildSectionDetail(int index, bool isDark) {
    switch (index) {
      case 0:
        return _Section0Detail(isDark: isDark);
      case 1:
        return _Section1Detail(isDark: isDark);
      case 2:
        return _Section2Detail(isDark: isDark);
      case 3:
        return _Section3Detail(isDark: isDark);
      case 4:
        return _Section4Detail(isDark: isDark);
      default:
        return const SizedBox.shrink();
    }
  }

  // ── Footer ────────────────────────────────────────────────────────────────
  Widget _buildFooter(bool isDark) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? _ink : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _teal.withValues(alpha: 0.3), width: 1),
      ),
      child: Column(
        children: [
          const Icon(Icons.code_outlined, color: _teal, size: 28),
          const SizedBox(height: 8),
          Text(
            'Open Source & Hackathon Ready',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: isDark ? Colors.white : _navy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'SpareSpot AI is built for the #BuildHybridAI Hackathon.\n'
            'The DeepTai packages are MIT-licensed and production-ready.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.5),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _footerBadge('deeptai_edge_adapters', _teal),
              const SizedBox(width: 8),
              _footerBadge('deeptai_trustworthy_ai', _indigo),
            ],
          ),
        ],
      ),
    );
  }

  Widget _footerBadge(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: 0.4)),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
// SECTION 0 — What it is & how it works
// ════════════════════════════════════════════════════════════════════════════
class _Section0Detail extends StatelessWidget {
  const _Section0Detail({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Divider(color: _LearnHybridAiScreenState._teal),
        _Para(
          isDark: isDark,
          text:
              'A motorcycle spare-parts shop may stock 5 000 – 20 000+ SKUs across dozens of steel '
              'shelving racks. Labels get greasy, signal drops in basement stockrooms, and mechanics '
              'do not have time to open apps and type queries. SpareSpot AI solves this.',
        ),
        const SizedBox(height: 14),
        _SectionHeader(text: 'Three ways to find any part', isDark: isDark),
        const SizedBox(height: 8),
        _FlowStep(
          n: '1',
          icon: Icons.mic_outlined,
          color: _LearnHybridAiScreenState._teal,
          title: 'Voice / Text Search',
          body:
              'Speak or type in English, Hindi, Hinglish, Tamil, or German. '
              'DeepTai Intent Classifier (on-device, <65 ms) maps the query to a part '
              'category and embedding. If confidence < 68 %, Cloud Gemini Flash takes over.',
          isDark: isDark,
        ),
        _FlowStep(
          n: '2',
          icon: Icons.camera_alt_outlined,
          color: _LearnHybridAiScreenState._indigo,
          title: 'Photo Identification',
          body:
              'Snap a worn, unlabelled part. Cloud Gemini 1.5 Flash vision identifies it '
              'in ~400–850 ms. Offline fallback uses DeepTai visual embeddings trained on '
              'shop-uploaded images.',
          isDark: isDark,
        ),
        _FlowStep(
          n: '3',
          icon: Icons.qr_code_scanner_outlined,
          color: _LearnHybridAiScreenState._amber,
          title: 'QR / Barcode Scan',
          body:
              'Every rack box can have a QR label. Scanning instantly highlights the box '
              'on the Physical Shop Location Map — no AI needed.',
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        _SectionHeader(text: 'Result', isDark: isDark),
        _Para(
          isDark: isDark,
          text:
              'The app shows the exact rack ➜ shelf ➜ bin, current stock count, retail price, '
              'compatible bike models, and AI-suggested servicing accessories — all from one search.',
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// SECTION 1 — Why Hybrid Inference
// ════════════════════════════════════════════════════════════════════════════
class _Section1Detail extends StatelessWidget {
  const _Section1Detail({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Divider(color: _LearnHybridAiScreenState._indigo),
        _Para(
          isDark: isDark,
          text:
              '"Route the query to the cheapest model that can answer it confidently." '
              'That single principle drives everything in SpareSpot AI.',
        ),
        const SizedBox(height: 14),
        _ComparisonTable(isDark: isDark),
        const SizedBox(height: 14),
        _SectionHeader(text: 'The confidence threshold rule', isDark: isDark),
        _Para(
          isDark: isDark,
          text:
              'Every on-device inference produces a confidence score (0 – 1). If the score '
              'is ≥ 0.68, the answer is served instantly from the device. Below 0.68, the '
              'query is escalated to Cloud Gemini with the original text + extracted context. '
              'The result is merged, cached, and stored for offline reuse.',
        ),
        const SizedBox(height: 10),
        _InfoBox(
          icon: Icons.lightbulb_outline,
          color: _LearnHybridAiScreenState._amber,
          text:
              'No internet? The threshold is ignored and the best on-device answer is returned '
              'with an "Offline mode" badge so the user knows.',
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        _SectionHeader(text: 'Cost breakdown', isDark: isDark),
        _Para(
          isDark: isDark,
          text:
              '~70 % of queries are resolved on-device at \$0 and < 65 ms. '
              'Only the remaining ~30 % (novel queries, photo ID, complex NLP) '
              'reach the cloud — dramatically reducing API spend while keeping quality high.',
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// SECTION 2 — How Hybrid Inference powers the app
// ════════════════════════════════════════════════════════════════════════════
class _Section2Detail extends StatelessWidget {
  const _Section2Detail({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Divider(color: _LearnHybridAiScreenState._amber),
        _SectionHeader(text: 'Full inference pipeline', isDark: isDark),
        const SizedBox(height: 10),
        _PipelineDiagram(isDark: isDark),
        const SizedBox(height: 14),
        _SectionHeader(text: 'DeepTai package stack', isDark: isDark),
        const SizedBox(height: 8),
        _PackageRow(
          name: 'deeptai_edge_adapters',
          tag: 'On-Device',
          color: _LearnHybridAiScreenState._teal,
          components: const [
            'ClassifierHead — Intent & category (SGD)',
            'RegressorHead — Price & stock estimation',
            'ClustererHead — Similar-parts K-Means',
            'RlhfHead — Contextual Bandit policy gradient',
          ],
          isDark: isDark,
        ),
        const SizedBox(height: 8),
        _PackageRow(
          name: 'deeptai_trustworthy_ai',
          tag: 'Guard Layer',
          color: _LearnHybridAiScreenState._indigo,
          components: const [
            'PIISanitizer — scrubs phone/email before cloud',
            'BiasDetector & BiasMitigator',
            'RiskAssessor — blocks dangerous queries',
            'AuditLogger — tamper-evident JSONL log',
            'XAIExplainer — lexical attribution heatmap',
            'TelemetryCollector — latency & cost metrics',
          ],
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        _SectionHeader(text: 'RLHF learning loop', isDark: isDark),
        _Para(
          isDark: isDark,
          text:
              'Every time a mechanic clicks 👍 or 👎 on a servicing suggestion (e.g. "need '
              'brake pads with this engine filter?"), the RlhfHead records a contextual reward '
              'and updates its Bandit policy in < 10 ms on-device. Over time the app learns '
              'your shop\'s actual servicing bundles — no cloud, no retraining pipeline.',
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// SECTION 3 — Future
// ════════════════════════════════════════════════════════════════════════════
class _Section3Detail extends StatelessWidget {
  const _Section3Detail({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Divider(color: _LearnHybridAiScreenState._coral),
        _RoadmapItem(
          icon: Icons.developer_board_outlined,
          color: _LearnHybridAiScreenState._teal,
          title: 'Real Gemma Weights on Android 14+',
          body:
              'MediaPipe GenAI & Android AICore will serve quantised Gemma 4 models '
              'directly on-device. SpareSpot AI\'s HybridAIService is already wired with '
              'a "real model" flag — just swap the stub with the MediaPipe plugin.',
          isDark: isDark,
        ),
        _RoadmapItem(
          icon: Icons.people_outline,
          color: _LearnHybridAiScreenState._indigo,
          title: 'Federated RLHF',
          body:
              'Each shop\'s RlhfHead can contribute anonymised reward gradients to a central '
              'aggregator (federated averaging). The global Bandit policy improves from '
              'thousands of real mechanic decisions — without any raw data leaving the device.',
          isDark: isDark,
        ),
        _RoadmapItem(
          icon: Icons.insights_outlined,
          color: _LearnHybridAiScreenState._amber,
          title: 'SHAP / LIME Attribution',
          body:
              'Replace the current lexical XAI heatmap with proper gradient-based SHAP '
              'feature importance scores. Mechanics will see exactly why the AI recommended '
              'a part — increasing trust and catching model errors early.',
          isDark: isDark,
        ),
        _RoadmapItem(
          icon: Icons.storage_outlined,
          color: _LearnHybridAiScreenState._coral,
          title: 'SQLite Vector Index — 50 000+ SKUs',
          body:
              'Current in-memory K-Means scales to ~1 000 parts. A SQLite + cosine-index '
              'backend (sqlite-vss) will support full-catalogue shops with sub-10 ms recall.',
          isDark: isDark,
        ),
        _RoadmapItem(
          icon: Icons.timeline_outlined,
          color: _LearnHybridAiScreenState._teal,
          title: 'Supply Chain Prediction',
          body:
              'The RegressorHead will forecast reorder dates from seasonal sales patterns, '
              'reducing out-of-stock events and helping shop owners order proactively.',
          isDark: isDark,
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// SECTION 4 — On-Device Customization
// ════════════════════════════════════════════════════════════════════════════
class _Section4Detail extends StatelessWidget {
  const _Section4Detail({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Divider(color: _LearnHybridAiScreenState._teal),
        _Para(
          isDark: isDark,
          text:
              'SpareSpot AI is not a black box. Shop owners and contributors can teach '
              'it new knowledge directly on the device — no server, no pipeline, no ML degree required.',
        ),
        const SizedBox(height: 14),
        _CustomizeRow(
          icon: Icons.record_voice_over_outlined,
          color: _LearnHybridAiScreenState._teal,
          method: 'teachIntent(phrase, intent)',
          title: 'New phrases & Hinglish slang',
          body:
              'Teach the ClassifierHead new trigger phrases in any language. '
              '"Dono brake wire chahiye" → category: Brakes. '
              'SGD update runs in < 100 ms. Persisted to SharedPrefs.',
          isDark: isDark,
        ),
        _CustomizeRow(
          icon: Icons.add_photo_alternate_outlined,
          color: _LearnHybridAiScreenState._indigo,
          method: 'saveVisualSample(image, label)',
          title: 'Photo training samples',
          body:
              'Snap a worn or unlabelled part. Assign a label. The image is stored '
              'locally and used as a few-shot example for the next visual search — '
              'improving on-device identification without cloud re-training.',
          isDark: isDark,
        ),
        _CustomizeRow(
          icon: Icons.thumb_up_outlined,
          color: _LearnHybridAiScreenState._amber,
          method: 'recordRlhfFeedback(src, tgt, reward)',
          title: 'Servicing bundle reinforcement',
          body:
              'Every 👍 / 👎 on a "you may also need" suggestion updates the RlhfHead '
              'Bandit policy. After ~20 feedbacks the recommendations reflect your shop\'s '
              'actual service patterns.',
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        _InfoBox(
          icon: Icons.lock_outline,
          color: _LearnHybridAiScreenState._coral,
          text:
              'All customization data stays on the device. DeepTai\'s PIISanitizer '
              'scrubs any customer info before it touches a network log.',
          isDark: isDark,
        ),
        const SizedBox(height: 14),
        _SectionHeader(text: 'Head architecture at a glance', isDark: isDark),
        const SizedBox(height: 8),
        _HeadTable(isDark: isDark),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// SHARED REUSABLE WIDGETS
// ════════════════════════════════════════════════════════════════════════════

class _SectionMeta {
  final int index;
  final IconData icon;
  final Color accent;
  final String tag;
  final String title;
  final String subtitle;
  const _SectionMeta({
    required this.index,
    required this.icon,
    required this.accent,
    required this.tag,
    required this.title,
    required this.subtitle,
  });
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  const _Chip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withValues(alpha: 0.5)),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
    ),
  );
}

class _Divider extends StatelessWidget {
  final Color color;
  const _Divider({required this.color});

  @override
  Widget build(BuildContext context) => Container(
    height: 3,
    width: 36,
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  final String text;
  final bool isDark;
  const _SectionHeader({required this.text, required this.isDark});

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: isDark ? Colors.white : const Color(0xFF0D1B2A),
    ),
  );
}

class _Para extends StatelessWidget {
  final String text;
  final bool isDark;
  const _Para({required this.text, required this.isDark});

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 13,
      height: 1.6,
      color: isDark ? Colors.white70 : Colors.black87,
    ),
  );
}

class _FlowStep extends StatelessWidget {
  final String n;
  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final bool isDark;
  const _FlowStep({
    required this.n,
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Center(
                  child: Text(
                    n,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Container(
                width: 2,
                height: 40,
                color: color.withValues(alpha: 0.25),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: color, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF0D1B2A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparisonTable extends StatelessWidget {
  final bool isDark;
  const _ComparisonTable({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final border = TableBorder.all(
      color: isDark ? Colors.white12 : Colors.black12,
      borderRadius: BorderRadius.circular(8),
    );
    final hdr = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: _LearnHybridAiScreenState._teal,
    );
    final cell = TextStyle(
      fontSize: 11,
      color: isDark ? Colors.white70 : Colors.black87,
    );

    return Table(
      border: border,
      columnWidths: const {
        0: FlexColumnWidth(2),
        1: FlexColumnWidth(2.2),
        2: FlexColumnWidth(2.2),
      },
      children: [
        TableRow(
          decoration: BoxDecoration(
            color: _LearnHybridAiScreenState._teal.withValues(alpha: 0.1),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          ),
          children: [
            _tc('', hdr),
            _tc('On-Device', hdr),
            _tc('Cloud (Gemini)', hdr),
          ],
        ),
        TableRow(
          children: [
            _tc('Latency', cell),
            _tc('25 – 65 ms', cell),
            _tc('380 – 850 ms', cell),
          ],
        ),
        TableRow(
          children: [
            _tc('Works offline', cell),
            _tc('✅ Yes', cell),
            _tc('❌ No', cell),
          ],
        ),
        TableRow(
          children: [
            _tc('API cost', cell),
            _tc('\$0', cell),
            _tc('Per token', cell),
          ],
        ),
        TableRow(
          children: [
            _tc('Best for', cell),
            _tc('70 % of queries', cell),
            _tc('Photo ID, complex NLP', cell),
          ],
        ),
        TableRow(
          children: [
            _tc('Privacy', cell),
            _tc('100 % local', cell),
            _tc('PII stripped first', cell),
          ],
        ),
      ],
    );
  }

  static Widget _tc(String t, TextStyle s) => Padding(
    padding: const EdgeInsets.all(7),
    child: Text(t, style: s),
  );
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final bool isDark;
  const _InfoBox({
    required this.icon,
    required this.color,
    required this.text,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PipelineDiagram extends StatelessWidget {
  final bool isDark;
  const _PipelineDiagram({required this.isDark});

  static const _steps = [
    ('🎙️', 'Voice / Photo / Text'),
    ('🔒', 'PII Sanitizer'),
    ('⚠️', 'Risk Detector'),
    ('🧠', 'DeepTai Classifier'),
    ('⚡ / 🌐', 'On-Device OR Cloud'),
    ('⚖️', 'Bias Mitigator'),
    ('🔍', 'XAI Explainer'),
    ('📍', 'Rack → Shelf → Bin'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(_steps.length, (i) {
        final (emoji, label) = _steps[i];
        final isLast = i == _steps.length - 1;
        final isHybrid = i == 4;
        return Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Text(
                    emoji,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isHybrid
                          ? _LearnHybridAiScreenState._amber.withValues(
                              alpha: 0.15,
                            )
                          : (isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : Colors.black.withValues(alpha: 0.04)),
                      borderRadius: BorderRadius.circular(8),
                      border: isHybrid
                          ? Border.all(
                              color: _LearnHybridAiScreenState._amber
                                  .withValues(alpha: 0.5),
                            )
                          : null,
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isHybrid
                            ? FontWeight.w700
                            : FontWeight.normal,
                        color: isHybrid
                            ? _LearnHybridAiScreenState._amber
                            : (isDark ? Colors.white70 : Colors.black87),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (!isLast)
              Padding(
                padding: const EdgeInsets.only(left: 17),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 2,
                    height: 10,
                    color: isDark ? Colors.white24 : Colors.black12,
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _PackageRow extends StatelessWidget {
  final String name;
  final String tag;
  final Color color;
  final List<String> components;
  final bool isDark;
  const _PackageRow({
    required this.name,
    required this.tag,
    required this.color,
    required this.components,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              name,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                tag,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...components.map(
          (c) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('• ', style: TextStyle(color: color, fontSize: 12)),
                Expanded(
                  child: Text(
                    c,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _RoadmapItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final bool isDark;
  const _RoadmapItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF0D1B2A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: isDark ? Colors.white60 : Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CustomizeRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String method;
  final String title;
  final String body;
  final bool isDark;
  const _CustomizeRow({
    required this.icon,
    required this.color,
    required this.method,
    required this.title,
    required this.body,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withValues(alpha: 0.25)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF0D1B2A),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isDark ? Colors.black26 : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            method,
            style: TextStyle(
              fontSize: 11,
              fontFamily: 'monospace',
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          body,
          style: TextStyle(
            fontSize: 12,
            height: 1.5,
            color: isDark ? Colors.white60 : Colors.black54,
          ),
        ),
      ],
    ),
  );
}

class _HeadTable extends StatelessWidget {
  final bool isDark;
  const _HeadTable({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final border = TableBorder.all(
      color: isDark ? Colors.white12 : Colors.black12,
      borderRadius: BorderRadius.circular(8),
    );
    final hdr = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: _LearnHybridAiScreenState._teal,
    );
    final cell = TextStyle(
      fontSize: 11,
      color: isDark ? Colors.white70 : Colors.black87,
    );

    return Table(
      border: border,
      columnWidths: const {
        0: FlexColumnWidth(2),
        1: FlexColumnWidth(2),
        2: FlexColumnWidth(2.5),
      },
      children: [
        TableRow(
          decoration: BoxDecoration(
            color: _LearnHybridAiScreenState._teal.withValues(alpha: 0.1),
          ),
          children: [
            _tc('Head', hdr),
            _tc('Algorithm', hdr),
            _tc('Update time', hdr),
          ],
        ),
        TableRow(
          children: [
            _tc('ClassifierHead', cell),
            _tc('Dot-product + SGD', cell),
            _tc('< 100 ms on-device', cell),
          ],
        ),
        TableRow(
          children: [
            _tc('RegressorHead', cell),
            _tc('Ridge regression', cell),
            _tc('< 50 ms on-device', cell),
          ],
        ),
        TableRow(
          children: [
            _tc('ClustererHead', cell),
            _tc('K-Means cosine', cell),
            _tc('Batch, < 200 ms', cell),
          ],
        ),
        TableRow(
          children: [
            _tc('RlhfHead', cell),
            _tc('Contextual Bandit PG', cell),
            _tc('< 10 ms per reward', cell),
          ],
        ),
      ],
    );
  }

  static Widget _tc(String t, TextStyle s) => Padding(
    padding: const EdgeInsets.all(7),
    child: Text(t, style: s),
  );
}
