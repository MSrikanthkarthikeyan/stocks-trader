/// Cleans raw Markdown formatting artifacts from Gemini text while preserving
/// currency signs, percentages, arithmetic operators (e.g. `2 * 3`), and punctuation.
String cleanResearchText(String raw) {
  if (raw.isEmpty) return '';
  var out = raw.replaceAll('\r\n', '\n');
  // Strip fenced code markers
  out = out.replaceAll(RegExp(r'```[a-zA-Z0-9_-]*\n?'), '');
  out = out.replaceAll('`', '');
  // Strip heading prefixes
  out = out.replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '');
  // Convert markdown bullets (* item / - item) to clean bullet character
  out = out.replaceAll(RegExp(r'^(\s*)[*-]\s+', multiLine: true), r'$1• ');
  // Unwrap **bold** and __bold__
  out = out.replaceAllMapped(RegExp(r'\*\*([^*]+?)\*\*'), (m) => m.group(1) ?? '');
  out = out.replaceAllMapped(RegExp(r'__([^_]+?)__'), (m) => m.group(1) ?? '');
  // Unwrap *italic* only when non-space inside (preserves `2 * 3`)
  out = out.replaceAllMapped(
    RegExp(r'(?<!\w)\*([^\s*][^*]*?[^\s*])\*(?!\w)'),
    (m) => m.group(1) ?? '',
  );
  out = out.replaceAllMapped(
    RegExp(r'(?<!\w)\*([^\s*])\*(?!\w)'),
    (m) => m.group(1) ?? '',
  );
  out = out.replaceAll('**', '');
  out = out.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  return out.trim();
}

class ParsedResearchBrief {
  const ParsedResearchBrief({
    required this.title,
    required this.summary,
    required this.findings,
    required this.risks,
  });

  final String title;
  final String summary;
  final List<String> findings;
  final List<String> risks;

  /// Parses cleaned plain-text responses (including legacy history entries)
  /// into structured native sections for card-based rendering.
  factory ParsedResearchBrief.fromText(String raw, {String title = 'Research Brief'}) {
    final cleaned = cleanResearchText(raw);
    final lines = cleaned
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    String summary = '';
    final findings = <String>[];
    final risks = <String>[];
    var section = 'body';
    for (final ln in lines) {
      final low = ln.toLowerCase().replaceAll(RegExp(r':+$'), '');
      if (low == 'risks' ||
          low == 'risks & limitations' ||
          low == 'risks and limitations' ||
          low == 'limitations' ||
          low == 'disclaimer') {
        section = 'risks';
        continue;
      }
      if (low == 'key findings' || low == 'findings' || low == 'highlights' || low == 'observations') {
        section = 'findings';
        continue;
      }
      if (low == 'executive summary' || low == 'summary') {
        section = 'summary';
        continue;
      }
      final item = ln.startsWith('•') ? ln.substring(1).trim() : ln;
      if (section == 'risks') {
        risks.add(item);
      } else if (section == 'findings' || ln.startsWith('•')) {
        findings.add(item);
      } else if (summary.isEmpty) {
        summary = item;
      } else {
        findings.add(item);
      }
    }
    if (summary.isEmpty && findings.isNotEmpty) {
      summary = findings.removeAt(0);
    }
    return ParsedResearchBrief(
      title: title,
      summary: summary.isEmpty ? cleaned : summary,
      findings: findings,
      risks: risks,
    );
  }
}
