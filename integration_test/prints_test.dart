import 'package:compras/app.dart';
import 'package:compras/apresentacao/providers.dart';
import 'package:compras/dados/remoto/servico_remoto_simulado.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Percorre o aplicativo real no emulador (SQLite e canal Kotlin reais) e
/// salva capturas de tela em docs/ por meio de test_driver/integration_test.dart.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('captura as telas principais', (tester) async {
    await binding.convertFlutterSurfaceToImage();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // Servidor sem falhas, para a captura mostrar itens enviados.
          servicoRemotoProvider.overrideWithValue(
            ServicoRemotoSimulado(taxaDeFalha: 0),
          ),
          conectividadeProvider.overrideWith((ref) => Stream.value(true)),
        ],
        child: const AppCompras(),
      ),
    );
    await tester.pumpAndSettle();
    await binding.takeScreenshot('lista_vazia');

    Future<void> adicionar(String nome, {bool captura = false}) async {
      await tester.tap(find.text('Novo item'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, nome);
      await tester.pumpAndSettle();
      if (captura) await binding.takeScreenshot('formulario');
      await tester.tap(find.text('Adicionar à lista'));
      await tester.pumpAndSettle();
    }

    await adicionar('Arroz', captura: true);
    await adicionar('Feijão');
    await adicionar('Alface');
    await adicionar('Sabão em pó');

    // Marca um item como comprado.
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await binding.takeScreenshot('lista');

    // Sincroniza (servidor simulado sem falhas) e aguarda o término.
    await tester.tap(find.byTooltip('Enviar alterações'));
    await tester.pump(const Duration(seconds: 1));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.pumpAndSettle();
    await binding.takeScreenshot('lista_sincronizada');

    await tester.tap(find.byTooltip('Sobre o aplicativo'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('sobre');
  });
}
