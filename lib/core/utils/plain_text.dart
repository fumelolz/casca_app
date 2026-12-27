const Map<String, String> _plainLetters = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
};

String plainText(String text) => text.toLowerCase().replaceAllMapped(
  RegExp('[áéíóúü]'),
  (match) => _plainLetters[match.group(0)]!,
);
