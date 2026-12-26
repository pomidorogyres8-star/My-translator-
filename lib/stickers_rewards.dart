import 'dart:io';
import 'package:flutter/material.dart';

class DaskayAvatarFilter {
  final String nameRu;
  final String nameEn;
  final Color? tint;
  final Color borderColor;

  const DaskayAvatarFilter({
    required this.nameRu,
    required this.nameEn,
    required this.tint,
    required this.borderColor,
  });
}

const List<DaskayAvatarFilter> daskayAvatarFilters = [
  DaskayAvatarFilter(nameRu: 'Оригинал', nameEn: 'Original', tint: null, borderColor: Color(0xFF94A3B8)),
  DaskayAvatarFilter(nameRu: 'Неон-Фиолет', nameEn: 'Cyber Violet', tint: Color(0xFF8B5CF6), borderColor: Color(0xFFA855F7)),
  DaskayAvatarFilter(nameRu: 'Ледяной Циан', nameEn: 'Ice Cyan', tint: Color(0xFF06B6D4), borderColor: Color(0xFF22D3EE)),
  DaskayAvatarFilter(nameRu: 'Серафим', nameEn: 'Crimson', tint: Color(0xFFEF4444), borderColor: Color(0xFFF87171)),
  DaskayAvatarFilter(nameRu: 'Золотой Нимб', nameEn: 'Gold Halo', tint: Color(0xFFF59E0B), borderColor: Color(0xFFFBBF24)),
  DaskayAvatarFilter(nameRu: 'Изумруд', nameEn: 'Emerald', tint: Color(0xFF10B981), borderColor: Color(0xFF34D399)),
  DaskayAvatarFilter(nameRu: 'Розовый Дым', nameEn: 'Sakura', tint: Color(0xFFEC4899), borderColor: Color(0xFFF472B6)),
  DaskayAvatarFilter(nameRu: 'Полночь', nameEn: 'Midnight', tint: Color(0xFF3B82F6), borderColor: Color(0xFF60A5FA)),
];

// Виджет авторской аватарки Daskay (6 композиций + 8 цветовых стилей + фото из галереи)
class DaskayMascotAvatar extends StatelessWidget {
  final String? filePath;
  final int presetIndex; // 0..3 из avatar_grid.png, 4 = avatar_moon.png, 5 = avatar_dark.png
  final int tintIndex; // 0..7 из daskayAvatarFilters
  final double radius;

  const DaskayMascotAvatar({
    super.key,
    this.filePath,
    this.presetIndex = 4,
    this.tintIndex = 0,
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    final filter = daskayAvatarFilters[tintIndex.clamp(0, daskayAvatarFilters.length - 1)];
    final size = radius * 2;

    Widget content;
    if (filePath != null && File(filePath!).existsSync()) {
      content = Image.file(File(filePath!), width: size, height: size, fit: BoxFit.cover);
    } else if (presetIndex == 4) {
      content = Image.asset(
        'assets/stickers/avatar_moon.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.graphic_eq, color: Colors.white),
      );
    } else if (presetIndex == 5) {
      content = Image.asset(
        'assets/stickers/avatar_dark.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.graphic_eq, color: Colors.white),
      );
    } else {
      final idx = presetIndex.clamp(0, 3);
      final col = idx % 2;
      final row = idx ~/ 2;
      content = FittedBox(
        fit: BoxFit.cover,
        alignment: Alignment(col == 0 ? -1.0 : 1.0, row == 0 ? -1.0 : 1.0),
        child: SizedBox(
          width: size * 2,
          height: size * 2,
          child: Image.asset(
            'assets/stickers/avatar_grid.png',
            fit: BoxFit.fill,
            errorBuilder: (_, __, ___) => const Icon(Icons.graphic_eq, color: Colors.white),
          ),
        ),
      );
    }

    if (filter.tint != null) {
      content = ColorFiltered(
        colorFilter: ColorFilter.mode(filter.tint!.withValues(alpha: 0.45), BlendMode.color),
        child: content,
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF14141D),
        border: Border.all(color: filter.borderColor, width: 2),
        boxShadow: [
          BoxShadow(color: filter.borderColor.withValues(alpha: 0.35), blurRadius: 8),
        ],
      ),
      child: ClipOval(child: content),
    );
  }
}

class DaskayStickerItem {
  final String id;
  final String packId; // 'angel', 'hoodie', 'miku', 'rock'
  final int row;
  final int col;
  final String titleRu;
  final String titleEn;
  final String fallbackEmoji;
  final Color glowColor;
  final bool isPremium;
  final String questRu;
  final String questEn;

  const DaskayStickerItem({
    required this.id,
    required this.packId,
    required this.row,
    required this.col,
    required this.titleRu,
    required this.titleEn,
    required this.fallbackEmoji,
    required this.glowColor,
    this.isPremium = false,
    this.questRu = '',
    this.questEn = '',
  });

  String get encodedExtra => '$packId:$row:$col:$fallbackEmoji';
}

const List<DaskayStickerItem> daskayStickers = [
  // Пак 1: Daskay Angel (pack_angel.png)
  DaskayStickerItem(id: 'ang_0', packId: 'angel', row: 0, col: 0, titleRu: 'Думаю...', titleEn: 'Thinking', fallbackEmoji: '💭', glowColor: Color(0xFF8B5CF6)),
  DaskayStickerItem(id: 'ang_1', packId: 'angel', row: 0, col: 2, titleRu: 'Что?', titleEn: 'What?', fallbackEmoji: '❓', glowColor: Color(0xFF06B6D4)),
  DaskayStickerItem(id: 'ang_2', packId: 'angel', row: 1, col: 1, titleRu: 'Ура!', titleEn: 'Yay!', fallbackEmoji: '🙌', glowColor: Color(0xFFF59E0B)),
  DaskayStickerItem(id: 'ang_3', packId: 'angel', row: 1, col: 2, titleRu: 'Сплю', titleEn: 'Zzz', fallbackEmoji: '😴', glowColor: Color(0xFF6366F1)),
  DaskayStickerItem(id: 'ang_4', packId: 'angel', row: 2, col: 1, titleRu: 'Цыпа', titleEn: 'Chick', fallbackEmoji: '🐥', glowColor: Color(0xFFEC4899)),
  DaskayStickerItem(id: 'ang_5', packId: 'angel', row: 3, col: 1, titleRu: 'Дай пять', titleEn: 'Reach', fallbackEmoji: '✋', glowColor: Color(0xFF10B981)),
  DaskayStickerItem(id: 'ang_6', packId: 'angel', row: 3, col: 2, titleRu: 'Любовь', titleEn: 'Love', fallbackEmoji: '🖤', glowColor: Color(0xFFEC4899)),
  DaskayStickerItem(id: 'ang_7', packId: 'angel', row: 3, col: 3, titleRu: 'Пока..', titleEn: 'Bye..', fallbackEmoji: '📱', glowColor: Color(0xFF8B5CF6)),

  // Пак 2: Cozy Hoodie (pack_hoodie.png)
  DaskayStickerItem(id: 'hoo_0', packId: 'hoodie', row: 0, col: 0, titleRu: 'Привет', titleEn: 'Hi...', fallbackEmoji: '🖤', glowColor: Color(0xFF8B5CF6)),
  DaskayStickerItem(id: 'hoo_1', packId: 'hoodie', row: 0, col: 2, titleRu: 'Хм?', titleEn: 'Hmm?', fallbackEmoji: '❓', glowColor: Color(0xFF6366F1)),
  DaskayStickerItem(id: 'hoo_2', packId: 'hoodie', row: 1, col: 1, titleRu: 'Милота', titleEn: 'Happy', fallbackEmoji: '🥰', glowColor: Color(0xFFEC4899)),
  DaskayStickerItem(id: 'hoo_3', packId: 'hoodie', row: 1, col: 2, titleRu: 'Сон', titleEn: 'Sleep', fallbackEmoji: '💤', glowColor: Color(0xFF64748B)),
  DaskayStickerItem(id: 'hoo_4', packId: 'hoodie', row: 2, col: 1, titleRu: 'Котик', titleEn: 'Kitty', fallbackEmoji: '🐈‍⬛', glowColor: Color(0xFFA855F7)),
  DaskayStickerItem(id: 'hoo_5', packId: 'hoodie', row: 3, col: 1, titleRu: 'Бабл-ти', titleEn: 'Boba', fallbackEmoji: '🧋', glowColor: Color(0xFF06B6D4)),
  DaskayStickerItem(id: 'hoo_6', packId: 'hoodie', row: 3, col: 2, titleRu: 'Смущение', titleEn: 'Blush', fallbackEmoji: '💕', glowColor: Color(0xFFF43F5E)),
  DaskayStickerItem(id: 'hoo_7', packId: 'hoodie', row: 3, col: 3, titleRu: 'Пока..', titleEn: 'Bye..', fallbackEmoji: '👋', glowColor: Color(0xFF10B981)),

  // Пак 3: Cyber Twin-Tails (pack_miku.png)
  DaskayStickerItem(id: 'mik_0', packId: 'miku', row: 0, col: 0, titleRu: 'Супер!', titleEn: 'Yay!', fallbackEmoji: '✨', glowColor: Color(0xFF06B6D4)),
  DaskayStickerItem(id: 'mik_1', packId: 'miku', row: 1, col: 1, titleRu: 'Мир!', titleEn: 'Peace', fallbackEmoji: '✌️', glowColor: Color(0xFF14B8A6)),
  DaskayStickerItem(id: 'mik_2', packId: 'miku', row: 2, col: 1, titleRu: 'Чилл', titleEn: 'Chill', fallbackEmoji: '🧋', glowColor: Color(0xFF0EA5E9)),
  DaskayStickerItem(id: 'mik_3', packId: 'miku', row: 3, col: 0, titleRu: 'Мишка', titleEn: 'Bear', fallbackEmoji: '🧸', glowColor: Color(0xFFEC4899)),
  DaskayStickerItem(id: 'mik_4', packId: 'miku', row: 3, col: 2, titleRu: 'Восторг', titleEn: 'Hype', fallbackEmoji: '🎉', glowColor: Color(0xFF06B6D4)),
  DaskayStickerItem(id: 'mik_5', packId: 'miku', row: 3, col: 3, titleRu: 'Музыка', titleEn: 'Music', fallbackEmoji: '🎵', glowColor: Color(0xFF8B5CF6)),

  // Пак 4: Rock Seraph (pack_rock.png — Квестовый / Премиум)
  DaskayStickerItem(id: 'rck_0', packId: 'rock', row: 0, col: 0, titleRu: 'Рок!', titleEn: 'Rock :>', fallbackEmoji: '🎸', glowColor: Color(0xFFEF4444), isPremium: true, questRu: 'Переведите 15 фраз', questEn: 'Translate 15 phrases'),
  DaskayStickerItem(id: 'rck_1', packId: 'rock', row: 0, col: 2, titleRu: 'Ура!', titleEn: 'Hooray!', fallbackEmoji: '🔥', glowColor: Color(0xFFF59E0B), isPremium: true, questRu: 'Переведите 15 фраз', questEn: 'Translate 15 phrases'),
  DaskayStickerItem(id: 'rck_2', packId: 'rock', row: 2, col: 3, titleRu: 'Тёмный Серафим', titleEn: 'Dark Seraph', fallbackEmoji: '😈', glowColor: Color(0xFFDC2626), isPremium: true, questRu: 'Совершите 1 звонок', questEn: 'Make 1 call'),
  DaskayStickerItem(id: 'rck_3', packId: 'rock', row: 3, col: 1, titleRu: 'Ты!', titleEn: 'You!', fallbackEmoji: '👉', glowColor: Color(0xFFEF4444), isPremium: true, questRu: 'Сохраните 5 фраз', questEn: 'Save 5 phrases'),
  DaskayStickerItem(id: 'rck_4', packId: 'rock', row: 3, col: 2, titleRu: 'Спасибо!', titleEn: 'Thanks!', fallbackEmoji: '🖤', glowColor: Color(0xFFEC4899), isPremium: true, questRu: 'Сохраните 5 фраз', questEn: 'Save 5 phrases'),
  DaskayStickerItem(id: 'rck_5', packId: 'rock', row: 3, col: 3, titleRu: 'Пока!', titleEn: 'Bye!', fallbackEmoji: '👋', glowColor: Color(0xFF8B5CF6), isPremium: true, questRu: 'Сохраните 5 фраз', questEn: 'Save 5 phrases'),
];
class AnimatedDaskaySprite extends StatefulWidget {
  final String packId;
  final int row;
  final int col;
  final String fallbackEmoji;
  final double size;
  final bool animate;

  const AnimatedDaskaySprite({
    super.key,
    required this.packId,
    required this.row,
    required this.col,
    this.fallbackEmoji = '🪽',
    this.size = 84,
    this.animate = true,
  });

  factory AnimatedDaskaySprite.fromExtra(String? extra, {double size = 96}) {
    if (extra != null && extra.contains(':')) {
      final parts = extra.split(':');
      if (parts.length >= 3) {
        return AnimatedDaskaySprite(
          packId: parts[0],
          row: int.tryParse(parts[1]) ?? 0,
          col: int.tryParse(parts[2]) ?? 0,
          fallbackEmoji: parts.length > 3 ? parts[3] : '🪽',
          size: size,
        );
      }
    }
    return AnimatedDaskaySprite(packId: 'angel', row: 0, col: 0, size: size);
  }

  @override
  State<AnimatedDaskaySprite> createState() => _AnimatedDaskaySpriteState();
}

class _AnimatedDaskaySpriteState extends State<AnimatedDaskaySprite> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
    if (widget.animate) _ctrl.repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _assetForPack(String p) {
    switch (p) {
      case 'hoodie':
        return 'assets/stickers/pack_hoodie.png';
      case 'miku':
        return 'assets/stickers/pack_miku.png';
      case 'rock':
        return 'assets/stickers/pack_rock.png';
      default:
        return 'assets/stickers/pack_angel.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    final alignX = -1.0 + (widget.col * (2.0 / 3.0));
    final alignY = -1.0 + (widget.row * (2.0 / 3.0));

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final dy = widget.animate ? (_ctrl.value - 0.5) * 4.0 : 0.0;
        final rot = widget.animate ? (_ctrl.value - 0.5) * 0.05 : 0.0;
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.rotate(angle: rot, child: child),
        );
      },
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: FittedBox(
            fit: BoxFit.cover,
            alignment: Alignment(alignX, alignY),
            child: SizedBox(
              width: widget.size * 4,
              height: widget.size * 4,
              child: Image.asset(
                _assetForPack(widget.packId),
                fit: BoxFit.fill,
                errorBuilder: (_, __, ___) => Center(
                  child: Text(widget.fallbackEmoji, style: TextStyle(fontSize: widget.size * 1.6)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DaskayStickerCard extends StatelessWidget {
  final DaskayStickerItem item;
  final bool unlocked;
  final bool isRu;
  final double size;

  const DaskayStickerCard({
    super.key,
    required this.item,
    this.unlocked = true,
    this.isRu = true,
    this.size = 78,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size + 16,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: unlocked ? const Color(0xFF161822) : Colors.grey.shade800,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: unlocked ? item.glowColor.withValues(alpha: 0.75) : Colors.grey.shade700,
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (unlocked)
            AnimatedDaskaySprite(
              packId: item.packId,
              row: item.row,
              col: item.col,
              fallbackEmoji: item.fallbackEmoji,
              size: size - 18,
              animate: false,
            )
          else
            SizedBox(
              height: size - 18,
              child: const Center(child: Icon(Icons.lock, color: Colors.white54, size: 24)),
            ),
          const SizedBox(height: 2),
          Text(
            isRu ? item.titleRu : item.titleEn,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class RewardsTab extends StatefulWidget {
  final Color topColor;
  final double cornerRadius;
  final int totalMessages;
  final int totalCalls;
  final int totalFavorites;
  final bool isRu;
  final List<String> ownedPacks;
  final Function(String packId) onClaimPack;

  const RewardsTab({
    super.key,
    required this.topColor,
    required this.cornerRadius,
    required this.totalMessages,
    required this.totalCalls,
    required this.totalFavorites,
    required this.isRu,
    required this.ownedPacks,
    required this.onClaimPack,
  });

  @override
  State<RewardsTab> createState() => _RewardsTabState();
}

class _RewardsTabState extends State<RewardsTab> {
  int _subTab = 0;

  bool isStickerUnlocked(DaskayStickerItem item) {
    if (!item.isPremium) return true;
    if (item.id == 'rck_0' || item.id == 'rck_1') return widget.totalMessages >= 15;
    if (item.id == 'rck_2') return widget.totalCalls >= 1;
    return widget.totalFavorites >= 5;
  }

  @override
  Widget build(BuildContext context) {
    final ru = widget.isRu;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, icon: const Icon(Icons.storefront), label: Text(ru ? 'Магазин паков' : 'Sticker Store')),
            ButtonSegment(value: 1, icon: const Icon(Icons.emoji_events), label: Text(ru ? 'Квесты' : 'Quests')),
          ],
          selected: {_subTab},
          onSelectionChanged: (s) => setState(() => _subTab = s.first),
        ),
        const SizedBox(height: 16),
        if (_subTab == 0) ...[
          _packCard('angel', 'Daskay Angel', ru ? 'Крылатый ангел с эмоциями' : 'Winged angel emotions', widget.topColor, ru),
          const SizedBox(height: 12),
          _packCard('hoodie', 'Cozy Black Hoodie', ru ? 'Чиби в худи, котик и бабл-ти' : 'Cozy hoodie, kitty and boba', const Color(0xFF8B5CF6), ru),
          const SizedBox(height: 12),
          _packCard('miku', 'Cyber Twin-Tails', ru ? 'Музыкальный кибер-стиль' : 'Musical cyber twin-tails', const Color(0xFF06B6D4), ru),
          const SizedBox(height: 12),
          _packCard('rock', 'Daskay Rock Seraph', ru ? 'Редкий пак с гитарой (открывается в квестах)' : 'Rare guitar pack (unlock in quests)', const Color(0xFFEF4444), ru),
        ] else ...[
          Text(ru ? 'Квесты Daskay' : 'Daskay Quests', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            ru ? 'Выполняйте задания, чтобы открыть редкие стикеры Rock Seraph!' : 'Complete goals to unlock rare Rock Seraph stickers!',
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 12),
          ...daskayStickers.where((s) => s.isPremium).map((st) {
            final done = isStickerUnlocked(st);
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(widget.cornerRadius)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    DaskayStickerCard(item: st, unlocked: done, isRu: ru, size: 70),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ru ? st.titleRu : st.titleEn, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 4),
                          Text(ru ? st.questRu : st.questEn, style: const TextStyle(fontSize: 13)),
                          const SizedBox(height: 6),
                          Chip(
                            label: Text(
                              done ? (ru ? 'Открыто' : 'Unlocked') : (ru ? 'В процессе' : 'Locked'),
                              style: const TextStyle(color: Colors.white, fontSize: 11),
                            ),
                            backgroundColor: done ? widget.topColor : Colors.grey,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _packCard(String packId, String title, String subtitle, Color accent, bool ru) {
    final owned = widget.ownedPacks.contains(packId);
    final items = daskayStickers.where((s) => s.packId == packId).take(4).toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(widget.cornerRadius),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: owned ? Colors.grey : accent),
              onPressed: owned ? null : () => widget.onClaimPack(packId),
              child: Text(owned ? (ru ? 'Добавлен' : 'Added') : (ru ? 'Взять' : 'Get')),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: items.map((st) => DaskayStickerCard(item: st, unlocked: true, isRu: ru, size: 66)).toList(),
        ),
      ],
    ),
  );
  }
}
