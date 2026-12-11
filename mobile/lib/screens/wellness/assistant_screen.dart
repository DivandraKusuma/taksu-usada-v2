import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../state/auth_state.dart';
import '../../widgets/common.dart';
import '../../widgets/conditions_picker.dart';
import '../../widgets/ui.dart';
import '../../widgets/verification.dart';
import '../../widgets/wellness.dart';
import '../konsultasi/practitioners_screen.dart';
import '../user/product_detail_screen.dart';

class _Msg {
  final bool fromUser;
  final String text;
  final J? data;

  _Msg.user(this.text) : fromUser = true, data = null;

  _Msg.bot(this.text, [this.data]) : fromUser = false;
}

/// Asisten Usada: tanya keluhan ringan → rekomendasi katalog yang aman untuk kondisi,
/// atau langsung diarahkan ke praktisi mitra bila asisten ragu / ada tanda bahaya.
class AssistantScreen extends StatefulWidget {
  final String? initialTopic;
  final String? initialMessage;

  const AssistantScreen({super.key, this.initialTopic, this.initialMessage});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _messages = [];
  List<J> _topics = [];
  bool _sending = false;

  /// Kondisi yang disebut di percakapan (mis. "saya sedang hamil"), belum tentu disimpan ke profil.
  final Set<String> _sessionConditions = {};

  List<String> _conditions(AuthState auth) => {...auth.conditions, ..._sessionConditions}.toList();

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    await _loadTopics();
    if (!mounted) return;
    if (widget.initialTopic != null) {
      await _send(topic: widget.initialTopic, label: _topicLabel(widget.initialTopic!));
    } else if (widget.initialMessage != null) {
      await _send(text: widget.initialMessage);
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadTopics() async {
    try {
      final res = await api.get('/wellness/body-map');
      if (mounted) setState(() => _topics = res.obj.objList('topics'));
    } catch (_) {}
  }

  String _topicLabel(String id) {
    for (final t in _topics) {
      if (t.str('id') == id) return t.str('label');
    }
    return id.replaceAll('_', ' ');
  }

  List<Map<String, String>> _history() {
    final out = <Map<String, String>>[];
    for (final m in _messages) {
      if (m.text.trim().isEmpty) continue;
      out.add({'role': m.fromUser ? 'user' : 'assistant', 'text': m.text});
    }
    return out.length > 10 ? out.sublist(out.length - 10) : out;
  }

  Future<void> _send({String? text, String? topic, String? label}) async {
    final message = (text ?? _input.text).trim();
    if (_sending || (message.isEmpty && topic == null)) return;
    final history = _history();
    final shown = label ?? message;
    setState(() {
      _messages.add(_Msg.user(shown));
      _sending = true;
      _input.clear();
    });
    HapticFeedback.selectionClick();
    _toBottom();

    final conditions = _conditions(context.read<AuthState>());
    try {
      final res = await api.post('/assistant/chat', {
        if (message.isNotEmpty) 'message': message,
        if (message.isEmpty && label != null) 'message': label,
        if (topic != null) 'topic': topic,
        'conditions': conditions,
        'history': history,
      });
      final data = res.obj;
      if (!mounted) return;
      setState(() {
        _messages.add(_Msg.bot(data.str('reply'), data));
        _sessionConditions.addAll(data.strList('detected_conditions'));
      });
      final type = data.str('type');
      if (type == 'darurat' || type == 'krisis') HapticFeedback.heavyImpact();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _messages.add(_Msg.bot('Maaf, asisten sedang tidak dapat dihubungi. ${e.message}')));
    } finally {
      if (mounted) setState(() => _sending = false);
      _toBottom();
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 600,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _editConditions() async {
    final auth = context.read<AuthState>();
    final picked = await pickConditions(context, _conditions(auth));
    if (picked == null || !mounted) return;
    try {
      await auth.setConditions(picked);
      setState(_sessionConditions.clear);
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  Future<void> _saveSessionConditions() async {
    final auth = context.read<AuthState>();
    try {
      await auth.setConditions(_conditions(auth));
      if (!mounted) return;
      setState(_sessionConditions.clear);
      showSnack(context, 'Kondisi disimpan. Cek Aman di seluruh aplikasi ikut menyesuaikan.');
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  void _onTopic(J topic) => _send(topic: topic.str('id'), label: topic.str('label'));

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        titleSpacing: 0,
        title: const _AssistantTitle(),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: ConditionsChip(codes: _conditions(auth), onTap: _editConditions),
                ),
                if (_sessionConditions.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  TextButton.icon(
                    onPressed: _saveSessionConditions,
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                    label: const Text('Simpan'),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              children: [
                _Welcome(topics: _topics, onTopic: _onTopic, compact: _messages.isNotEmpty),
                for (final m in _messages)
                  m.fromUser
                      ? _UserBubble(text: m.text)
                      : _BotMessage(
                          message: m,
                          onTopic: _onTopic,
                          onQuick: (q) => _send(text: q),
                        ),
                if (_sending) const _Typing(),
              ],
            ),
          ),
          _Composer(controller: _input, sending: _sending, onSend: () => _send()),
        ],
      ),
    );
  }
}

// ======================= Komponen =======================

class _AssistantTitle extends StatefulWidget {
  const _AssistantTitle();

  @override
  State<_AssistantTitle> createState() => _AssistantTitleState();
}

class _AssistantTitleState extends State<_AssistantTitle> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 42,
          height: 42,
          child: Stack(
            children: [
              Container(
                width: 42,
                height: 42,
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
                child: Image.asset(Img.illRacik, excludeFromSemantics: true),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, __) => Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      color: AppColors.safe,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.safe.withValues(alpha: 0.45 * (1 - _c.value)),
                          blurRadius: 0,
                          spreadRadius: 6 * _c.value,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Asisten Usada', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16.5)),
              Text(
                'Menjawab dari katalog terverifikasi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: T.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Kartu sambutan + kisi keluhan. Saat percakapan berjalan, menyusut menjadi kartu ringkas.
class _Welcome extends StatelessWidget {
  final List<J> topics;
  final void Function(J topic) onTopic;
  final bool compact;

  const _Welcome({required this.topics, required this.onTopic, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BatikBackground(
          borderRadius: BorderRadius.circular(24),
          overlay: 0.62,
          child: Stack(
            children: [
              Positioned(
                right: -18,
                bottom: -24,
                child: LeafSprig(size: 120, color: Colors.white.withValues(alpha: 0.14), angle: 0.3),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset(Img.omSwastyastuPutih, height: 20, excludeFromSemantics: true),
                    const SizedBox(height: 8),
                    Text(
                      compact ? 'Ada keluhan lain?' : 'Apa yang kamu rasakan hari ini?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                        height: 1.15,
                      ),
                    ),
                    if (!compact) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Ceritakan keluhan ringanmu. Saya pilihkan produk yang lolos Cek Dulu dan aman untuk kondisimu.',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.9), height: 1.4, fontSize: 13.5),
                      ),
                      const SizedBox(height: 12),
                      const Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _TrustPill(icon: Icons.verified_outlined, text: 'Hanya katalog terverifikasi'),
                          _TrustPill(icon: Icons.health_and_safety_outlined, text: 'Disaring sesuai kondisimu'),
                          _TrustPill(icon: Icons.support_agent, text: 'Ragu? Dirujuk ke praktisi'),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (topics.isEmpty && !compact)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Row(
              children: [
                Expanded(child: Skeleton(height: 62)),
                SizedBox(width: 10),
                Expanded(child: Skeleton(height: 62)),
              ],
            ),
          )
        else if (!compact) ...[
          const SizedBox(height: 14),
          const Text('Pilih keluhan', style: T.heading),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, c) {
              final w = (c.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (var i = 0; i < topics.length; i++)
                    SizedBox(
                      width: w,
                      child: Reveal(
                        index: i,
                        child: _TopicTile(topic: topics[i], onTap: () => onTopic(topics[i])),
                      ),
                    ),
                ],
              );
            },
          ),
        ] else ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: topics.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => _TopicPill(topic: topics[i], onTap: () => onTopic(topics[i])),
            ),
          ),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

class _TrustPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TrustPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _TopicTile extends StatelessWidget {
  final J topic;
  final VoidCallback onTap;

  const _TopicTile({required this.topic, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      semanticLabel: topic.str('label'),
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(12)),
              child: Icon(topicIcon(topic.str('icon')), color: AppColors.primaryDark, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                topic.str('label'),
                maxLines: 2,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, height: 1.2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopicPill extends StatelessWidget {
  final J topic;
  final VoidCallback onTap;

  const _TopicPill({required this.topic, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      semanticLabel: topic.str('label'),
      borderRadius: BorderRadius.circular(30),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(topicIcon(topic.str('icon')), size: 17, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(topic.str('label'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _UserBubble extends StatelessWidget {
  final String text;

  const _UserBubble({required this.text});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Reveal(
        child: Container(
          margin: const EdgeInsets.only(top: 14, left: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: const BoxDecoration(
            color: AppColors.primaryDark,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(6),
            ),
          ),
          child: Text(text, style: const TextStyle(color: Colors.white, height: 1.4, fontSize: 14.5)),
        ),
      ),
    );
  }
}

class _BotMessage extends StatelessWidget {
  final _Msg message;
  final void Function(J topic) onTopic;
  final void Function(String text) onQuick;

  const _BotMessage({required this.message, required this.onTopic, required this.onQuick});

  @override
  Widget build(BuildContext context) {
    final d = message.data;
    final type = d?.str('type') ?? '';
    final emergency = type == 'darurat' || type == 'krisis';
    final refer = type == 'rujuk';
    final products = d?.objList('products') ?? const <J>[];
    final hidden = d?.objList('hidden_products') ?? const <J>[];
    final practitioner = d?.obj('practitioner') ?? J(null);
    final practitioners = d?.objList('practitioners') ?? const <J>[];
    final topic = d?.obj('topic') ?? J(null);
    final quickTopics = d?.objList('quick_topics') ?? const <J>[];
    final quick = d?.strList('quick_replies') ?? const <String>[];
    final emergencyNumber = d?.str('emergency_number', '119') ?? '119';

    return Reveal(
      child: Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (emergency)
              _AlertCard(
                color: AppColors.danger,
                icon: Icons.emergency,
                title: type == 'krisis' ? 'Kamu tidak sendirian' : 'Perlu pertolongan segera',
                text: message.text,
                action: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.danger,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => openUrl(context, 'tel:$emergencyNumber'),
                  icon: const Icon(Icons.call),
                  label: Text('Telepon $emergencyNumber'),
                ),
              )
            else if (refer)
              _AlertCard(
                color: AppColors.caution,
                icon: Icons.local_hospital_outlined,
                title: 'Periksa ke tenaga kesehatan',
                text: message.text,
              )
            else
              _BotBubble(text: message.text, topic: topic, fromAi: d?.str('source') == 'ai'),
            if (products.isNotEmpty) ...[
              const SizedBox(height: 10),
              const _SectionLabel(icon: Icons.verified, text: 'Dari katalog, sudah disaring untukmu'),
              const SizedBox(height: 8),
              SizedBox(
                height: 236,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: products.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => _RecoCard(product: products[i]),
                ),
              ),
            ],
            if (hidden.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: const Color(0xFFFDECEA), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    const Icon(Icons.visibility_off_outlined, size: 16, color: AppColors.danger),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Disembunyikan karena tidak cocok untuk kondisimu: ${hidden.map((e) => e.str('name')).join(', ')}',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.danger, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (practitioner.boolean('needed') && !emergency) ...[
              const SizedBox(height: 10),
              _ReferralCard(reason: practitioner.str('reason'), practitioners: practitioners),
            ],
            if (quickTopics.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final t in quickTopics) _TopicPill(topic: t, onTap: () => onTopic(t))],
              ),
            ],
            if (quick.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final q in quick)
                    Pressable(
                      semanticLabel: q,
                      borderRadius: BorderRadius.circular(30),
                      onTap: () => onQuick(q),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: AppColors.primary),
                        ),
                        child: Text(
                          q,
                          style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BotBubble extends StatelessWidget {
  final String text;
  final J topic;
  final bool fromAi;

  const _BotBubble({required this.text, required this.topic, required this.fromAi});

  @override
  Widget build(BuildContext context) {
    final selfCare = topic.strList('self_care');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          margin: const EdgeInsets.only(right: 8, top: 2),
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
          child: Image.asset(Img.illRacik, excludeFromSemantics: true),
        ),
        Flexible(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.line),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(6),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (topic.has('id'))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(topicIcon(topic.str('icon')), size: 15, color: AppColors.primary),
                        const SizedBox(width: 5),
                        Text(
                          topic.str('label').toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10.5,
                            letterSpacing: 1,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(text, style: T.body),
                if (selfCare.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Bisa juga dicoba di rumah',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.muted),
                  ),
                  const SizedBox(height: 6),
                  for (final s in selfCare)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.eco_outlined, size: 15, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Expanded(child: Text(s, style: const TextStyle(fontSize: 13.5))),
                        ],
                      ),
                    ),
                ],
                if (topic.str('see_doctor').isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    topic.str('see_doctor'),
                    style: const TextStyle(fontSize: 12, height: 1.35, color: AppColors.muted),
                  ),
                ],
                if (fromAi) ...[
                  const SizedBox(height: 10),
                  const Row(
                    children: [
                      Icon(Icons.shield_outlined, size: 13, color: AppColors.muted),
                      SizedBox(width: 4),
                      Expanded(child: Text('Jawaban AI diperiksa ulang dengan matriks keamanan', style: T.caption)),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AlertCard extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String title;
  final String text;
  final Widget? action;

  const _AlertCard({required this.color, required this.icon, required this.title, required this.text, this.action});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(22), boxShadow: T.shadow(1.5)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.white, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(text, style: const TextStyle(color: Colors.white, height: 1.45, fontSize: 14.5)),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final IconData icon;
  final String text;

  const _SectionLabel({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.primaryDark),
        ),
      ],
    );
  }
}

/// Kartu rekomendasi bergambar dengan status keamanan.
class _RecoCard extends StatelessWidget {
  final J product;

  const _RecoCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final safety = product.obj('safety');
    return SizedBox(
      width: 164,
      child: Pressable(
        semanticLabel: product.str('name'),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProductDetailScreen(slug: product.str('slug', product.str('id')))),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.line),
            boxShadow: T.shadow(0.6),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  NetImage(product.strOrNull('image_url'), width: 164, height: 112),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified, size: 13, color: trustColor(product.dbl('trust_score'))),
                          const SizedBox(width: 3),
                          Text(
                            skor100(product.dbl('trust_score')),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: trustColor(product.dbl('trust_score')),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.str('name'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, height: 1.2),
                    ),
                    const SizedBox(height: 4),
                    Text(rupiah(product.integer('price')), style: T.price.copyWith(fontSize: 14)),
                    const SizedBox(height: 6),
                    SafetyBadge(
                      status: safety.strOrNull('overall'),
                      label: safety.strOrNull('overall_label'),
                      dense: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReferralCard extends StatelessWidget {
  final String reason;
  final List<J> practitioners;

  const _ReferralCard({required this.reason, required this.practitioners});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.sage.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                child: const Icon(Icons.support_agent, color: Colors.white, size: 19),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Lebih tepat ditanyakan ke praktisi',
                  style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.primaryDark, fontSize: 14.5),
                ),
              ),
            ],
          ),
          if (reason.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(reason, style: const TextStyle(fontSize: 13, height: 1.4)),
            ),
          const SizedBox(height: 6),
          for (final p in practitioners)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: PractitionerMiniCard(practitioner: p),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PractitionersScreen())),
              icon: const Icon(Icons.arrow_forward, size: 18),
              iconAlignment: IconAlignment.end,
              label: const Text('Semua praktisi mitra'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Typing extends StatefulWidget {
  const _Typing();

  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
            child: Image.asset(Img.illRacik, excludeFromSemantics: true),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(20),
            ),
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++)
                    Transform.translate(
                      offset: Offset(0, ((_c.value * 3 - i) % 3) < 1 ? -3 : 0),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withValues(alpha: ((_c.value * 3 - i) % 3) < 1 ? 1 : 0.35),
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  const Text('Mencocokkan katalog & keamanan', style: T.caption),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  const _Composer({required this.controller, required this.sending, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(12, 10, 10, 10 + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              maxLength: 500,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: 'Contoh: badan pegal, sedang hamil',
                counterText: '',
                isDense: true,
                filled: true,
                fillColor: AppColors.cream,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 48,
            height: 48,
            child: IconButton.filled(
              tooltip: 'Kirim',
              onPressed: sending ? null : onSend,
              icon: const Icon(Icons.arrow_upward_rounded),
            ),
          ),
        ],
      ),
    );
  }
}
