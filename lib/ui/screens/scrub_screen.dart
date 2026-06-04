import 'package:flutter/material.dart';
import '../../services/contact_scrub_service.dart';
import '../../services/stealth_companion_service.dart';
import '../theme/app_theme.dart';

/// ─── Contact Scrub Screen ─────────────────────────────────────────────────
/// Full UI for validating leads against WhatsApp via the companion channel.
class ScrubScreen extends StatefulWidget {
  const ScrubScreen({super.key});

  @override
  State<ScrubScreen> createState() => _ScrubScreenState();
}

class _ScrubScreenState extends State<ScrubScreen> {
  final _pasteController = TextEditingController();
  final _listNameController = TextEditingController(text: 'Scrubbed List');
  ScrubReport? _report;
  bool _hasInput = false;

  @override
  void initState() {
    super.initState();
    ContactScrubService.instance.addListener(_onScrubUpdate);
    _pasteController.addListener(() {
      setState(() => _hasInput = _pasteController.text.trim().isNotEmpty);
    });
  }

  @override
  void dispose() {
    ContactScrubService.instance.removeListener(_onScrubUpdate);
    _pasteController.dispose();
    _listNameController.dispose();
    super.dispose();
  }

  void _onScrubUpdate() {
    if (mounted) setState(() {});
  }

  Future<void> _startScrub() async {
    final raw = _pasteController.text.trim();
    if (raw.isEmpty) return;

    final companion = StealthCompanionService.instance;
    if (!companion.isSessionLinked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.errorColor,
          content: Text('⚠️ Link your WhatsApp companion first (Campaign → Step 5).'),
        ),
      );
      return;
    }

    final report = await ContactScrubService.instance.scrubLeads(
      rawInput: raw,
      listName: _listNameController.text.trim(),
    );

    if (mounted) {
      setState(() => _report = report);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.successColor,
          content: Text(
              '✓ Scrub complete — ${report.verified} / ${report.total} contacts are on WhatsApp.'),
        ),
      );
    }
  }

  void _cancelScrub() => ContactScrubService.instance.cancelScrub();

  @override
  Widget build(BuildContext context) {
    final scrub = ContactScrubService.instance;
    final isScrubbing = scrub.isScrubbing;

    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text('Contact Scrub Engine'),
        backgroundColor: AppTheme.bgColor,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Header ──────────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryColor.withValues(alpha: 0.12),
                    AppTheme.cardColor,
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.25)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.cleaning_services_rounded, color: AppTheme.primaryColor, size: 32),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'WhatsApp Number Validator',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textColor,
                              fontSize: 15),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Paste your raw leads and Tagora will check which numbers are active on WhatsApp. Only verified numbers are saved.',
                          style: TextStyle(color: AppTheme.mutedColor, fontSize: 12, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── List Name ────────────────────────────────────────────────────
            TextField(
              controller: _listNameController,
              style: const TextStyle(color: AppTheme.textColor),
              decoration: const InputDecoration(
                labelText: 'List Name',
                prefixIcon: Icon(Icons.label_outline_rounded),
              ),
            ),
            const SizedBox(height: 16),

            // ── Input Box ────────────────────────────────────────────────────
            TextField(
              controller: _pasteController,
              maxLines: 8,
              style: const TextStyle(color: AppTheme.textColor, fontSize: 13),
              decoration: InputDecoration(
                labelText: 'Paste contacts here (CSV, line-separated, or any format)',
                alignLabelWithHint: true,
                prefixIcon: const Icon(Icons.paste_rounded),
                suffixIcon: _hasInput
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, color: AppTheme.mutedColor),
                        onPressed: () {
                          _pasteController.clear();
                          setState(() => _hasInput = false);
                        },
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 20),

            // ── Progress Section ──────────────────────────────────────────────
            if (isScrubbing) ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (scrub.estimatedTimeRemaining > Duration.zero)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Estimated Time Remaining:', style: TextStyle(color: AppTheme.mutedColor, fontSize: 12)),
                            Text(
                              '${scrub.estimatedTimeRemaining.inMinutes}m ${scrub.estimatedTimeRemaining.inSeconds % 60}s',
                              style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    if (scrub.currentScrubbingNumber.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            const SizedBox(
                              width: 12, height: 12,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Checking: ${scrub.currentScrubbingNumber}',
                              style: const TextStyle(color: AppTheme.textColor, fontSize: 13, fontFamily: 'monospace'),
                            ),
                          ],
                        ),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          scrub.statusMessage,
                          style: const TextStyle(
                              color: AppTheme.textColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w500),
                        ),
                        Text(
                          '${scrub.processed} / ${scrub.total}',
                          style: const TextStyle(
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: scrub.progress,
                        backgroundColor: AppTheme.borderColor,
                        valueColor:
                            const AlwaysStoppedAnimation(AppTheme.primaryColor),
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${scrub.verified} verified on WhatsApp',
                          style: const TextStyle(
                              color: AppTheme.primaryColor, fontSize: 13),
                        ),
                        OutlinedButton(
                          onPressed: _cancelScrub,
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.errorColor),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                          ),
                          child: const Text('CANCEL',
                              style: TextStyle(
                                  color: AppTheme.errorColor, fontSize: 11)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Live Scrolling Log
                    if (scrub.results.isNotEmpty)
                      Container(
                        height: 150,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.borderColor),
                        ),
                        child: ListView.builder(
                          reverse: true,
                          itemCount: scrub.results.length,
                          itemBuilder: (context, index) {
                            final item = scrub.results[scrub.results.length - 1 - index];
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              child: Row(
                                children: [
                                  Icon(
                                    item.isOnWhatsApp ? Icons.check_circle_outline : Icons.cancel_outlined,
                                    color: item.isOnWhatsApp ? AppTheme.successColor : AppTheme.errorColor,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    item.phoneNumber,
                                    style: TextStyle(
                                      color: item.isOnWhatsApp ? AppTheme.textColor : AppTheme.mutedColor,
                                      decoration: item.isOnWhatsApp ? TextDecoration.none : TextDecoration.lineThrough,
                                      fontFamily: 'monospace',
                                      fontSize: 12,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    item.isOnWhatsApp ? 'VERIFIED' : 'REJECTED',
                                    style: TextStyle(
                                      color: item.isOnWhatsApp ? AppTheme.successColor : AppTheme.errorColor,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // ── Action Button ────────────────────────────────────────────────
            ElevatedButton.icon(
              onPressed: isScrubbing || !_hasInput ? null : _startScrub,
              icon: isScrubbing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.black, strokeWidth: 2),
                    )
                  : const Icon(Icons.search_rounded),
              label: Text(
                isScrubbing ? 'SCRUBBING...' : 'START SCRUB',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 24),

            // ── Report Card ──────────────────────────────────────────────────
            if (_report != null && !isScrubbing) _buildReportCard(_report!),
          ],
        ),
      ),
    );
  }

  Widget _buildReportCard(ScrubReport report) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.successColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.successColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: AppTheme.successColor, size: 22),
              SizedBox(width: 10),
              Text(
                'SCRUB COMPLETE',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.successColor,
                    letterSpacing: 1.2,
                    fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _reportRow('List Name', report.listName),
          _reportRow('Total Checked', '${report.total} contacts'),
          _reportRow('On WhatsApp', '${report.verified} contacts'),
          _reportRow(
            'Success Rate',
            '${(report.successRate * 100).toStringAsFixed(1)}%',
          ),
          _reportRow(
            'Not on WhatsApp',
            '${report.total - report.verified} contacts (excluded)',
          ),
          const SizedBox(height: 12),
          const Text(
            'Verified contacts have been saved to your CRM and are ready for use in your next campaign.',
            style: TextStyle(color: AppTheme.mutedColor, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _reportRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: AppTheme.mutedColor, fontSize: 13)),
          Text(value,
              style: const TextStyle(
                  color: AppTheme.textColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 13)),
        ],
      ),
    );
  }
}
