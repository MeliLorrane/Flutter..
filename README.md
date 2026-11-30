# Compras — Lista de compras com SQLite (Flutter)

Aplicativo Android desenvolvido para a disciplina **Desenvolvimento para Dispositivos Móveis — 2026** (Aula 15: tutorial integrador). É uma lista de compras com banco SQLite local, sincronização simulada com um servidor, navegação declarativa, ligação profunda e integração nativa em Kotlin.

> **Autoria:** _Lorrane Medeiros Lima — Matrícula: 242016600024 (editar aqui e em `lib/config/identidade.dart`)

## Capturas de tela

> Substituir os arquivos abaixo por prints reais do app em execução (pasta `docs/`).

| Lista de itens | Novo item | Tela "Sobre" |
|---|---|---|
| ![Lista](docs/lista.png) | ![Formulário](docs/formulario.png) | ![Sobre](docs/sobre.png) |

## Download do APK

O APK de release é compilado automaticamente pelo GitHub Actions a cada push na branch `main` e publicado na aba **[Releases](../../releases)** deste repositório. Para instalar: baixar o `.apk` no celular, abrir e permitir "Instalar apps desconhecidos" quando solicitado.

## Funcionalidades

- Cadastro de itens (nome, categoria, quantidade, observação) com validação;
- Marcar como comprado e excluir arrastando o cartão;
- Edição em tela própria, com confirmação ao descartar alterações (`PopScope`);
- Persistência em SQLite no aparelho;
- Envio a servidor **simulado** com nova tentativa (backoff exponencial + jitter) e indicação de itens pendentes;
- Aviso de ausência de rede e sincronização automática quando a conexão volta;
- Ligação profunda: `compras://app/item/<id>` abre o item correspondente;
- Tela "Sobre": autoria, dados do aparelho (via `MethodChannel` em Kotlin) e data de criação do banco;
- Grade responsiva de 1, 2 ou 3 colunas (pontos de quebra de 600 e 840 dp), tema claro/escuro.

## Arquitetura

O aplicativo usa **arquitetura em camadas** com a regra de dependência apontando para o domínio:

```text
┌────────────────────── Apresentação ──────────────────────┐
│ telas e componentes (widgets), rotas (go_router)          │
│ providers.dart: estado (Riverpod) + montagem dependências │
└──────────────┬────────────────────────────────────────────┘
               │ usa
┌──────────────▼────────────────────────────────────────────┐
│ Domínio: Item, regras (validação, ordenação, resumo),     │
│          contrato ItemRepository                          │
└──────────────▲────────────────────────────────────────────┘
               │ implementa
┌──────────────┴────────────────────────────────────────────┐
│ Dados: SQLite, servidor simulado, sincronizador,          │
│        canal de plataforma (Kotlin)                       │
└───────────────────────────────────────────────────────────┘
```

| Camada | Pasta | Responsabilidade |
|---|---|---|
| Domínio | `lib/dominio/` | Entidade imutável `Item`, regras puras e o contrato `ItemRepository`. Não importa Flutter nem SQLite, portanto é testável com Dart puro. |
| Dados | `lib/dados/` | `ItemRepositorySqlite` (implementa o contrato), `BancoDeDados` (esquema e abertura), `item_mapper` (Item ↔ linha), `Sincronizador`, `ServicoRemotoSimulado`, `comNovaTentativa` e `DispositivoNativo` (lado Dart do canal). |
| Apresentação | `lib/apresentacao/` | Telas, componentes, rotas e `providers.dart`, o único arquivo que conhece as classes concretas (*composition root*). |

**Decisões principais**

- **Inversão de dependência:** o domínio declara `ItemRepository`; o SQLite o implementa. Nos testes, o repositório é trocado por uma versão em memória via `ProviderScope.overrides`.
- **Gerenciamento de estado:** Riverpod (`AsyncNotifier` para a lista, `Notifier` para a sincronização, `StreamProvider` para a conectividade); a UI trata `loading/error/data` com `AsyncValue.when`.
- **Persistência:** tabela `itens` com restrições (`NOT NULL`, `CHECK` de quantidade 1–99) e índice em `sincronizado`; tabela `metadados` guarda a data de criação do banco.
- **Sincronização:** cada item pendente é enviado de forma independente; só é marcado como enviado se não foi alterado durante o envio (concorrência otimista por `atualizado_em`).
- **Navegação:** `go_router` com rotas filhas de `/`, de modo que "voltar" após uma ligação profunda leva à lista.
- **Integração nativa:** `MethodChannel('compras/dispositivo')` com implementação em `MainActivity.kt`.

## Estrutura

```text
lib/
├── main.dart · app.dart
├── config/identidade.dart
├── dominio/        item.dart · regras_item.dart · item_repository.dart
├── dados/          local/ · remoto/ · plataforma/ · sincronizador.dart
└── apresentacao/   providers.dart · rotas.dart · telas/ · componentes/
test/               domínio · dados (SQLite em memória) · interface
tool/               preparar_android.py · MainActivity.kt.tmpl
.github/workflows/  build-apk.yml
```

## Como executar localmente

```powershell
flutter create --org br.com.equipeexemplo --platforms android --project-name compras tmp_gen
# copie tmp_gen/android para ./android e aplique as alterações do tutorial:
python tool/preparar_android.py .
flutter pub get
flutter run
```

Testes: `flutter analyze` e `flutter test`.

## Build automático do APK

O workflow `.github/workflows/build-apk.yml` gera a pasta `android/` com `flutter create`, aplica o manifesto (nome, ligação profunda) e o `MainActivity.kt` com `tool/preparar_android.py`, executa análise e testes, compila `flutter build apk --release` e anexa o APK a uma Release. O `applicationId` é definido pela variável `ORG` no topo do workflow.

> O APK de release usa a chave de depuração padrão do `flutter create` (suficiente para instalar e testar; não serve para a Google Play).
