import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../models/scan_record.dart';
import '../../services/scan_history_store.dart';
import '../../utils/profile_helpers.dart';
import '../../widgets/ui/skeleton.dart';
import '../../widgets/ui/state_view.dart';

/// Shows all past body scans for the signed-in user (US-036).
///
/// Acceptance Criteria:
///  AC1  After a new scan → new results become current; shown at top.
///  AC2  Earlier scan kept with its date.
///  AC3  Two or more scans → cm change shown between newest and each older one.
///  AC4  Delete a scan → permanent removal with confirmation.
///
/// US-060: theme app bar, shimmer rows on the first load, pull to refresh,
/// the shared empty state, and every label in English and Nepali.
///
/// [email] is the account email, passed from the parent (Profile tab).
class ScanHistoryScreen extends StatefulWidget {
  final String email;

  const ScanHistoryScreen({super.key, required this.email});

  @override
  State<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends State<ScanHistoryScreen> {
  List<ScanRecord> _records = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    ScanHistoryStore.instance.revision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    ScanHistoryStore.instance.revision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final records = await ScanHistoryStore.instance.loadAll(widget.email);
    if (mounted) {
      setState(() {
        _records = records;
        _loading = false;
      });
    }
  }

  // ── Delete (US-036 AC4) ───────────────────────────────────────────────────

  Future<void> _confirmDelete(ScanRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteConfirmDialog(scannedAt: record.scannedAt),
    );
    if (confirmed == true && mounted) {
      await ScanHistoryStore.instance.delete(widget.email, record.id);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.scanHistory)),
      body: _loading
          ? ListView.builder(itemCount: 4, itemBuilder: (_, __) => const Skeleton.listTile())
          : _records.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    child: StateView(icon: Icons.history, title: AppStrings.noScansTitle, message: AppStrings.noScansBody),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _HistoryList(
                    records: _records,
                    onDelete: _confirmDelete,
                  ),
                ),
    );
  }
}

// ── History list ──────────────────────────────────────────────────────────────

class _HistoryList extends StatelessWidget {
  final List<ScanRecord> records;
  final ValueChanged<ScanRecord> onDelete;

  const _HistoryList({required this.records, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    // Built lazily: O(cards on screen), not O(scans).
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(), // pull to refresh even with one scan
      padding: const EdgeInsets.all(16),
      itemCount: records.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final record = records[i];
        final isCurrent = i == 0;
        // Delta vs the current (most-recent) scan (US-036 AC3).
        final delta = i > 0 ? records[0].deltaFrom(record) : null;

        return _ScanCard(
          record: record,
          isCurrent: isCurrent,
          delta: delta,
          onDelete: () => onDelete(record),
        );
      },
    );
  }
}

// ── Scan card ─────────────────────────────────────────────────────────────────

class _ScanCard extends StatelessWidget {
  final ScanRecord record;
  final bool isCurrent;
  final ScanDelta? delta; // null for the most-recent card
  final VoidCallback onDelete;

  const _ScanCard({
    required this.record,
    required this.isCurrent,
    required this.delta,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final m = record.measurements;
    final d = delta;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: isCurrent
            ? Border.all(color: AppColors.blue, width: 2)
            : Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Card header ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isCurrent)
                        Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.blueSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            AppStrings.currentScan,
                            style: TextStyle(
                              color: AppColors.blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      Text(
                        _formatDate(record.scannedAt),
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        _formatTime(record.scannedAt),
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Delete button (US-036 AC4) — hidden for the current scan.
                if (!isCurrent)
                  IconButton(
                    icon: Icon(Icons.delete_outline, color: AppColors.error),
                    tooltip: AppStrings.deleteScan,
                    onPressed: onDelete,
                  ),
              ],
            ),
          ),

          const Divider(height: 20, indent: 16, endIndent: 16),

          // ── Measurement rows ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                _MeasRow(AppStrings.chest, m.chest, d?.chest),
                _MeasRow(AppStrings.waist, m.waist, d?.waist),
                _MeasRow(AppStrings.hip, m.hip, d?.hip),
                _MeasRow(AppStrings.shoulder, m.shoulder, d?.shoulder),
                _MeasRow(AppStrings.inseam, m.inseam, d?.inseam),
                _MeasRow(AppStrings.sleeve, m.sleeve, d?.sleeve),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The app's shared date format, so month names follow the language.
  String _formatDate(DateTime dt) => ProfileHelpers.formatDate(dt);

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$h:$min';
  }
}

// ── Measurement row ───────────────────────────────────────────────────────────

class _MeasRow extends StatelessWidget {
  final String label;
  final double value;
  final double? delta; // signed cm change vs current scan

  const _MeasRow(this.label, this.value, this.delta);

  @override
  Widget build(BuildContext context) {
    final String deltaText;
    final Color deltaColor;
    if (delta == null || delta == 0) {
      deltaText = '';
      deltaColor = AppColors.textSecondary;
    } else {
      deltaText = delta! > 0
          ? '+${delta!.toStringAsFixed(1)} cm'
          : '${delta!.toStringAsFixed(1)} cm';
      deltaColor = delta! > 0 ? AppColors.error : AppColors.success;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Text(
            '${value.toStringAsFixed(1)} cm',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          if (deltaText.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text(
              deltaText,
              style: TextStyle(
                color: deltaColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Delete confirm dialog (US-036 AC4) ────────────────────────────────────────

class _DeleteConfirmDialog extends StatelessWidget {
  final DateTime scannedAt;
  const _DeleteConfirmDialog({required this.scannedAt});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(AppStrings.deleteScanTitle),
      content: Text(AppStrings.deleteScanBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(AppStrings.cancel, style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: AppColors.background,
          ),
          child: Text(AppStrings.delete),
        ),
      ],
    );
  }
}
