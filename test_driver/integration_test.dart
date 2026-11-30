import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Recebe cada captura de tela do emulador e grava em docs/<nome>.png.
Future<void> main() => integrationDriver(
  onScreenshot: (nome, bytes, [args]) async {
    final arquivo = File('docs/$nome.png');
    await arquivo.create(recursive: true);
    await arquivo.writeAsBytes(bytes);
    return true;
  },
);
