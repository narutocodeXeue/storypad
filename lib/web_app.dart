import 'dart:async';
import 'dart:convert';
import 'package:web/web.dart' as web;

import 'package:flutter/material.dart';

const _storageKey = 'storypad.web.notes.v1';

class _WebNote {
  const _WebNote({
    required this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String body;
  final DateTime updatedAt;

  factory _WebNote.fromJson(Map<String, dynamic> json) => _WebNote(
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    body: json['body'] as String? ?? '',
    updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'updatedAt': updatedAt.toIso8601String(),
  };

  _WebNote copyWith({String? title, String? body, DateTime? updatedAt}) => _WebNote(
    id: id,
    title: title ?? this.title,
    body: body ?? this.body,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

class _BrowserNoteStore {
  List<_WebNote> readAll() {
    try {
      final raw = web.window.localStorage.getItem(_storageKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => _WebNote.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    } catch (_) {
      return [];
    }
  }

  void writeAll(List<_WebNote> notes) {
    web.window.localStorage.setItem(_storageKey, jsonEncode(notes.map((note) => note.toJson()).toList()));
  }
}

class StoryPadWebApp extends StatelessWidget {
  const StoryPadWebApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF526B58);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'StoryPad',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light),
        scaffoldBackgroundColor: const Color(0xFFF7F7F2),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF7F7F2)),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
      ),
      home: const _NotesHome(),
    );
  }
}

class _NotesHome extends StatefulWidget {
  const _NotesHome();

  @override
  State<_NotesHome> createState() => _NotesHomeState();
}

class _NotesHomeState extends State<_NotesHome> {
  final _store = _BrowserNoteStore();
  final _search = TextEditingController();
  List<_WebNote> _notes = [];
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _notes = _store.readAll();
    _selectedId = _notes.isEmpty ? null : _notes.first.id;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  _WebNote? get _selected {
    for (final note in _notes) {
      if (note.id == _selectedId) return note;
    }
    return null;
  }

  List<_WebNote> get _visibleNotes {
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return _notes;
    return _notes.where((note) => note.title.toLowerCase().contains(query) || note.body.toLowerCase().contains(query)).toList();
  }

  void _persist(List<_WebNote> notes) {
    _store.writeAll(notes);
    setState(() {
      _notes = [...notes]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    });
  }

  void _createNote() {
    final now = DateTime.now();
    final note = _WebNote(
      id: now.microsecondsSinceEpoch.toString(),
      title: '',
      body: '',
      updatedAt: now,
    );
    _persist([note, ..._notes]);
    setState(() => _selectedId = note.id);
  }

  void _updateNote(_WebNote updated) {
    _persist(_notes.map((note) => note.id == updated.id ? updated : note).toList());
  }

  void _deleteNote(_WebNote note) {
    _persist(_notes.where((item) => item.id != note.id).toList());
    setState(() => _selectedId = _notes.isEmpty ? null : _notes.first.id);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Scaffold(
      appBar: AppBar(
        title: const Text('StoryPad', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Center(
              child: Text('Browser preview', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 12)),
            ),
          ),
        ],
      ),
      body: wide ? _buildWideLayout() : _buildCompactLayout(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNote,
        icon: const Icon(Icons.add),
        label: const Text('New note'),
      ),
    );
  }

  Widget _buildWideLayout() {
    return Row(
      children: [
        SizedBox(width: 320, child: _buildNoteList()),
        const VerticalDivider(width: 1),
        Expanded(child: _selected == null ? _buildEmptyState() : _NoteEditor(key: ValueKey(_selected!.id), note: _selected!, onChanged: _updateNote, onDelete: _deleteNote)),
      ],
    );
  }

  Widget _buildCompactLayout() {
    final selected = _selected;
    if (selected != null) {
      return Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _selectedId = null),
              icon: const Icon(Icons.arrow_back),
              label: const Text('All notes'),
            ),
          ),
          Expanded(child: _NoteEditor(key: ValueKey(selected.id), note: selected, onChanged: _updateNote, onDelete: _deleteNote)),
        ],
      );
    }
    return _buildNoteList();
  }

  Widget _buildNoteList() {
    final notes = _visibleNotes;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search notes'),
          ),
        ),
        Expanded(
          child: notes.isEmpty
              ? Center(child: Text(_notes.isEmpty ? 'Your notes will appear here.' : 'No matching notes.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 90),
                  itemCount: notes.length,
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    final title = note.title.trim().isEmpty ? 'Untitled note' : note.title.trim();
                    return Card(
                      elevation: 0,
                      color: note.id == _selectedId ? Theme.of(context).colorScheme.primaryContainer : Colors.transparent,
                      child: ListTile(
                        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(note.body.trim().isEmpty ? 'No additional text' : note.body.trim(), maxLines: 2, overflow: TextOverflow.ellipsis),
                        onTap: () => setState(() => _selectedId = note.id),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.auto_stories_outlined, size: 56),
        SizedBox(height: 12),
        Text('Choose a note or create a new one', style: TextStyle(fontSize: 17)),
      ],
    ),
  );
}

class _NoteEditor extends StatefulWidget {
  const _NoteEditor({super.key, required this.note, required this.onChanged, required this.onDelete});

  final _WebNote note;
  final ValueChanged<_WebNote> onChanged;
  final ValueChanged<_WebNote> onDelete;

  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  Timer? _saveTimer;
  bool _saved = true;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.note.title)..addListener(_scheduleSave);
    _body = TextEditingController(text: widget.note.body)..addListener(_scheduleSave);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    setState(() => _saved = false);
    _saveTimer = Timer(const Duration(milliseconds: 450), _save);
  }

  void _save() {
    widget.onChanged(widget.note.copyWith(
      title: _title.text,
      body: _body.text,
      updatedAt: DateTime.now(),
    ));
    if (mounted) setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 80),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(_saved ? 'Saved in this browser' : 'Saving…', style: Theme.of(context).textTheme.labelSmall),
              const Spacer(),
              IconButton(
                tooltip: 'Delete note',
                onPressed: () => widget.onDelete(widget.note),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _title,
            maxLines: 2,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
            decoration: const InputDecoration(hintText: 'Note title', filled: false),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: TextField(
              controller: _body,
              expands: true,
              minLines: null,
              maxLines: null,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(fontSize: 16, height: 1.6),
              decoration: const InputDecoration(hintText: 'Start writing…', filled: false),
            ),
          ),
        ],
      ),
    );
  }
}
