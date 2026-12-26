import 'package:flutter/widgets.dart';

import 'rtl_screens.dart';

/// Goldens are made on macOS; refresh them with `--update-goldens`.
void main() => rtlScreenTests(const Size(390, 844), goldens: true);
