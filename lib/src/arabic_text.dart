/// Arabic names typed into an otherwise English app.
library;

/// Arabic letters, marks, digits and their printed forms.
final RegExp _arabic = RegExp(r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFC]');

/// Vowel marks and the stretching line, which nobody types in a search.
final RegExp _marks = RegExp(r'[\u0610-\u061A\u0640\u064B-\u065F\u0670]');
final RegExp _abdAl = RegExp(r'(^| )عبد +(?=ال)');

const String _from = 'أإآٱىیئةؤک';
const String _to = 'اااايييهوك';

bool hasArabic(String text) => _arabic.hasMatch(text);

/// [text] without Arabic vowel marks, which are optional in writing.
String withoutArabicMarks(String text) => text.replaceAll(_marks, '');

/// [text] with the spellings Egyptians use for one name made equal, for
/// searching only: أحمد and احمد, فاطمة and فاطمه, منى and مني,
/// عبد الرحمن and عبدالرحمن. Mirrors the database's `arabic_fold`.
String foldArabic(String text) {
  if (!hasArabic(text)) return text;
  final StringBuffer out = StringBuffer();
  for (final String char in withoutArabicMarks(text).split('')) {
    final int at = _from.indexOf(char);
    out.write(at < 0 ? char : _to[at]);
  }
  return out.toString().replaceAllMapped(_abdAl, (Match m) => '${m[1]}عبد');
}
