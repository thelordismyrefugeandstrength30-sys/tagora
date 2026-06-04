import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../../providers/campaign_provider.dart';
import '../../../providers/wallet_provider.dart';
import '../wizard_widgets.dart';
import '../../theme/app_theme.dart';
import '../../screens/credits_dashboard.dart';

class Step3Upload extends StatefulWidget {
  final VoidCallback onNext;
  const Step3Upload({super.key, required this.onNext});

  @override
  State<Step3Upload> createState() => _Step3UploadState();
}

class _Step3UploadState extends State<Step3Upload> {
  String? _fileName;
  final _prefixController = TextEditingController(text: '+234');
  final _pasteController = TextEditingController();
  
  // CRM Saved Lists States
  int? _selectedListId;
  bool _saveAsGlobal = false;
  final _globalListNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final draft = context.read<CampaignProvider>().draftCampaign;
    _fileName = draft?.csvPath?.split('/').last;
    if (draft?.globalPrefix != null) _prefixController.text = draft!.globalPrefix;
  }

  @override
  void dispose() {
    _prefixController.dispose();
    _pasteController.dispose();
    _globalListNameController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );
    
    if (result != null) {
      setState(() {
        _fileName = result.files.single.name;
        _pasteController.clear();
        _selectedListId = null; // Clear saved list selection
      });
      if (mounted) {
        context.read<CampaignProvider>().updateDraftStep3(
          result.files.single.path!,
          _prefixController.text,
        );
      }
    }
  }

  Future<void> _processAndNext() async {
    final wallet = context.read<WalletProvider>();
    final campaignProvider = context.read<CampaignProvider>();
    
    // Inject current plan limits into the provider
    campaignProvider.updateLimits(wallet.maxContacts);
    
    if (_selectedListId != null) {
      // 1. Process from saved list
      final ok = await campaignProvider.loadLeadsFromSavedList(_selectedListId!, _prefixController.text);
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to load selected list.')));
        }
        return;
      }
    } else {
      // 2. Process from manual CSV/Paste upload
      if (_pasteController.text.trim().isNotEmpty) {
        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}/pasted_leads_${DateTime.now().millisecondsSinceEpoch}.csv');
        await file.writeAsString(_pasteController.text);
        await campaignProvider.updateDraftStep3(file.path, _prefixController.text);
      }
      
      await campaignProvider.processLeads();

      // Save as dynamic global list if requested
      if (_saveAsGlobal && _globalListNameController.text.trim().isNotEmpty) {
        await campaignProvider.saveCurrentListAsGlobal(_globalListNameController.text.trim());
      }
    }
    
    bool shouldProceed = true;

    if (campaignProvider.wasTruncated && mounted) {
      shouldProceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.cardColor,
          title: const Text('Limit Exceeded', style: TextStyle(color: Colors.orange)),
          content: Text(
            'Your "${wallet.planType}" plan is limited to ${wallet.maxContacts} contacts. '
            'The list has been truncated. Upgrade to Standard or Professional to import your full database.',
            style: const TextStyle(color: AppTheme.textColor),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('CANCEL & UPGRADE'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('PROCEED (TRUNCATED)', style: TextStyle(color: AppTheme.mutedColor)),
            ),
          ],
        ),
      ) ?? false;
    }

    if (!shouldProceed) return;

    if (!wallet.hasScrubAccess && mounted) {
      final proceedScrub = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.cardColor,
          title: const Text('⚠️ Invalid Leads Warning', style: TextStyle(color: Colors.orange)),
          content: const Text(
            'Sending messages to invalid numbers severely lowers your WhatsApp Trust Score.\n\n'
            'Purchase a Scrub Pass or upgrade to the Professional tier to validate numbers before sending.',
            style: TextStyle(color: AppTheme.textColor),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx, false);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CreditsDashboard()));
              },
              child: const Text('UPGRADE NOW', style: TextStyle(color: AppTheme.primaryColor)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('PROCEED WITHOUT SCRUBBING', style: TextStyle(color: AppTheme.mutedColor)),
            ),
          ],
        ),
      );
      
      if (proceedScrub != true) return;
    }
    
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final campaignProvider = context.watch<CampaignProvider>();
    final savedLists = campaignProvider.savedLists;

    return WizardStepScaffold(
      icon: Icons.upload_file_rounded,
      title: 'Import Leads',
      subtitle: 'Select a saved CRM list or upload a new CSV database.',
      child: Expanded(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _prefixController,
                decoration: const InputDecoration(
                  labelText: 'Global Country Prefix',
                  hintText: 'e.g. +234',
                ),
              ),
              const SizedBox(height: 24),

              // ─── CRM Saved lists Dropdown ──────────────────────────────────
              if (savedLists.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.folder_shared_rounded, color: AppTheme.primaryColor, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'Quick Import from CRM',
                            style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textColor, fontSize: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _selectedListId,
                        dropdownColor: AppTheme.cardColor,
                        style: const TextStyle(color: AppTheme.textColor),
                        decoration: InputDecoration(
                          hintText: 'Select a saved lead database...',
                          hintStyle: const TextStyle(color: AppTheme.mutedColor),
                          filled: true,
                          fillColor: AppTheme.bgColor,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                        items: savedLists.map((list) {
                          return DropdownMenuItem<int>(
                            value: list['id'] as int,
                            child: Text(
                              '${list['name']} (${list['global_prefix']})',
                              style: const TextStyle(fontSize: 14),
                            ),
                          );
                        }).toList(),
                        onChanged: (id) {
                          setState(() {
                            _selectedListId = id;
                            _fileName = null;
                            _pasteController.clear();
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text('OR UPLOAD NEW', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.mutedColor, letterSpacing: 1.5)),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 24),
              ],

              // ─── File Upload Card ──────────────────────────────────────────
              GestureDetector(
                onTap: _pickFile,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _fileName != null ? AppTheme.primaryColor : AppTheme.borderColor,
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.cloud_upload_rounded, 
                        size: 40, 
                        color: _fileName != null ? AppTheme.primaryColor : AppTheme.mutedColor
                      ),
                      const SizedBox(height: 12),
                      if (campaignProvider.isProcessing)
                        const CircularProgressIndicator(color: AppTheme.primaryColor)
                      else ...[
                        Text(_fileName ?? 'Select CSV File',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _fileName != null ? AppTheme.primaryColor : AppTheme.textColor,
                            )),
                        const Text('Only .csv files supported', style: TextStyle(fontSize: 12, color: AppTheme.mutedColor)),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text('OR PASTE LEADS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.mutedColor, letterSpacing: 1.5)),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _pasteController,
                maxLines: 4,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13, color: AppTheme.textColor),
                decoration: const InputDecoration(
                  labelText: 'Manually Paste Leads',
                  hintText: 'Format: Name, Phone (one per line)\nExample:\nJohn Doe, +2348030000000\nJane Doe, +2348050000000\n\nOr just paste plain numbers (one per line).',
                  alignLabelWithHint: true,
                ),
                onChanged: (val) {
                  if (val.trim().isNotEmpty) {
                    setState(() {
                      _fileName = null;
                      _selectedListId = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 20),

              // ─── Save as Global CRM list Checkbox ──────────────────────────
              if (_selectedListId == null && (_fileName != null || _pasteController.text.trim().isNotEmpty)) ...[
                CheckboxListTile(
                  title: const Text('Save inside CRM for future campaigns', style: TextStyle(color: AppTheme.textColor, fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: const Text('Keeps database saved locally under your custom naming.', style: TextStyle(color: AppTheme.mutedColor, fontSize: 11)),
                  activeColor: AppTheme.primaryColor,
                  checkColor: Colors.black,
                  value: _saveAsGlobal,
                  onChanged: (val) => setState(() => _saveAsGlobal = val ?? false),
                ),
                if (_saveAsGlobal) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _globalListNameController,
                    decoration: const InputDecoration(
                      labelText: 'Global List Name',
                      hintText: 'e.g., Q2 Retail Buyers',
                    ),
                  ),
                ],
                const SizedBox(height: 20),
              ],

              // ─── Batched Tagging Warning ──────────────────────────────────
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, color: AppTheme.primaryColor, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Important Campaign Rules & Batching',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textColor),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '• Leads are tagged in batches of 5 contacts per status mention.\n'
                            '• If you upload UNSCRUBBED leads, all will be imported, but ONLY contacts verified on WhatsApp will be tagged and mentioned.\n'
                            '• Non-WhatsApp contacts will be skipped from statuses automatically. Scrub your list to optimize your plan limits!',
                            style: TextStyle(fontSize: 12, color: AppTheme.textColor.withValues(alpha: 0.7), height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              WizardNextButton(
                onTap: ((_fileName != null || _pasteController.text.trim().isNotEmpty || _selectedListId != null) && !campaignProvider.isProcessing) 
                  ? _processAndNext 
                  : null,
                label: 'CONTINUE',
              ),
              const SizedBox(height: 40), // Extra padding at the bottom
            ],
          ),
        ),
      ),
    );
  }
}
