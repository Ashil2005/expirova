import 'package:flutter/material.dart';

/// Collects a friendly station name and backend endpoint before a pairing action is persisted.
class StationPairDialog extends StatefulWidget {
  /// Creates the station pairing dialog.
  const StationPairDialog({super.key});

  /// Opens the dialog and returns the validated name and endpoint when pairing is confirmed.
  static Future<(String, Uri)?> show(BuildContext context) {
    return showDialog<(String, Uri)>(
      context: context,
      builder: (BuildContext context) => const StationPairDialog(),
    );
  }

  @override
  State<StationPairDialog> createState() => _StationPairDialogState();
}

class _StationPairDialogState extends State<StationPairDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _endpointController = TextEditingController(
    text: 'http://10.0.2.2:8000',
  );

  @override
  void dispose() {
    _nameController.dispose();
    _endpointController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pair scan station'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Station name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _endpointController,
            decoration: const InputDecoration(labelText: 'Backend endpoint'),
            keyboardType: TextInputType.url,
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Pair')),
      ],
    );
  }

  void _submit() {
    final Uri? endpoint = Uri.tryParse(_endpointController.text.trim());
    final String name = _nameController.text.trim();
    if (endpoint == null ||
        !endpoint.hasScheme ||
        endpoint.host.isEmpty ||
        name.isEmpty) {
      return;
    }
    Navigator.of(context).pop((name, endpoint));
  }
}
