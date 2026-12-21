import '../../l10n/l10n.dart';

String triggerTypeLabel(AppLocalizations l10n, int type) {
  return switch (type) {
    1 => l10n.workflowConsumption,
    2 => l10n.workflowDocumentAdded,
    3 => l10n.workflowDocumentUpdated,
    4 => l10n.workflowRemoval,
    5 => l10n.workflowScheduled,
    _ => l10n.workflowUnknown,
  };
}

String actionTypeLabel(AppLocalizations l10n, int type) {
  return switch (type) {
    1 => l10n.workflowAssignment,
    2 => l10n.workflowRemoval,
    3 => l10n.workflowEmail,
    _ => l10n.workflowUnknown,
  };
}

String sourceLabel(AppLocalizations l10n, int source) {
  return switch (source) {
    1 => l10n.workflowConsumeFolder,
    2 => l10n.workflowApiUpload,
    3 => l10n.workflowMailFetch,
    _ => l10n.workflowUnknown,
  };
}

String matchingAlgorithmLabel(AppLocalizations l10n, int algorithm) {
  return switch (algorithm) {
    0 => l10n.workflowNone,
    1 => l10n.workflowAnyWord,
    2 => l10n.workflowAllWords,
    3 => l10n.workflowExactMatch,
    4 => l10n.workflowRegex,
    5 => l10n.workflowFuzzy,
    6 => l10n.workflowAuto,
    _ => l10n.workflowUnknown,
  };
}
