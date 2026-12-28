import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'features/v3/comu/tema.dart';

void main() {
  registraLlicenciaPoppins();
  runApp(const ProviderScope(child: App()));
}
