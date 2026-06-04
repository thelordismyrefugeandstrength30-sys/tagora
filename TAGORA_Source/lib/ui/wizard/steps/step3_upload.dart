import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

class Step3Upload extends StatefulWidget {
  final String initialPrefix;
  final String initialCsvPath;
  final Function(String, String) onSaved;

  const Step3Upload({
    super.key,
    required this.initialPrefix,
    required this.initialCsvPath,
    required this.onSaved,
  });

  @override
  State<Step3Upload> createState() => _Step3UploadState();
}

class _Step3UploadState extends State<Step3Upload> {
  late TextEditingController _prefixController;
  String _csvPath = '';

  @override
  void initState() {
    super.initState();
    _prefixController = TextEditingController(text: widget.initialPrefix);
    _csvPath = widget.initialCsvPath;
  }

  @override
  void dispose() {
    _prefixController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result != null && result.files.single.path != null) {
      setState(() {
        _csvPath = result.files.single.path!;
      });
    }
  }

  void _submit() {
    if (_csvPath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a CSV file first.')),
      );
      return;
    }
    widget.onSaved(_prefixController.text.trim(), _csvPath);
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
            "Upload Leads",
            style: Theme.of(context).textTheme.displayMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            "Select a CSV file containing your leads. We'll extract names and phone numbers.",
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          TextField(
            controller: _prefixController,
            decoration: const InputDecoration(
              labelText: 'Global Prefix',
              hintText: 'e.g., +1',
              helperText: 'Appended to numbers missing a country code.',
            ),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 32),
          OutlinedButton.icon(
            onPressed: _pickFile,
            icon: const Icon(Icons.upload_file),
            label: Text(_csvPath.isEmpty ? 'SELECT CSV FILE' : 'CSV SELECTED'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(
                color: _csvPath.isEmpty ? Colors.grey : Theme.of(context).primaryColor,
                width: 2,
              ),
            ),
          ),
          if (_csvPath.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              "Selected: ${_csvPath.split('/').last}",
              style: TextStyle(color: Theme.of(context).primaryColor),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 48),
          ElevatedButton(
            onPressed: _submit,
            child: const Text('NEXT STEP'),
          ),
        ],
      ),
    );
  }
}
