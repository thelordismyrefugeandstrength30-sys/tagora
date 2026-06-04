import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

class Step6Media extends StatefulWidget {
  final String initialMediaPath;
  final Function(String) onSaved;

  const Step6Media({
    super.key,
    required this.initialMediaPath,
    required this.onSaved,
  });

  @override
  State<Step6Media> createState() => _Step6MediaState();
}

class _Step6MediaState extends State<Step6Media> {
  String _mediaPath = '';

  @override
  void initState() {
    super.initState();
    _mediaPath = widget.initialMediaPath;
  }

  Future<void> _pickMedia() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.media,
    );

    if (result != null && result.files.single.path != null) {
      setState(() {
        _mediaPath = result.files.single.path!;
      });
    }
  }

  void _finish() {
    if (_mediaPath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select media for your campaign.')),
      );
      return;
    }
    widget.onSaved(_mediaPath);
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
            "Select Campaign Media",
            style: Theme.of(context).textTheme.displayMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            "Pick the image or video flyer that will be posted to WhatsApp Status.",
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          OutlinedButton.icon(
            onPressed: _pickMedia,
            icon: const Icon(Icons.image),
            label: Text(_mediaPath.isEmpty ? 'SELECT MEDIA' : 'MEDIA SELECTED'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(
                color: _mediaPath.isEmpty ? Colors.grey : Theme.of(context).primaryColor,
                width: 2,
              ),
            ),
          ),
          if (_mediaPath.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              "Selected: ${_mediaPath.split('/').last}",
              style: TextStyle(color: Theme.of(context).primaryColor),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 48),
          ElevatedButton(
            onPressed: _finish,
            child: const Text('FINISH SETUP'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.secondary,
            ),
          ),
        ],
      ),
    );
  }
}
