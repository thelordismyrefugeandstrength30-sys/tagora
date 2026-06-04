import 'package:flutter/material.dart';

class Step5Vcf extends StatefulWidget {
  final String markerCode;
  final VoidCallback onGenerated;

  const Step5Vcf({
    super.key,
    required this.markerCode,
    required this.onGenerated,
  });

  @override
  State<Step5Vcf> createState() => _Step5VcfState();
}

class _Step5VcfState extends State<Step5Vcf> {
  bool _isGenerating = false;
  bool _isDone = false;
  
  void _generateVcf() async {
    setState(() {
      _isGenerating = true;
    });

    // Simulate VCF generation logic
    // 1. Fetch leads from SQLite
    // 2. Batch into groups of 5
    // 3. Truncate name to 15 chars and append MarkerCode
    // 4. Write to file system using path_provider
    await Future.delayed(const Duration(seconds: 2));

    setState(() {
      _isGenerating = false;
      _isDone = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            "Generate VCF",
            style: Theme.of(context).textTheme.displayMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            "We'll now batch your leads into groups of 5, apply the '${widget.markerCode}' marker, and generate a VCF contact file.",
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          if (!_isDone)
            ElevatedButton.icon(
              onPressed: _isGenerating ? null : _generateVcf,
              icon: _isGenerating 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                  : const Icon(Icons.contact_phone),
              label: Text(_isGenerating ? 'GENERATING...' : 'GENERATE VCF'),
            )
          else ...[
            const Icon(Icons.check_circle, color: Colors.green, size: 64),
            const SizedBox(height: 16),
            const Text(
              "VCF File saved successfully to your device.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: widget.onGenerated,
              child: const Text('NEXT STEP'),
            ),
          ],
        ],
      ),
    );
  }
}
