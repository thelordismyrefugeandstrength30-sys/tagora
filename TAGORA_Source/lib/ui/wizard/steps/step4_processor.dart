import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';

class Step4Processor extends StatefulWidget {
  final String csvFilePath;
  final String globalPrefix;
  final VoidCallback onProcessed;

  const Step4Processor({
    super.key,
    required this.csvFilePath,
    required this.globalPrefix,
    required this.onProcessed,
  });

  @override
  State<Step4Processor> createState() => _Step4ProcessorState();
}

class _Step4ProcessorState extends State<Step4Processor> {
  bool _isProcessing = false;
  double _progress = 0.0;
  String _statusMessage = 'Ready to process...';

  // Optimization A: Lazy Loading
  Future<void> _processCsv() async {
    setState(() {
      _isProcessing = true;
      _progress = 0.0;
      _statusMessage = 'Reading file...';
    });

    try {
      final file = File(widget.csvFilePath);
      if (!await file.exists()) {
        throw Exception("File not found");
      }

      // Stream the file instead of reading all into RAM
      final lines = file.openRead()
        .transform(utf8.decoder)
        .transform(const LineSplitter());

      int processedCount = 0;
      List<Map<String, String>> chunk = [];
      
      // In a real implementation we would insert these into the database using chunking
      // For now we will just simulate the lazy loading process
      await for (String line in lines) {
        if (line.trim().isEmpty) continue;
        
        // Simple CSV split (would use csv package for complex cases)
        final parts = line.split(','); 
        if (parts.length >= 2) {
          String name = parts[0].trim();
          String phone = parts[1].trim();

          // Normalization logic
          if (!phone.startsWith('+')) {
            phone = '${widget.globalPrefix}$phone';
          }

          chunk.add({'name': name, 'phone': phone});
        }

        if (chunk.length >= 2000) {
          // Process chunk (e.g. save to DB)
          await Future.delayed(const Duration(milliseconds: 100)); // Simulate DB insert
          processedCount += chunk.length;
          chunk.clear();
          
          setState(() {
            _statusMessage = 'Processed $processedCount leads...';
            // We can't know total lines efficiently without reading first, 
            // so we might fake progress or show indeterminate
          });
        }
      }

      // Process remaining
      if (chunk.isNotEmpty) {
        processedCount += chunk.length;
        chunk.clear();
      }

      setState(() {
        _progress = 1.0;
        _statusMessage = 'Finished processing $processedCount leads!';
      });

      await Future.delayed(const Duration(seconds: 1));
      widget.onProcessed();

    } catch (e) {
      setState(() {
        _statusMessage = 'Error: $e';
        _isProcessing = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    // Auto start processing
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _processCsv();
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
            "Processing Leads",
            style: Theme.of(context).textTheme.displayMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          if (_isProcessing) ...[
            const CircularProgressIndicator(),
            const SizedBox(height: 24),
          ],
          Text(
            _statusMessage,
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
