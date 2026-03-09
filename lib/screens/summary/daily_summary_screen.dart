import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:reclaim/constants/app_theme.dart';
import 'package:reclaim/models/daily_summary_model.dart';
import 'package:reclaim/services/summary_service.dart';

class DailySummaryScreen extends StatelessWidget {
  const DailySummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final summaryService = context.read<SummaryService>();
    final days = summaryService.getLastNDays(7);

    return Scaffold(
      appBar: AppBar(title: const Text('Daily Summary')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Today's detailed summary
          _buildDetailedCard(context, days[0], isToday: true),
          const SizedBox(height: 24),

          // Past days
          Text('PAST 7 DAYS',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                  color: AppTheme.secondaryColor)),
          const SizedBox(height: 12),
          ...days.skip(1).map(
                (day) => _buildDayRow(context, day),
              ),
          const SizedBox(height: 32),

          // Philosophy reminder
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'No judgment. No scores.\nJust a mirror of your days.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 13, fontStyle: FontStyle.italic, height: 1.6),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildDetailedCard(BuildContext context, DailySummaryModel summary,
      {bool isToday = false}) {
    final dateLabel = isToday ? 'Today' : _formatDate(summary.date);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: isToday
            ? Border.all(color: AppTheme.accentColor.withOpacity(0.2))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(dateLabel,
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(color: isToday ? AppTheme.accentColor : null)),
          const SizedBox(height: 20),
          if (summary.totalInterruptions == 0)
            Text(
              isToday ? 'No interruptions yet today.' : 'No data for this day.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else ...[
            _buildStatRow(context, Icons.notifications_outlined,
                'Interruptions', '${summary.totalInterruptions}'),
            const SizedBox(height: 12),
            _buildStatRow(context, Icons.task_alt_outlined, 'Tasks chosen',
                '${summary.tasksChosen}'),
            const SizedBox(height: 12),
            _buildStatRow(context, Icons.check_circle_outline,
                'Tasks completed', '${summary.tasksCompleted}',
                highlight: true),
            const SizedBox(height: 12),
            _buildStatRow(context, Icons.cancel_outlined, 'Didn\'t do it',
                '${summary.tasksSkipped}'),
            const SizedBox(height: 12),
            _buildStatRow(
                context, Icons.snooze, 'Snoozed', '${summary.snoozeCount}'),
            const SizedBox(height: 12),
            _buildStatRow(context, Icons.pause_circle_outline,
                'Intentional use', '${summary.intentionalUseCount}'),
          ],
        ],
      ),
    );
  }

  Widget _buildStatRow(
      BuildContext context, IconData icon, String label, String value,
      {bool highlight = false}) {
    return Row(
      children: [
        Icon(icon,
            size: 18,
            color: highlight ? AppTheme.accentColor : AppTheme.secondaryColor),
        const SizedBox(width: 12),
        Text(label,
            style:
                Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13)),
        const Spacer(),
        Text(value,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color:
                    highlight ? AppTheme.accentColor : AppTheme.primaryColor)),
      ],
    );
  }

  Widget _buildDayRow(BuildContext context, DailySummaryModel summary) {
    final dateLabel = _formatDate(summary.date);
    final hasData = summary.totalInterruptions > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(dateLabel,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontSize: 13)),
          ),
          if (!hasData)
            Text('—',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontSize: 13))
          else ...[
            _buildMiniChip(context, '${summary.totalInterruptions}',
                Icons.notifications_outlined),
            const SizedBox(width: 12),
            _buildMiniChip(context, '${summary.tasksCompleted}',
                Icons.check_circle_outline,
                color: AppTheme.accentColor),
            const SizedBox(width: 12),
            _buildMiniChip(context, '${summary.snoozeCount}', Icons.snooze),
          ],
        ],
      ),
    );
  }

  Widget _buildMiniChip(BuildContext context, String value, IconData icon,
      {Color? color}) {
    final c = color ?? AppTheme.secondaryColor;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: c),
        const SizedBox(width: 4),
        Text(value,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(fontSize: 12, color: c)),
      ],
    );
  }

  String _formatDate(String dateKey) {
    try {
      final parts = dateKey.split('-');
      final date = DateTime(
          int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
      final now = DateTime.now();
      final yesterday = now.subtract(const Duration(days: 1));

      if (date.day == yesterday.day &&
          date.month == yesterday.month &&
          date.year == yesterday.year) {
        return 'Yesterday';
      }

      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ];
      return '${months[date.month - 1]} ${date.day}';
    } catch (e) {
      return dateKey;
    }
  }
}
