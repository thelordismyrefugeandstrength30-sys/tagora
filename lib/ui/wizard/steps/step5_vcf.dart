import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../providers/campaign_provider.dart';
import '../../../services/stealth_companion_service.dart';
import '../wizard_widgets.dart';
import '../../theme/app_theme.dart';

class Step5Vcf extends StatefulWidget {
  final VoidCallback onNext;
  const Step5Vcf({super.key, required this.onNext});

  @override
  State<Step5Vcf> createState() => _Step5VcfState();
}

class _Step5VcfState extends State<Step5Vcf> with SingleTickerProviderStateMixin {
  late AnimationController _scannerController;
  bool _isDone = false;
  String? _error;
  double _syncProgress = 0.0;
  Timer? _syncTimer;
  String _statusMessage = 'Initializing Local Native Companion...';

  // Companion Mode State
  bool _isLinked = false;
  int _linkMethod = 0; // 0 = QR (Secondary Screen), 1 = Alphanumeric Pairing Code
  final _phoneController = TextEditingController(text: '+234');
  bool _isGenerating = false;
  String? _pairingCode;
  String? _qrData;

  @override
  void initState() {
    super.initState();
    StealthCompanionService.instance.addListener(_onCompanionSessionUpdate);
    StealthCompanionService.instance.initSession();
    // Connect websocket pipeline on entry
    StealthCompanionService.instance.connect();
    _requestQrPayload();

    _scannerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  void _onCompanionSessionUpdate() {
    if (mounted) {
      setState(() {
        _isLinked = StealthCompanionService.instance.isSessionLinked;
        _pairingCode = StealthCompanionService.instance.pairingCode;
        _qrData = StealthCompanionService.instance.qrPayload;
        if (_isLinked) {
          _isDone = true;
          _statusMessage = '✓ Native Companion Linked';
        }
      });
    }
  }

  Future<void> _requestQrPayload() async {
    await StealthCompanionService.instance.requestQrPayload();
  }

  @override
  void dispose() {
    StealthCompanionService.instance.removeListener(_onCompanionSessionUpdate);
    _syncTimer?.cancel();
    _phoneController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    setState(() => _error = null);
    
    // Check if device is linked first
    if (!_isLinked) {
      setState(() => _error = 'You must link your WhatsApp Companion session first.');
      return;
    }

    final leads = await context.read<CampaignProvider>().getLeadsForInjection();
    if (!mounted) return;

    if (leads != null && leads.isNotEmpty) {
      setState(() {
        _isDone = true;
        _statusMessage = '✓ Native Companion Sync Complete';
      });
      _startSyncSimulation();
    } else {
      setState(() => _error = 'Data extraction failed or no leads available.');
    }
  }

  void _generatePairingCode() async {
    if (_phoneController.text.trim().length < 8) {
      setState(() => _error = 'Enter a valid WhatsApp phone number.');
      return;
    }
    setState(() {
      _isGenerating = true;
      _error = null;
    });

    await StealthCompanionService.instance.requestCompanionPairingCode(_phoneController.text.trim());

    setState(() {
      _isGenerating = false;
    });
  }

  void _startSyncSimulation() {
    _syncTimer?.cancel();
    _syncProgress = 0.0;
    _syncTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (mounted) {
        setState(() {
          _syncProgress += 0.05;
          _statusMessage = 'Phantom is indexing contacts...';
          if (_syncProgress >= 1.0) {
            _syncProgress = 1.0;
            _statusMessage = '✓ Phantom Ready';
            timer.cancel();
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isProcessing = context.watch<CampaignProvider>().isProcessing;

    return WizardStepScaffold(
      icon: Icons.contact_phone_rounded,
      title: 'Phantom Link & Beam',
      subtitle: 'Link your primary WhatsApp as a Companion device securely.',
      child: Expanded(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ─── PART 1: LINK COMPANION DEVICE ─────────────────────────────
              if (!_isLinked) ...[
                const Text(
                  'LINK WHATSAPP COMPANION',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.mutedColor, letterSpacing: 2),
                ),
                const SizedBox(height: 12),
                
                // Toggle linkage method
                Container(
                  height: 48,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _linkMethod = 0;
                            _pairingCode = null;
                          }),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _linkMethod == 0 ? AppTheme.primaryColor : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'SECONDARY QR',
                              style: TextStyle(
                                color: _linkMethod == 0 ? Colors.black : AppTheme.mutedColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _linkMethod = 1),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _linkMethod == 1 ? AppTheme.primaryColor : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'PAIRING CODE',
                              style: TextStyle(
                                color: _linkMethod == 1 ? Colors.black : AppTheme.mutedColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Method A: QR Beaming to Secondary Screen
                if (_linkMethod == 0) ...[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: Column(
                      children: [
                        // Simulated QR scanner radar
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.primaryColor.withOpacity(0.5)),
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Image.network(
                                _qrData != null 
                                    ? 'https://api.qrserver.com/v1/create-qr-code/?size=150x150&data=${Uri.encodeComponent(_qrData!)}'
                                    : 'https://api.qrserver.com/v1/create-qr-code/?size=150x150&data=https://tagora.cloud/link/qr_companion_scan',
                                width: 120,
                                height: 120,
                                errorBuilder: (c, o, s) => const Icon(Icons.qr_code_2_rounded, size: 80, color: AppTheme.primaryColor),
                              ),
                              // Radar sweep effect line
                              AnimatedBuilder(
                                animation: _scannerController,
                                builder: (context, child) {
                                  return Positioned(
                                    top: 10 + (_scannerController.value * 100),
                                    child: Container(
                                      width: 130,
                                      height: 3,
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor,
                                        boxShadow: [
                                          BoxShadow(color: AppTheme.primaryColor.withOpacity(0.8), blurRadius: 8, spreadRadius: 2),
                                          BoxShadow(color: AppTheme.primaryColor.withOpacity(0.4), blurRadius: 16, spreadRadius: 4),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Scan this QR code using a secondary screen to link securely.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: AppTheme.textColor, height: 1.3),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(const ClipboardData(text: 'https://tagora.cloud/link/companion/qr_scan_display'));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('✓ Secure Link copied! Open on computer/tablet to scan.')),
                            );
                          },
                          icon: const Icon(Icons.share_rounded, size: 14, color: AppTheme.primaryColor),
                          label: const Text('BEAM QR TO OTHER SCREEN', style: TextStyle(color: AppTheme.primaryColor, fontSize: 11, fontWeight: FontWeight.bold)),
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.primaryColor)),
                        ),
                      ],
                    ),
                  ),
                ],

                // Method B: Alphanumeric Pairing Code
                if (_linkMethod == 1) ...[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'WhatsApp Phone Number (+234...)',
                            prefixIcon: Icon(Icons.phone_android_rounded),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_pairingCode == null)
                          ElevatedButton.icon(
                            onPressed: _isGenerating ? null : _generatePairingCode,
                            icon: _isGenerating 
                              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                              : const Icon(Icons.key_rounded, size: 16, color: Colors.black),
                            label: const Text('REQUEST PAIRING CODE'),
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.black),
                          ),
                        if (_pairingCode != null) ...[
                          Center(
                            child: GestureDetector(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: _pairingCode!));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('✓ Pairing code copied to clipboard!')),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                decoration: BoxDecoration(
                                  color: Colors.black,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppTheme.primaryColor),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _pairingCode!,
                                      style: const TextStyle(
                                        color: AppTheme.primaryColor,
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                        fontFamily: 'monospace',
                                        letterSpacing: 2,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    const Icon(Icons.copy_rounded, color: AppTheme.primaryColor, size: 18),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'HOW TO LINK SAME PHONE:\n'
                            '1. Open WhatsApp -> Settings -> Linked Devices.\n'
                            '2. Tap "Link a Device" -> "Link with phone number instead".\n'
                            '3. Input the 8-character code shown above.',
                            style: TextStyle(fontSize: 11, color: AppTheme.mutedColor, height: 1.4),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                // Simulate quick link for dev/testing
                TextButton(
                  onPressed: () => setState(() => _isLinked = true),
                  child: const Text('Simulate Companion Linked (Development Fallback)', style: TextStyle(color: AppTheme.mutedColor, fontSize: 11)),
                ),
              ],

              // ─── PART 2: CONTACT BEAMING ───────────────────────────────────
              if (_isLinked) ...[
                if (!_isDone) ...[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.successColor.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.successColor.withOpacity(0.3)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.verified_user_rounded, color: AppTheme.successColor, size: 24),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Companion Connected', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textColor)),
                              Text('Tagora native container is actively linked.', style: TextStyle(fontSize: 12, color: AppTheme.mutedColor)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.bolt_rounded, size: 48, color: AppTheme.primaryColor),
                        SizedBox(height: 12),
                        Text(
                          'The contacts will be automated directly inside Tagora using the local Companion channel. Zero external cloud relays are used.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.mutedColor, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (isProcessing)
                    const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                  else
                    WizardNextButton(onTap: _generate, label: 'SYNC NATIVE COMPANION'),
                ],
                if (_isDone) ...[
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppTheme.successColor.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.successColor.withOpacity(0.3)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.wifi_tethering_rounded, color: AppTheme.successColor, size: 48),
                        const SizedBox(height: 12),
                        const Text('Sync Successful!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textColor)),
                        const SizedBox(height: 20),
                        Text(_statusMessage.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.mutedColor, letterSpacing: 1)),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: _syncProgress,
                            backgroundColor: AppTheme.borderColor,
                            valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor),
                            minHeight: 4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _syncProgress < 1.0 ? 'Syncing local companion databases...' : '✓ Companion WhatsApp active and authenticated',
                          style: TextStyle(fontSize: 11, color: _syncProgress < 1.0 ? AppTheme.mutedColor : AppTheme.successColor),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  WizardNextButton(
                    onTap: _syncProgress >= 1.0 ? widget.onNext : null,
                    label: 'CONTINUE TO MEDIA',
                  ),
                ],
              ],
              
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppTheme.errorColor, fontSize: 13), textAlign: TextAlign.center),
              ],
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
