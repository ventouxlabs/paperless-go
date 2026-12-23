/// Pages processed together can finish within the same millisecond, so the
/// clock alone does not make a name unique. The counter does.
int _sequence = 0;

/// A file name for a processed page that no earlier call has returned.
String processedImageName(String prefix) =>
    '${prefix}_${DateTime.now().millisecondsSinceEpoch}_${_sequence++}.jpg';
