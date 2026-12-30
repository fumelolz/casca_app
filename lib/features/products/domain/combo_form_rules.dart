import 'package:casca_app/features/products/data/models/category_model.dart';
import 'package:casca_app/features/products/data/models/combo_model.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';

const int comboNameMaxLength = 50;
const int comboDescriptionMaxLength = 150;
const int comboBarcodeMaxLength = 50;
const int maxComboParts = 20;
const int comboPartNameMaxLength = 80;
const int maxPartQuantity = 99;
const int maxPartChoices = 50;
const int _minRequiredPieces = 2;

class ComboPartDraft {
  const ComboPartDraft({
    this.id,
    this.name = '',
    this.quantity = 1,
    this.isRequired = true,
    this.choices = const [],
  });

  final String? id;
  final String name;
  final int? quantity;
  final bool isRequired;
  final List<ComboChoiceModel> choices;

  bool get isChoice => choices.length > 1;

  bool get hasValidQuantity =>
      quantity != null && quantity! >= 1 && quantity! <= maxPartQuantity;
}

class ComboDraft {
  const ComboDraft({
    required this.name,
    required this.parts,
    this.description = '',
    this.barcode = '',
    this.categoryId,
    this.price,
  });

  final String name;
  final String description;
  final String barcode;
  final String? categoryId;
  final double? price;
  final List<ComboPartDraft> parts;
}

List<CategoryModel> mainCategories(List<CategoryModel> categories) => [
  for (final category in categories)
    if (category.parentCategoryId == null) category,
]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

String pickedProductsLabel(int count) => switch (count) {
  0 => 'Elige los productos',
  1 => '1 producto seleccionado',
  _ => '$count productos seleccionados',
};

String partTitle(ComboPartDraft part) {
  if (!part.isChoice) return part.choices.first.name;
  final name = part.name.trim();
  final quantity = part.quantity ?? 1;
  if (name.isEmpty) {
    return quantity == 1 ? '1 opción a elegir' : '$quantity opciones a elegir';
  }
  return quantity == 1
      ? '1 ${name[0].toLowerCase()}${name.substring(1)} a elegir'
      : '$name a elegir';
}

String partDetail(ComboPartDraft part) {
  final quantity = part.quantity ?? 1;
  if (part.isChoice) {
    if (part.isRequired) {
      return quantity == 1 ? '' : 'El cliente elige $quantity opciones';
    }
    return quantity == 1
        ? 'Opcional · El cliente puede elegir una opción'
        : 'Opcional · El cliente puede elegir hasta $quantity opciones';
  }
  final extraPrice = part.choices.first.extraPrice;
  return [
    quantity == 1 ? '1 pieza' : '$quantity piezas',
    part.isRequired ? 'Siempre incluido' : 'Opcional',
    if (extraPrice > 0) extraPriceLabel(extraPrice),
  ].join(' · ');
}

String extraPriceLabel(double extraPrice) =>
    extraPrice > 0 ? '+${formatShortMoney(extraPrice)}' : 'Incluido';

String includedLabel(List<ComboPartDraft> parts) {
  final names = [
    for (final part in parts)
      if (part.isRequired && !part.isChoice)
        (part.quantity ?? 1) > 1
            ? '${part.quantity} × ${partTitle(part)}'
            : partTitle(part),
  ];
  return names.isEmpty ? '' : 'Incluye ${names.join(', ')}';
}

bool isAsked(ComboPartDraft part) => part.isChoice || !part.isRequired;

String askedTitle(ComboPartDraft part) {
  final quantity = part.quantity ?? 1;
  if (!part.isChoice) {
    return quantity > 1 ? 'Opcional, hasta $quantity' : 'Opcional';
  }
  final name = part.name.trim().isEmpty ? 'Opción' : part.name.trim();
  if (part.isRequired) return '$name · Elige $quantity';
  return quantity > 1
      ? '$name · Opcional, hasta $quantity'
      : '$name · Opcional';
}

ComboChoiceModel? chosenIn(ComboPartDraft part, String? sellableItemId) {
  if (part.quantity != 1 || !isAsked(part)) return null;
  for (final choice in part.choices) {
    if (choice.sellableItemId == sellableItemId) return choice;
  }
  return part.isRequired ? part.choices.first : null;
}

String _normalized(String name) => name.trim().toLowerCase();

String _shortened(String text, int length) =>
    text.length > length ? text.substring(0, length) : text;

List<String> _partNames(List<ComboPartDraft> parts) {
  final used = {
    for (final part in parts)
      if (part.isChoice) _normalized(part.name),
  };
  return [
    for (final part in parts)
      if (part.isChoice)
        part.name.trim()
      else
        _uniqueName(part.choices.first.name.trim(), used),
  ];
}

String _uniqueName(String base, Set<String> used) {
  var name = _shortened(base, comboPartNameMaxLength);
  for (var copy = 2; !used.add(_normalized(name)); copy++) {
    final suffix = ' $copy';
    name = _shortened(base, comboPartNameMaxLength - suffix.length) + suffix;
  }
  return name;
}

int _requiredPieces(List<ComboPartDraft> parts) => parts
    .where((part) => part.isRequired)
    .fold(0, (total, part) => total + (part.quantity ?? 0));

String? comboProblem(ComboDraft draft) =>
    _dataProblem(draft) ?? _partsProblem(draft.parts);

String? _dataProblem(ComboDraft draft) {
  if (draft.name.trim().isEmpty) return 'Escribe el nombre del combo.';
  if (draft.categoryId == null) return 'Elige una categoría.';
  if ((draft.price ?? 0) <= 0) return 'Escribe el precio del combo.';
  return null;
}

String? _partsProblem(List<ComboPartDraft> parts) {
  final names = [
    for (final part in parts)
      if (part.isChoice) _normalized(part.name),
  ];
  if (parts.isEmpty) return 'Agrega los productos del combo.';
  if (names.any((name) => name.isEmpty)) {
    return 'Ponle nombre a lo que elige el cliente, como «Bebida».';
  }
  if (names.toSet().length != names.length) {
    return 'Usa un nombre distinto para cada cosa que elige el cliente.';
  }
  for (final part in parts) {
    if (!part.hasValidQuantity) {
      final name = part.isChoice ? part.name.trim() : partTitle(part);
      return 'Las piezas de $name deben ser de 1 a $maxPartQuantity.';
    }
  }
  return _requiredPieces(parts) < _minRequiredPieces
      ? 'Agrega al menos $_minRequiredPieces productos que no sean opcionales.'
      : null;
}

List<Map<String, Object?>> _choices(ComboPartDraft part) => [
  for (final choice in part.choices)
    {'sellableItemId': choice.sellableItemId, 'extraPrice': choice.extraPrice},
];

String? _textOrNull(String text) => text.trim().isEmpty ? null : text.trim();

Map<String, Object?> comboRequest(ComboDraft draft, {int? version}) {
  final names = _partNames(draft.parts);
  return {
    'version': ?version,
    'name': draft.name.trim(),
    'description': _textOrNull(draft.description),
    'categoryId': draft.categoryId,
    'barcode': _textOrNull(draft.barcode),
    'price': draft.price,
    'parts': [
      for (final (index, part) in draft.parts.indexed)
        {
          'id': ?part.id,
          'name': names[index],
          'quantity': part.quantity,
          'isRequired': part.isRequired,
          'choices': _choices(part),
        },
    ],
  };
}

Map<String, Object?>? comboPreviewRequest(
  double? price,
  List<ComboPartDraft> parts,
) {
  if (_requiredPieces(parts) == 0 ||
      !parts.every((part) => part.hasValidQuantity)) {
    return null;
  }
  return {
    'price': price ?? 0,
    'parts': [
      for (final part in parts)
        {
          'quantity': part.quantity,
          'isRequired': part.isRequired,
          'choices': _choices(part),
        },
    ],
  };
}

String moneyRange(double min, double max) => min == max
    ? formatShortMoney(min)
    : '${formatShortMoney(min)} – ${formatShortMoney(max)}';

enum ComboSummaryTone { success, danger, muted, plain }

typedef ComboSummaryRow = ({String label, String value, ComboSummaryTone tone});

ComboSummaryRow _signedRow(
  String gain,
  ComboSummaryTone tone,
  String loss,
  double min,
  double max,
) {
  if (min >= 0) return (label: gain, value: moneyRange(min, max), tone: tone);
  return max > 0
      ? (label: gain, value: 'Hasta ${formatShortMoney(max)}', tone: tone)
      : (
          label: loss,
          value: moneyRange(-max, -min),
          tone: ComboSummaryTone.danger,
        );
}

List<ComboSummaryRow> comboSummaryRows(
  ComboPreviewModel? preview,
  double? price,
) {
  const saving = 'Ahorro del cliente';
  const profit = 'Ganancia bruta estimada';
  if (preview == null || (price ?? 0) <= 0) {
    return [
      for (final label in [saving, profit])
        (label: label, value: '—', tone: ComboSummaryTone.muted),
    ];
  }
  return [
    _signedRow(
      saving,
      ComboSummaryTone.success,
      'El combo cuesta de más',
      preview.savingsMin,
      preview.savingsMax,
    ),
    preview.productsWithoutCost.isNotEmpty
        ? (label: profit, value: 'No disponible', tone: ComboSummaryTone.muted)
        : _signedRow(
            profit,
            ComboSummaryTone.plain,
            'Pérdida estimada',
            preview.profitMin,
            preview.profitMax,
          ),
  ];
}

List<String> comboPreviewWarnings(ComboPreviewModel preview, double? price) => [
  if ((price ?? 0) > 0) ...[
    if (preview.savingsMax <= 0)
      'El cliente no ahorra con este combo.'
    else if (preview.savingsMin < 0)
      'Con algunos productos, el combo cuesta más que por separado.',
    if (preview.profitMin < 0)
      'Con este precio puedes perder hasta ${formatShortMoney(-preview.profitMin)}.',
  ],
];

String missingCostsLabel(int count) => count == 1
    ? 'Falta el costo de 1 producto.'
    : 'Faltan costos de $count productos.';

String partSummary(ComboPartModel part) {
  final pieces = part.quantity == 1 ? '1 pieza' : '${part.quantity} piezas';
  return part.isRequired ? pieces : '$pieces · Opcional';
}

String detailTitle(ComboPartModel part) =>
    part.choices.length == 1 ? part.choices.single.name : part.name;

String choicesLabel(ComboPartModel part) {
  if (part.choices.length == 1) {
    final extraPrice = part.choices.single.extraPrice;
    return extraPrice > 0 ? '+${formatShortMoney(extraPrice)}' : '';
  }
  return [
    for (final choice in part.choices)
      choice.extraPrice > 0
          ? '${choice.name} +${formatShortMoney(choice.extraPrice)}'
          : choice.name,
  ].join(', ');
}
