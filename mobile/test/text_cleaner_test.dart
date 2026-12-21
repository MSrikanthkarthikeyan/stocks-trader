import 'package:flutter_test/flutter_test.dart';
import 'package:tradecore/core/formatting/text_cleaner.dart';

void main() {
  test('cleanResearchText strips raw Markdown while preserving financial notation', () {
    const raw = '''
### Executive Summary
**NIFTY 50** closed at *₹25,570.00* (-0.62%).
* Check calculation: `2 * 3 = 6`
```text
sample
```
**Risks & Limitations**
- Delayed 1–3 minutes.
''';
    final cleaned = cleanResearchText(raw);
    expect(cleaned.contains('**'), isFalse);
    expect(cleaned.contains('###'), isFalse);
    expect(cleaned.contains('```'), isFalse);
    expect(cleaned.contains('`'), isFalse);
    expect(cleaned.contains('₹25,570.00'), isTrue);
    expect(cleaned.contains('-0.62%'), isTrue);
    expect(cleaned.contains('2 * 3 = 6'), isTrue);
    expect(cleaned.contains('• Check calculation:'), isTrue);
  });

  test('ParsedResearchBrief splits sections cleanly for native rendering', () {
    const raw = '''
**Executive Summary**
NIFTY 50 slipped 0.62%.
**Key Findings**
* Breadth was 7 advances / 39 declines.
* KOTAKBANK stood at ₹520.80.
**Risks and Limitations**
* Delayed feed (1–3 min).
''';
    final brief = ParsedResearchBrief.fromText(raw);
    expect(brief.summary, 'NIFTY 50 slipped 0.62%.');
    expect(brief.findings.length, 2);
    expect(brief.risks.length, 1);
  });
}
