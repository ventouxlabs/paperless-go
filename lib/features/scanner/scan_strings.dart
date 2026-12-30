import '../../l10n/app_localizations.dart';
import 'processing/presets.dart';

// Keep preset identifiers and isolate progress messages independent of the
// current locale. Translate them only when rendering the scanner controls.
String scanPresetLabel(AppLocalizations l10n, ProcessingPreset preset) =>
    switch (preset) {
      ProcessingPreset.none => l10n.scanPresetNoneLabel,
      ProcessingPreset.auto => l10n.scanPresetAutoLabel,
      ProcessingPreset.receipt => l10n.scanPresetReceiptLabel,
      ProcessingPreset.bwText => l10n.scanPresetBwTextLabel,
      ProcessingPreset.grayscale => l10n.scanPresetGrayscaleLabel,
      ProcessingPreset.colorDocument => l10n.scanPresetColorDocumentLabel,
      ProcessingPreset.photo => l10n.scanPresetPhotoLabel,
    };

String scanPresetDescription(AppLocalizations l10n, ProcessingPreset preset) =>
    switch (preset) {
      ProcessingPreset.none => l10n.scanPresetNoneDescription,
      ProcessingPreset.auto => l10n.scanPresetAutoDescription,
      ProcessingPreset.receipt => l10n.scanPresetReceiptDescription,
      ProcessingPreset.bwText => l10n.scanPresetBwTextDescription,
      ProcessingPreset.grayscale => l10n.scanPresetGrayscaleDescription,
      ProcessingPreset.colorDocument => l10n.scanPresetColorDocumentDescription,
      ProcessingPreset.photo => l10n.scanPresetPhotoDescription,
    };

String scanStageLabel(AppLocalizations l10n, String stage) => switch (stage) {
  'Reading file' => l10n.scanStageReadingFile,
  'Detecting skew' => l10n.scanStageDetectingSkew,
  'Decoding' => l10n.scanStageDecoding,
  'Resizing' => l10n.scanStageResizing,
  'Deskewing' => l10n.scanStageDeskewing,
  'Applying filters' => l10n.scanStageApplyingFilters,
  'Adjusting contrast' => l10n.scanStageAdjustingContrast,
  'Sharpening' => l10n.scanStageSharpening,
  'Removing shadows' => l10n.scanStageRemovingShadows,
  'Binarizing' => l10n.scanStageBinarizing,
  'Encoding' => l10n.scanStageEncoding,
  'Done' => l10n.scanStageDone,
  _ => stage,
};

String scanDecodeFailure(AppLocalizations l10n, List<int> pages) =>
    pages.length == 1
    ? l10n.scanUnreadablePage(pages.first)
    : l10n.scanUnreadablePages(pages.join(', '));
