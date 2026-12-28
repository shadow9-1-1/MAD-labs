import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 1. Local storage
Future<List<String>> loadEntries() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getStringList('entries') ?? [];
}

Future<void> saveEntries(List<String> entries) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList('entries', entries);
}

// 2. CRUD operations
Future<void> createEntry(String text) async {
  final list = await loadEntries();
  await saveEntries([...list, text]);
}

Future<void> updateEntry(int i, String text) async {
  final list = await loadEntries();
  list[i] = text;
  await saveEntries(list);
}

Future<void> deleteEntry(int i) async {
  final list = await loadEntries();
  list.removeAt(i);
  await saveEntries(list);
}

// 3. Backup and restore
Future<String> backupEntries() async {
  final entries = await loadEntries();
  return jsonEncode(entries);
}

Future<void> restoreEntries(String backup) async {
  final list = List<String>.from(jsonDecode(backup));
  await saveEntries(list);
}

// 4. App entry point
void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: JournalScreen(),
    );
  }
}

// 5. UI
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final _controller = TextEditingController();
  List<String> _entries = [];

  @override
  void initState() {
    super.initState();
    _refreshEntries();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refreshEntries() async {
    final entries = await loadEntries();
    if (!mounted) return;
    setState(() {
      _entries = entries;
    });
  }

  Future<void> _handleAdd() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    await createEntry(text);
    _controller.clear();
    await _refreshEntries();
  }

  Future<void> _handleEdit(int index) async {
    final updated = await showDialog<String>(
      context: context,
      builder: (context) => _EditEntryDialog(initialText: _entries[index]),
    );

    if (updated == null || updated.isEmpty) return;
    await updateEntry(index, updated);
    await _refreshEntries();
  }

  Future<void> _handleDelete(int index) async {
    await deleteEntry(index);
    await _refreshEntries();
  }

  Future<void> _handleBackup() async {
    final backup = await backupEntries();
    debugPrint(backup);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Backup: $backup')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Journal'),
        actions: [
          TextButton(
            onPressed: _handleBackup,
            child: const Text('Backup'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      labelText: 'New entry',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _handleAdd(),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _handleAdd,
                  child: const Text('Add'),
                ),
              ],
            ),
          ),
          Expanded(
            child: _entries.isEmpty
                ? const Center(child: Text('No entries yet'))
                : ListView.builder(
                    itemCount: _entries.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        title: Text(_entries[index]),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () => _handleEdit(index),
                              icon: const Icon(Icons.edit),
                              tooltip: 'Edit',
                            ),
                            TextButton(
                              onPressed: () => _handleDelete(index),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _EditEntryDialog extends StatefulWidget {
  const _EditEntryDialog({required this.initialText});

  final String initialText;

  @override
  State<_EditEntryDialog> createState() => _EditEntryDialogState();
}

class _EditEntryDialogState extends State<_EditEntryDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit entry'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Update your entry'),
        onSubmitted: (value) => Navigator.pop(context, value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
