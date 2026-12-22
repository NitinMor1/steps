import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/meal_checkin.dart';
import '../services/meal_checkin_repository.dart';
import '../services/notification_service.dart';
import '../services/step_tracker_service.dart';

const _sheetBg = Color(0xFF141E18);
const _cardBg = Color(0xFF0C120E);
const _borderColor = Color(0xFF233329);
const _emerald = Color(0xFF2CE59B);
const _amber = Color(0xFFF5A623);
const _lightText = Color(0xFFF3F6F4);
const _muted = Color(0xFF7D8C83);

Future<void> showTrackingLogsSheet(BuildContext context, WidgetRef ref) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: _sheetBg,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => _TrackingLogsSheetContent(ref: ref),
  );
}

class _TrackingLogsSheetContent extends StatefulWidget {
  final WidgetRef ref;
  const _TrackingLogsSheetContent({required this.ref});

  @override
  State<_TrackingLogsSheetContent> createState() =>
      _TrackingLogsSheetContentState();
}

class _TrackingLogsSheetContentState extends State<_TrackingLogsSheetContent> {
  List<String> _stepLogs = const [];
  List<String> _notifLogs = const [];
  bool _loading = true;
  int _tabIndex = 0; // 0 = Steps, 1 = Notifications & DB

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() => _loading = true);
    final stepLogs = await widget.ref
        .read(stepTrackerProvider.notifier)
        .getNativeStepLogs();
    final notifLogs = await MealCheckinRepository.getLogs();
    if (!mounted) return;
    setState(() {
      _stepLogs = stepLogs;
      _notifLogs = notifLogs;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeLogs = _tabIndex == 0 ? _stepLogs : _notifLogs;
    final stepState = widget.ref.watch(stepTrackerProvider);

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.78,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _borderColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TRACKING LOGS',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Step Sensor & Notification Debug',
                          style: TextStyle(
                            color: _lightText,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: _loadLogs,
                    icon: const Icon(Icons.refresh_rounded, color: _emerald),
                  ),
                  IconButton(
                    tooltip: 'Copy logs',
                    onPressed: () async {
                      final text = activeLogs.join('\n');
                      await Clipboard.setData(ClipboardData(text: text));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Logs copied to clipboard'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_rounded, color: _lightText, size: 20),
                  ),
                  IconButton(
                    tooltip: 'Clear logs',
                    onPressed: () async {
                      if (_tabIndex == 0) {
                        await widget.ref
                            .read(stepTrackerProvider.notifier)
                            .clearNativeStepLogs();
                      } else {
                        await MealCheckinRepository.clearLogs();
                      }
                      await _loadLogs();
                    },
                    icon: const Icon(Icons.delete_outline_rounded, color: _amber, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _borderColor),
                ),
                child: Row(
                  children: [
                    Icon(
                      stepState.isTracking
                          ? Icons.sensors_rounded
                          : Icons.sensors_off_rounded,
                      color: stepState.isTracking ? _emerald : _amber,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Live: ${stepState.todaySteps} steps • Tracking: ${stepState.isTracking ? "ON" : "OFF"}',
                        style: const TextStyle(
                          color: _lightText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () async {
                        await NotificationService().triggerMealReminderNotification(
                          MealSlot.breakfast,
                          delaySeconds: 5,
                        );
                        await _loadLogs();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Test notification scheduled in 5s — minimize or close app to test!',
                              ),
                              duration: Duration(seconds: 4),
                            ),
                          );
                        }
                      },
                      child: const Text(
                        'Test 5s Notif',
                        style: TextStyle(
                          color: _emerald,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _TabChip(
                    label: 'Steps (${_stepLogs.length})',
                    selected: _tabIndex == 0,
                    onTap: () => setState(() => _tabIndex = 0),
                  ),
                  const SizedBox(width: 8),
                  _TabChip(
                    label: 'Notifications & DB (${_notifLogs.length})',
                    selected: _tabIndex == 1,
                    onTap: () => setState(() => _tabIndex = 1),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _borderColor),
                  ),
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(color: _emerald),
                        )
                      : activeLogs.isEmpty
                          ? const Center(
                              child: Text(
                                'No logs recorded yet.\nWalk a few steps or trigger a notification to see live entries.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: _muted, fontSize: 12.5),
                              ),
                            )
                          : ListView.separated(
                              itemCount: activeLogs.length,
                              separatorBuilder: (_, __) => const Divider(
                                color: _borderColor,
                                height: 10,
                              ),
                              itemBuilder: (_, i) => SelectableText(
                                activeLogs[i],
                                style: const TextStyle(
                                  color: _lightText,
                                  fontFamily: 'monospace',
                                  fontSize: 11.5,
                                  height: 1.35,
                                ),
                              ),
                            ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? _emerald.withOpacity(0.16) : _cardBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? _emerald.withOpacity(0.6) : _borderColor,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? _emerald : _muted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
