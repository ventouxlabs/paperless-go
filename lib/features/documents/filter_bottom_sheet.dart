import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';
import '../../core/api/api_providers.dart';
import '../../core/design_tokens.dart';
import '../../shared/widgets/tag_chip.dart';
import 'documents_notifier.dart';

class FilterBottomSheet extends ConsumerStatefulWidget {
  final DocumentsFilter currentFilter;
  final ValueChanged<DocumentsFilter> onApply;

  const FilterBottomSheet({
    super.key,
    required this.currentFilter,
    required this.onApply,
  });

  @override
  ConsumerState<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends ConsumerState<FilterBottomSheet> {
  late int? _correspondentId;
  late int? _documentTypeId;
  late List<int> _tagIds;
  late DateTime? _dateFrom;
  late DateTime? _dateTo;
  late String _ordering;

  Map<String, String> get _sortOptions => {
    '-created': context.l10n.filterNewest,
    'created': context.l10n.filterOldest,
    '-added': context.l10n.filterAdded,
    'title': context.l10n.filterTitleAsc,
    '-title': context.l10n.filterTitleDesc,
    'archive_serial_number': context.l10n.filterAsn,
  };

  @override
  void initState() {
    super.initState();
    _correspondentId = widget.currentFilter.correspondentId;
    _documentTypeId = widget.currentFilter.documentTypeId;
    _tagIds = List.from(widget.currentFilter.tagIds ?? []);
    _dateFrom = widget.currentFilter.createdDateFrom;
    _dateTo = widget.currentFilter.createdDateTo;
    _ordering = widget.currentFilter.ordering;
  }

  bool get _hasFilters =>
      _correspondentId != null ||
      _documentTypeId != null ||
      _tagIds.isNotEmpty ||
      _dateFrom != null ||
      _dateTo != null;

  @override
  Widget build(BuildContext context) {
    final correspondentsAsync = ref.watch(correspondentsProvider);
    final docTypesAsync = ref.watch(documentTypesProvider);
    final tagsAsync = ref.watch(tagsProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) => SafeArea(
        top: false,
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Text(context.l10n.filterTitle, style: Theme.of(context).textTheme.titleLarge),
                  const Spacer(),
                  if (_hasFilters)
                    TextButton(
                      onPressed: () => setState(() {
                        _correspondentId = null;
                        _documentTypeId = null;
                        _tagIds.clear();
                        _dateFrom = null;
                        _dateTo = null;
                      }),
                      child: Text(context.l10n.filterClear),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Filter content
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(16),
                children: [
                  // Sort
                  Text(context.l10n.filterSort, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: Spacing.sm,
                    runSpacing: Spacing.xs,
                    children: _sortOptions.entries.map((e) {
                      return ChoiceChip(
                        label: Text(e.value),
                        selected: _ordering == e.key,
                        onSelected: (_) => setState(() => _ordering = e.key),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 20),

                  // Correspondent
                  Text(context.l10n.commonCorrespondent, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  correspondentsAsync.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, __) => Text(context.l10n.filterFailed),
                    data: (correspondents) => Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: correspondents.values.map((c) {
                        final selected = _correspondentId == c.id;
                        return FilterChip(
                          label: Text(c.name),
                          selected: selected,
                          onSelected: (v) => setState(() {
                            _correspondentId = v ? c.id : null;
                          }),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Document Type
                  Text(context.l10n.commonDocumentType, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  docTypesAsync.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, __) => Text(context.l10n.filterFailed),
                    data: (docTypes) => Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: docTypes.values.map((dt) {
                        final selected = _documentTypeId == dt.id;
                        return FilterChip(
                          label: Text(dt.name),
                          selected: selected,
                          onSelected: (v) => setState(() {
                            _documentTypeId = v ? dt.id : null;
                          }),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Tags
                  Text(context.l10n.commonTags, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  tagsAsync.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, __) => Text(context.l10n.filterFailed),
                    data: (tags) => Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: tags.values.map((tag) {
                        final selected = _tagIds.contains(tag.id);
                        final colour = TagChip.parseColor(tag.colour);
                        // A selected tag is painted see-through over the
                        // chip's canvas, so the text has to suit the mix.
                        final onSelected = colour == null
                            ? null
                            : TagChip.contrastColor(Color.alphaBlend(
                                colour.withValues(alpha: 0.8),
                                Theme.of(context).canvasColor,
                              ));
                        return FilterChip(
                          label: Text(tag.name),
                          selected: selected,
                          backgroundColor: colour,
                          selectedColor: colour?.withValues(alpha: 0.8),
                          labelStyle: TextStyle(
                            color: selected ? onSelected : null,
                            fontSize: 13,
                          ),
                          checkmarkColor: onSelected,
                          onSelected: (v) => setState(() {
                            if (v) {
                              _tagIds.add(tag.id);
                            } else {
                              _tagIds.remove(tag.id);
                            }
                          }),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Date range
                  Text(context.l10n.filterCreated, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _DatePickerField(
                          label: context.l10n.filterFrom,
                          value: _dateFrom,
                          onPicked: (d) => setState(() => _dateFrom = d),
                          onClear: () => setState(() => _dateFrom = null),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _DatePickerField(
                          label: context.l10n.filterTo,
                          value: _dateTo,
                          onPicked: (d) => setState(() => _dateTo = d),
                          onClear: () => setState(() => _dateTo = null),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Apply button
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    widget.onApply(widget.currentFilter.copyWith(
                      ordering: _ordering,
                      correspondentId: _correspondentId,
                      documentTypeId: _documentTypeId,
                      tagIds: _tagIds.isEmpty ? null : _tagIds,
                      createdDateFrom: _dateFrom,
                      createdDateTo: _dateTo,
                      clearCorrespondent: _correspondentId == null,
                      clearDocumentType: _documentTypeId == null,
                      clearTags: _tagIds.isEmpty,
                      clearDateFrom: _dateFrom == null,
                      clearDateTo: _dateTo == null,
                    ));
                    Navigator.pop(context);
                  },
                  child: Text(context.l10n.filterApply),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DatePickerField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onPicked;
  final VoidCallback onClear;

  const _DatePickerField({
    required this.label,
    required this.value,
    required this.onPicked,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        suffixIcon: value != null
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: onClear,
              )
            : null,
      ),
      child: Semantics(
        label: context.l10n.filterDate,
        button: true,
        child: GestureDetector(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: value ?? DateTime.now(),
              firstDate: DateTime(2000),
              lastDate: DateTime.now().add(const Duration(days: 365)),
            );
            if (picked != null) onPicked(picked);
          },
          child: Text(
            value != null ? DateFormat.yMd(context.l10n.localeName).format(value!) : context.l10n.filterAny,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );
  }
}
