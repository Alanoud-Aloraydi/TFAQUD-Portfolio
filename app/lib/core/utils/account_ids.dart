bool sameAccount(String? a, String? b) =>
    a != null && b != null && _bare(a) == _bare(b);

String _bare(String id) => id.replaceAll('-', '').toLowerCase();
