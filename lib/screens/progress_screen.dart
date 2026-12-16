import 'dart:math';
import 'package:flutter/material.dart';
import '../state/app_state.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  static const List<String> _dayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  // Minutes studied on one specific day
  int _minutesOn(DateTime day) {
    return appState.sessions
        .where(
          (s) =>
              s.date.year == day.year &&
              s.date.month == day.month &&
              s.date.day == day.day,
        )
        .fold(0, (sum, s) => sum + s.minutes);
  }

  // Minutes studied per subject
  Map<String, int> _minutesPerSubject() {
    final map = <String, int>{};
    for (final s in appState.sessions) {
      final name = s.subjectName ?? 'No subject';
      map[name] = (map[name] ?? 0) + s.minutes;
    }
    return map;
  }

  String _formatMinutes(int minutes) {
    if (minutes < 60) return '$minutes min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final color = Theme.of(context).colorScheme.primary;

        // ----- Task numbers -----
        final totalTasks = appState.tasks.length;
        final doneTasks = appState.tasks.where((t) => t.isDone).length;
        final overdueTasks = appState.tasks.where((t) => t.isOverdue).length;
        final completion = totalTasks == 0 ? 0.0 : doneTasks / totalTasks;

        // ----- Last 7 days -----
        final now = DateTime.now();
        final last7 = List.generate(7, (i) {
          return DateTime(now.year, now.month, now.day - (6 - i));
        });
        final weekMinutes = last7.map(_minutesOn).toList();
        final maxMinutes = weekMinutes.reduce(max);
        final weekTotal = weekMinutes.fold(0, (a, b) => a + b);

        // ----- Per subject -----
        final perSubject = _minutesPerSubject().entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final totalStudy = appState.totalMinutes;

        return Scaffold(
          appBar: AppBar(title: const Text('Progress')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ----- Summary cards -----
              Row(
                children: [
                  _StatCard(
                    label: 'Done',
                    value: '$doneTasks',
                    icon: Icons.check_circle_outline,
                    color: Colors.green,
                  ),
                  _StatCard(
                    label: 'Pending',
                    value: '${totalTasks - doneTasks}',
                    icon: Icons.pending_actions,
                    color: color,
                  ),
                  _StatCard(
                    label: 'Overdue',
                    value: '$overdueTasks',
                    icon: Icons.warning_amber_rounded,
                    color: Colors.red,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ----- Task completion -----
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Task completion',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${(completion * 100).round()}%',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: completion,
                          minHeight: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        totalTasks == 0
                            ? 'No tasks yet. Add some from the Home tab.'
                            : '$doneTasks of $totalTasks tasks completed',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ----- Last 7 days chart -----
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Last 7 days',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('Total: ${_formatMinutes(weekTotal)}'),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 150,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: List.generate(7, (i) {
                            final minutes = weekMinutes[i];
                            final barHeight = maxMinutes == 0
                                ? 4.0
                                : max(4.0, minutes / maxMinutes * 90);
                            final isToday = i == 6;
                            return Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    minutes == 0 ? '' : '$minutes',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: 22,
                                    height: barHeight,
                                    decoration: BoxDecoration(
                                      color: minutes == 0
                                          ? Colors.grey.shade300
                                          : color,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _dayNames[last7[i].weekday - 1],
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: isToday
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ----- Study time per subject -----
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Study time per subject',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('All time: ${_formatMinutes(totalStudy)}'),
                      const SizedBox(height: 12),
                      if (perSubject.isEmpty)
                        const Text(
                          'No study time recorded yet. Use the Timer tab to start a session.',
                        )
                      else
                        ...perSubject.map((entry) {
                          final share = totalStudy == 0
                              ? 0.0
                              : entry.value / totalStudy;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        entry.key,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(_formatMinutes(entry.value)),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: share,
                                    minHeight: 8,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}
