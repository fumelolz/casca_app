import 'package:flutter/services.dart';

final TextInputFormatter quantityInputFormatter =
    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,3}'));
