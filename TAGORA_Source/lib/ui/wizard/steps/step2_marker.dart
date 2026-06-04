import 'package:flutter/material.dart';
import '../../../core/database/database_helper.dart';

class Step2Marker extends StatefulWidget {
  final String initialMarker;
  final Function(String) onSaved;

  const Step2Marker({super.key, required this.initialMarker, required this.onSaved});

  @override
  State<Step2Marker> createState() => _Step2MarkerState();
}

class _Step2MarkerState extends State<Step2Marker> {
  late TextEditingController _controller;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialMarker);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _validateAndSave() async {
    final marker = _controller.text.trim();
    if (marker.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a marker code')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final isUnique = await DatabaseHelper.instance.isMarkerCodeUnique(marker);
    setState(() => _isLoading = false);

    if (isUnique) {
      widget.onSaved(marker);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This marker is already used in an active campaign. Try another.')),
        );
      }
    }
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
            "Define a Marker Code",
            style: Theme.of(context).textTheme.displayMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            "This short code will be appended to contact names (e.g., John #SUM26). It helps identify leads.",
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          TextField(
            controller: _controller,
            decoration: const InputDecoration(
              labelText: 'Marker Code',
              hintText: 'e.g., #SUM26',
            ),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 48),
          ElevatedButton(
            onPressed: _isLoading ? null : _validateAndSave,
            child: _isLoading 
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white))
                : const Text('NEXT STEP'),
          ),
        ],
      ),
    );
  }
}
