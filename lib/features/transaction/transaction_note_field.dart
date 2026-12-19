import 'package:flutter/material.dart';

class TransactionNoteField extends StatefulWidget {
  const TransactionNoteField({
    super.key,
    required this.controller,
    required this.history,
    required this.hintText,
    this.onSelected,
  });

  final TextEditingController controller;
  final List<String> history;
  final String hintText;
  final ValueChanged<String>? onSelected;

  @override
  State<TransactionNoteField> createState() => _TransactionNoteFieldState();
}

class _TransactionNoteFieldState extends State<TransactionNoteField> {
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Autocomplete<String>(
      onSelected: widget.onSelected,
      textEditingController: widget.controller,
      focusNode: _focusNode,
      optionsViewOpenDirection: OptionsViewOpenDirection.mostSpace,
      optionsBuilder: (value) {
        final query = value.text.trim().toLowerCase();
        if (query.isEmpty) return const <String>[];
        return widget.history
            .where(
              (note) =>
                  note != value.text && note.toLowerCase().contains(query),
            )
            .take(5)
            .toList();
      },
      fieldViewBuilder: (context, controller, focus, submit) => TextField(
        controller: controller,
        focusNode: focus,
        maxLines: 6,
        minLines: 1,
        textCapitalization: TextCapitalization.sentences,
        onSubmitted: (_) => submit(),
        onTapOutside: (_) => focus.unfocus(),
        decoration: InputDecoration(
          hintText: widget.hintText,
          prefixIcon: const Icon(Icons.notes_rounded),
        ),
      ),
      optionsViewBuilder: (context, select, options) {
        final highlighted = AutocompleteHighlightedOption.of(context);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Material(
            elevation: 4,
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(16),
            child: ListView.builder(
              shrinkWrap: true,
              primary: false,
              padding: EdgeInsets.zero,
              itemCount: options.length,
              itemBuilder: (context, index) {
                final note = options.elementAt(index);
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.history_rounded, size: 20),
                  title: Text(
                    note,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  tileColor: index == highlighted
                      ? Theme.of(context).focusColor
                      : null,
                  onTap: () => select(note),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
