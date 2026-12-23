import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design_tokens.dart';
import 'processing/image_enhancer.dart';
import 'processing/presets.dart';
import 'providers/selected_preset_provider.dart';
import '../../l10n/l10n.dart';
import 'scan_strings.dart';

/// Screen for enhancing scanned images with filter presets.
/// Shows before/after comparison and allows preset selection.
class EnhanceScreen extends ConsumerStatefulWidget {
  final List<String> imagePaths;
  const EnhanceScreen({super.key, required this.imagePaths});

  @override
  ConsumerState<EnhanceScreen> createState() => _EnhanceScreenState();
}

class _EnhanceScreenState extends ConsumerState<EnhanceScreen> {
  late List<String> _originalPaths;
  late List<String?> _enhancedPaths;
  late ProcessingPreset _selectedPreset;
  int _currentPage = 0;
  bool _isProcessing = false;
  bool _showOriginal = false;
  int _processingGeneration = 0;

  // Detailed progress tracking
  String _processingStage = '';
  double _processingPercent = 0.0;

  // Preview bytes for fast before/after
  Uint8List? _previewOriginal;
  Uint8List? _previewEnhanced;

  @override
  void initState() {
    super.initState();
    // Default to the preset chosen back on the scanner hub.
    _selectedPreset = ref.read(selectedPresetProvider);
    _originalPaths = List.from(widget.imagePaths);
    _enhancedPaths = List.filled(_originalPaths.length, null);
    _loadOriginalPreview();
    _processAllPages();
  }

  Future<void> _loadOriginalPreview() async {
    final bytes = await File(_originalPaths[_currentPage]).readAsBytes();
    if (!mounted) return;
    setState(() => _previewOriginal = bytes);
    // Generate a fast low-res preview immediately while full processing runs.
    _updatePreviewEnhanced(bytes);
  }

  Future<void> _updatePreviewEnhanced(Uint8List originalBytes) async {
    if (_selectedPreset == ProcessingPreset.none) {
      setState(() => _previewEnhanced = originalBytes);
      return;
    }
    try {
      final enhanced = await ImageEnhancer.previewEnhancement(
        imageBytes: originalBytes,
        preset: _selectedPreset,
      );
      if (mounted) setState(() => _previewEnhanced = enhanced);
    } catch (e) {
      // Preview failed, keep showing original
      if (mounted) setState(() => _previewEnhanced = originalBytes);
    }
  }

  Future<void> _processAllPages() async {
    final generation = ++_processingGeneration;
    setState(() {
      _isProcessing = true;
      _processingStage = '';
      _processingPercent = 0.0;
    });

    // Process pages in parallel batches to speed up multi-page scans.
    // Cap at 3 concurrent to avoid OOM from multiple full-res images in memory.
    const maxConcurrent = 3;
    final futures = <Future<void>>[];

    for (var i = 0; i < _originalPaths.length; i++) {
      if (generation != _processingGeneration) return;
      futures.add(_processPage(i, generation));
      if (futures.length >= maxConcurrent) {
        await Future.wait(futures);
        futures.clear();
      }
    }
    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }

    if (mounted && generation == _processingGeneration) {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _processPage(int i, int generation) async {
    if (!mounted || generation != _processingGeneration) return;
    try {
      if (_selectedPreset == ProcessingPreset.none) {
        _enhancedPaths[i] = _originalPaths[i];
      } else {
        // Use progress-reporting stream for the current page
        if (i == _currentPage) {
          String? enhancedPath;
          await for (final message in ImageEnhancer.enhanceImageWithProgress(
            inputPath: _originalPaths[i],
            preset: _selectedPreset,
          )) {
            if (!mounted || generation != _processingGeneration) return;
            switch (message) {
              case ProcessingProgress():
                setState(() {
                  _processingStage = message.stage;
                  _processingPercent = message.percent;
                });
              case ProcessingComplete():
                enhancedPath = String.fromCharCodes(message.result);
              case ProcessingError():
                throw Exception(message.error);
            }
          }
          if (mounted &&
              generation == _processingGeneration &&
              enhancedPath != null) {
            setState(() => _enhancedPaths[i] = enhancedPath);
          }
        } else {
          // Background pages use the simple compute() path
          final enhanced = await ImageEnhancer.enhanceImage(
            inputPath: _originalPaths[i],
            preset: _selectedPreset,
          );
          if (mounted && generation == _processingGeneration) {
            setState(() => _enhancedPaths[i] = enhanced);
          }
        }
      }
      // Update the preview from the processed file when it's the current page
      if (mounted &&
          generation == _processingGeneration &&
          i == _currentPage &&
          _enhancedPaths[i] != null) {
        final bytes = await File(_enhancedPaths[i]!).readAsBytes();
        if (mounted && generation == _processingGeneration) {
          setState(() => _previewEnhanced = bytes);
        }
      }
    } catch (e) {
      // If enhancement fails, use original
      if (mounted && generation == _processingGeneration) {
        setState(() => _enhancedPaths[i] = _originalPaths[i]);
      }
    }
  }

  Future<void> _onPresetChanged(ProcessingPreset preset) async {
    if (preset == _selectedPreset) return;
    setState(() {
      _selectedPreset = preset;
      _enhancedPaths = List.filled(_originalPaths.length, null);
      _previewEnhanced = null;
    });
    // Generate a fast low-res preview immediately for all scan sizes
    if (_previewOriginal != null) {
      _updatePreviewEnhanced(_previewOriginal!);
    }
    _processAllPages();
  }

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);
    _loadOriginalPreview();
  }

  void _onContinue() {
    // Use enhanced paths where available, fall back to originals
    final paths = List.generate(_originalPaths.length, (i) {
      return _enhancedPaths[i] ?? _originalPaths[i];
    });
    context.push(
      '/scan/pdf-preview',
      extra: {
        'imagePaths': paths,
        'preProcessed': _selectedPreset != ProcessingPreset.none,
        // Pass first enhanced image for OCR metadata suggestions
        'ocrImagePath': paths.first,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final allDone = !_enhancedPaths.contains(null);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n.scanEnhance(_currentPage + 1, _originalPaths.length),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 36)),
              onPressed: allDone || _selectedPreset == ProcessingPreset.none
                  ? _onContinue
                  : null,
              child: Text(context.l10n.scanContinue),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Image preview with before/after
            Expanded(
              // Holding a finger down cannot be done with a screen reader, so
              // there the preview is a switch.
              child: Semantics(
                label: context.l10n.a11yShowOriginal,
                toggled: _showOriginal,
                onTap: () => setState(() => _showOriginal = !_showOriginal),
                child: GestureDetector(
                  excludeFromSemantics: true,
                  onLongPressStart: (_) => setState(() => _showOriginal = true),
                  onLongPressEnd: (_) => setState(() => _showOriginal = false),
                  child: _buildImagePreview(),
                ),
              ),
            ),

            // Processing indicator
            if (_isProcessing)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    LinearProgressIndicator(
                      value: _processingPercent > 0 ? _processingPercent : null,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _processingStage.isNotEmpty
                          ? context.l10n.scanStage(
                              _currentPage + 1,
                              scanStageLabel(context.l10n, _processingStage),
                              (_processingPercent * 100).round(),
                            )
                          : context.l10n.scanProgress(
                              _enhancedPaths.where((p) => p != null).length,
                              _originalPaths.length,
                            ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 8),

            // Hint
            Text(
              context.l10n.scanShowOriginal,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: 8),

            // Page thumbnails (if multi-page)
            if (_originalPaths.length > 1)
              SizedBox(
                height: 60,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _originalPaths.length,
                  itemBuilder: (_, i) => Semantics(
                    label: context.l10n.scanPage(i + 1),
                    button: true,
                    selected: i == _currentPage,
                    child: GestureDetector(
                      onTap: () => _onPageChanged(i),
                      child: Container(
                        width: 48,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: i == _currentPage
                                ? AppTokens.of(context).accentEmphasis
                                : AppTokens.of(context).line,
                            width: i == _currentPage ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: Image.file(
                                File(_enhancedPaths[i] ?? _originalPaths[i]),
                                fit: BoxFit.cover,
                                width: 48,
                                height: 60,
                              ),
                            ),
                            if (_enhancedPaths[i] == null &&
                                _selectedPreset != ProcessingPreset.none)
                              const Positioned.fill(
                                child: Center(
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 12),

            // Preset selector
            _buildPresetSelector(colorScheme),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    final tokens = AppTokens.of(context);
    if (_previewOriginal == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final displayBytes = _showOriginal
        ? _previewOriginal!
        : (_previewEnhanced ?? _previewOriginal!);

    return Stack(
      children: [
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: InteractiveViewer(
              child: Image.memory(
                displayBytes,
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ),
            ),
          ),
        ),
        // Before/After label
        Positioned(
          top: 24,
          left: 0,
          right: 0,
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              child: Container(
                key: ValueKey(_showOriginal),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tokens.ink.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(Radii.lg),
                ),
                child: Text(
                  _showOriginal
                      ? context.l10n.scanOriginal
                      : scanPresetLabel(context.l10n, _selectedPreset),
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: tokens.paper),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPresetSelector(ColorScheme colorScheme) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: ProcessingPreset.values.map((preset) {
          final isSelected = preset == _selectedPreset;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: Text(scanPresetLabel(context.l10n, preset)),
              selected: isSelected,
              onSelected: _isProcessing
                  ? null
                  : (_) => _onPresetChanged(preset),
              tooltip: scanPresetDescription(context.l10n, preset),
            ),
          );
        }).toList(),
      ),
    );
  }
}
