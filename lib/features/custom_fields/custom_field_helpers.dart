import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

String dataTypeLabel(AppLocalizations l10n, String dataType) {
  return switch (dataType) {
    'string' => l10n.customFieldsText,
    'url' => l10n.customFieldsUrl,
    'date' => l10n.customFieldsDate,
    'boolean' => l10n.customFieldsBoolean,
    'integer' => l10n.customFieldsInteger,
    'float' => l10n.customFieldsFloat,
    'monetary' => l10n.customFieldsMonetary,
    'document_link' => l10n.customFieldsLink,
    'select' => l10n.customFieldsSelect,
    _ => dataType,
  };
}

IconData dataTypeIcon(String dataType) {
  return switch (dataType) {
    'string' => Icons.text_fields,
    'url' => Icons.link,
    'date' => Icons.calendar_today,
    'boolean' => Icons.toggle_on_outlined,
    'integer' => Icons.numbers,
    'float' => Icons.data_usage,
    'monetary' => Icons.attach_money,
    'document_link' => Icons.description_outlined,
    'select' => Icons.list,
    _ => Icons.extension,
  };
}
