import 'package:flutter/material.dart';

class LilStickerItem {
  final String id;
  final String title;
  final String badge;
  final Color glowColor;
  final bool isPremium;
  final String questHint;

  const LilStickerItem({
    required this.id,
    required this.title,
    required this.badge,
    required this.glowColor,
    this.isPremium = false,
    this.questHint = '',
  });
}

const List<LilStickerItem> duskydemiseStickers = [
  LilStickerItem(id: 'lil_hi', title: 'Lil Привет', badge: '👼✨', glowColor: Color(0xFF8B5CF6)),
  LilStickerItem(id: 'lil_love', title: 'Lil Сердце', badge: '🖤🪽', glowColor: Color(0xFFEC4899)),
  LilStickerItem(id: 'lil_cool', title: 'Lil Вайб', badge: '😎🪽', glowColor: Color(0xFF06B6D4)),
  LilStickerItem(id: 'lil_sad', title: 'Lil Грусть', badge: '🥺🪽', glowColor: Color(0xFF6366F1)),
  // Премиум-стикеры за выполнение целей
  LilStickerItem(
    id: 'prem_seraph',
    title: 'Тёмный Серафим',
    badge: '👑🪽',
    glowColor: Color(0xFFF59E0B),
    isPremium: true,
    questHint: 'Переведите 20 фраз',
  ),
  LilStickerItem(
    id: 'prem_voice',
    title: 'Голос Бездны',
    badge: '🎙️🔥',
    glowColor: Color(0xFFEF4444),
    isPremium: true,
    questHint: 'Совершите 1 звонок',
  ),
  LilStickerItem(
    id: 'prem_scholar',
    title: 'Хранитель Слов',
    badge: '📖💎',
    glowColor: Color(0xFF10B981),
    isPremium: true,
    questHint: 'Сохраните 5 фраз в словарь',
  ),
];

// Виджет карточки мини-ангела Lil Duskydemise
class LilAngelStickerCard extends StatelessWidget {
  final LilStickerItem item;
  final bool unlocked;
  final double size;

  const LilAngelStickerCard({
    super.key,
    required this.item,
    this.unlocked = true,
    this.size = 76,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: unlocked
              ? [const Color(0xFF1E1B4B), item.glowColor.withValues(alpha: 0.7)]
              : [Colors.grey.shade800, Colors.grey.shade900],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: unlocked ? item.glowColor : Colors.grey.shade700,
          width: 2,
        ),
        boxShadow: unlocked
            ? [BoxShadow(color: item.glowColor.withValues(alpha: 0.4), blurRadius: 8)]
            : [],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(unlocked ? item.badge : '🔒', style: const TextStyle(fontSize: 26)),
              const SizedBox(height: 2),
              Text(
                item.title,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Вкладка достижений и квестов за премиум-стикеры
class RewardsTab extends StatelessWidget {
  final Color topColor;
  final double cornerRadius;
  final int totalMessages;
  final int totalCalls;
  final int totalFavorites;
  final bool isRu;

  const RewardsTab({
    super.key,
    required this.topColor,
    required this.cornerRadius,
    required this.totalMessages,
    required this.totalCalls,
    required this.totalFavorites,
    required this.isRu,
  });

  bool isStickerUnlocked(LilStickerItem item) {
    if (!item.isPremium) return true;
    if (item.id == 'prem_seraph') return totalMessages >= 20;
    if (item.id == 'prem_voice') return totalCalls >= 1;
    if (item.id == 'prem_scholar') return totalFavorites >= 5;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          isRu ? 'Квесты Lil Duskydemise 🏆' : 'Lil Duskydemise Quests 🏆',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          isRu
              ? 'Выполняйте задания, чтобы открыть редкие тёмно-неоновые стикеры!'
              : 'Complete goals to unlock rare dark-neon stickers!',
          style: const TextStyle(color: Colors.grey, fontSize: 13),
        ),
        const SizedBox(height: 16),
        ...duskydemiseStickers.where((s) => s.isPremium).map((st) {
          final done = isStickerUnlocked(st);
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cornerRadius)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  LilAngelStickerCard(item: st, unlocked: done, size: 70),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(st.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 4),
                        Text(st.questHint, style: const TextStyle(fontSize: 13)),
                        const SizedBox(height: 6),
                        Chip(
                          label: Text(
                            done ? (isRu ? 'Открыто ✔' : 'Unlocked ✔') : (isRu ? 'В процессе...' : 'Locked'),
                            style: const TextStyle(color: Colors.white, fontSize: 11),
                          ),
                          backgroundColor: done ? Colors.green : Colors.grey,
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
    );
  }
}
