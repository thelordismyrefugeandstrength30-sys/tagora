import 'package:flutter/material.dart';

class Step1Name extends StatefulWidget {
  final String initialName;
  final Function(String) onSaved;

  const Step1Name({super.key, required this.initialName, required this.onSaved});

  @override
  State<Step1Name> createState() => _Step1NameState();
}

class _Step1NameState extends State<Step1Name> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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
            "What should we call this campaign?",
            style: Theme.of(context).textTheme.displayMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          TextField(
            controller: _controller,
            decoration: const InputDecoration(
              labelText: 'Campaign Name',
              hintText: 'e.g., Summer Promo 2026',
            ),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 48),
          ElevatedButton(
            onPressed: () {
              if (_controller.text.trim().isNotEmpty) {
                widget.onSaved(_controller.text.trim());
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a campaign name')),
                );
              }
            },
            child: const Text('NEXT STEP'),
          ),
        ],
      ),
    );
  }
}
