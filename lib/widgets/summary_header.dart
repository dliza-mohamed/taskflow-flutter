import 'package:material_ui/material_ui.dart';

import '../utils/date_formatter.dart';

/// En-tête personnalisé du « Cockpit Quotidien » affichant :
/// - la salutation selon l'heure (`Bonjour [Nom]`) avec édition du nom
/// - la date du jour
/// - une **grande jauge dédiée uniquement aux tâches du jour**
/// - un **badge compact de progression globale** de tout le projet
class SummaryHeader extends StatelessWidget {
  const SummaryHeader({
    super.key,
    this.userName,
    this.onEditUserName,
    required this.todayCompletedCount,
    required this.todayTotalCount,
    required this.todayCompletionRate,
    required this.globalCompletedCount,
    required this.globalTotalCount,
    required this.globalCompletionRate,
    required this.overdueCount,
  });

  final String? userName;
  final VoidCallback? onEditUserName;
  final int todayCompletedCount;
  final int todayTotalCount;
  final double todayCompletionRate;
  final int globalCompletedCount;
  final int globalTotalCount;
  final double globalCompletionRate;
  final int overdueCount;

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final ColorScheme colors = Theme.of(context).colorScheme;
    final int todayPercent = (todayCompletionRate * 100).round();
    final int globalPercent = (globalCompletionRate * 100).round();
    final String formattedDate = DateFormatter.formatLongDate(now);
    final String capitalizedDate =
        '${formattedDate[0].toUpperCase()}${formattedDate.substring(1)}';
    final String trimmedName = userName?.trim() ?? '';
    final String greeting = trimmedName.isEmpty
        ? DateFormatter.greetingForHour(now.hour)
        : '${DateFormatter.greetingForHour(now.hour)} $trimmedName';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            colors.primary,
            Color.lerp(colors.primary, colors.tertiary, 0.35)!,
          ],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Salutation & badge compact de progression globale
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    InkWell(
                      onTap: onEditUserName,
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                greeting,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            if (onEditUserName != null) ...<Widget>[
                              const SizedBox(width: 6),
                              Icon(
                                Icons.edit_outlined,
                                size: 16,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      capitalizedDate,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Mini-indicateur compact : progression globale
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      'GLOBAL',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '$globalCompletedCount/$globalTotalCount · $globalPercent %',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Grande carte/jauge dédiée uniquement aux tâches du jour
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.today_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        "Progression d'aujourd'hui",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '$todayPercent %',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: todayCompletionRate.clamp(0.0, 1.0),
                    minHeight: 9,
                    backgroundColor: Colors.white.withValues(alpha: 0.22),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        todayTotalCount == 0
                            ? 'Aucune tâche planifiée aujourd’hui'
                            : '$todayCompletedCount/$todayTotalCount terminée${todayCompletedCount > 1 ? 's' : ''} — $todayPercent %',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (overdueCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF8A80).withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$overdueCount en retard',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
