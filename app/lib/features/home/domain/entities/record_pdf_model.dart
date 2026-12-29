class RecordPdfDocument {
  const RecordPdfDocument({
    required this.appName,
    required this.title,
    required this.header,
    required this.sections,
  });

  final String appName;
  final String title;
  final List<RecordPdfRow> header;
  final List<RecordPdfSection> sections;
}

class RecordPdfSection {
  const RecordPdfSection({
    required this.title,
    this.rows = const <RecordPdfRow>[],
    this.tables = const <RecordPdfTable>[],
    this.items = const <RecordPdfItem>[],
    this.empty,
  });

  final String title;
  final List<RecordPdfRow> rows;
  final List<RecordPdfTable> tables;
  final List<RecordPdfItem> items;
  final String? empty;
}

class RecordPdfTable {
  const RecordPdfTable({
    required this.title,
    required this.headers,
    required this.flex,
    required this.rows,
  });

  final String title;
  final List<String> headers;
  final List<int> flex;
  final List<List<RecordPdfCell>> rows;
}

class RecordPdfCell {
  const RecordPdfCell(this.text, {this.ltr = false, this.warn = false});

  final String text;
  final bool ltr;
  final bool warn;
}

class RecordPdfItem {
  const RecordPdfItem({
    required this.title,
    this.detail = const <RecordPdfRow>[],
    this.badge,
    this.badgeMuted = false,
    this.rows = const <RecordPdfRow>[],
    this.fields = const <RecordPdfRow>[],
  });

  final String title;
  final List<RecordPdfRow> detail;
  final String? badge;

  final bool badgeMuted;
  final List<RecordPdfRow> rows;
  final List<RecordPdfRow> fields;
}

class RecordPdfRow {
  const RecordPdfRow({
    this.label,
    required this.value,
    this.ltr = false,
    this.extra,
  });

  final String? label;
  final String value;
  final bool ltr;
  final String? extra;
}
