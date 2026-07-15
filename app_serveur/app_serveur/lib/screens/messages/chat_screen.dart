import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Conversation avec un client (maquette « messagerie client »).
class ChatScreen extends StatelessWidget {
  final ChatThread thread;
  const ChatScreen({super.key, required this.thread});

  String get _tableName => 'Table ${thread.tableLabel.replaceFirst('T', '')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // ---- header sombre -----------------------------------------------
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 14, 24, 16),
            decoration: const BoxDecoration(
              color: AppColors.bgDeep,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const Icon(Icons.arrow_back_ios_new, size: 20, color: Colors.white),
                ),
                const SizedBox(width: 12),
                AppImage(thread.avatar ?? '', width: 42, height: 42, radius: 14),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${thread.name} · $_tableName',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(width: 7, height: 7, decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.success)),
                          const SizedBox(width: 5),
                          const Text('En ligne', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.success)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // ---- fil de messages ---------------------------------------------
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFF272E37), borderRadius: BorderRadius.circular(11)),
                    child: const Text("Aujourd'hui", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                  ),
                ),
                const SizedBox(height: 12),
                for (final m in thread.messages) ...[_bubble(m), const SizedBox(height: 12)],
              ],
            ),
          ),
          // ---- réserver une table ------------------------------------------
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.bgDeep,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.brand.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: AppColors.tint(AppColors.brand), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.calendar_today_outlined, size: 19, color: AppColors.brand),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Réserver une table', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                        SizedBox(height: 1),
                        Text('Pour ce client · ce soir', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textWarm)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(14)),
                    child: const Text('Réserver', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
                  ),
                ],
              ),
            ),
          ),
          // ---- réponses rapides --------------------------------------------
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _quickReply("J'arrive 👍"),
                const SizedBox(width: 8),
                _quickReply('2 minutes'),
                const SizedBox(width: 8),
                _quickReply('Addition prête'),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // ---- barre de saisie ---------------------------------------------
          Container(
            padding: EdgeInsets.fromLTRB(18, 12, 18, MediaQuery.of(context).padding.bottom + 14),
            decoration: const BoxDecoration(color: AppColors.surface),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.bg),
                  child: const Icon(Icons.add, size: 20, color: AppColors.textMuted),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(21)),
                    child: const Text('Écrire un message…', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: AppColors.textHint)),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.brand),
                  child: const Icon(Icons.send_rounded, size: 20, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(ChatMessage m) {
    final fromMe = m.fromMe;
    return Align(
      alignment: fromMe ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 270),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: fromMe ? AppColors.brand : AppColors.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(fromMe ? 18 : 5),
              bottomRight: Radius.circular(fromMe ? 5 : 18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                m.text,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.4, color: fromMe ? Colors.white : AppColors.textPrimary),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  m.time,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: fromMe ? Colors.white.withValues(alpha: 0.8) : AppColors.textHint,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickReply(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
      child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
    );
  }
}
