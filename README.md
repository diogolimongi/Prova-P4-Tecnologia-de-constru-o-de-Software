# Prova P4 — Tecnologia de Construção de Software

Aplicativo de livraria em Flutter com operações CRUD de livros por meio de uma API REST.

## Funcionalidades

- Listar, cadastrar, editar e excluir livros.
- Validar título, autor e ano.

## Execução

Requisitos: Flutter SDK, Node.js e emulador Android.

Este repositório contém os arquivos da atividade, não a estrutura completa gerada pelo Flutter. Para executar, crie um projeto com `flutter create livraria`, copie `lib/main.dart`, `pubspec.yaml` e `db.json` para os respectivos locais no projeto e execute:

```sh
flutter pub get
npx json-server db.json --port 3000
```

Em outro terminal, execute `flutter run` com o emulador Android iniciado. A API é acessada em `http://10.0.2.2:3000/livros`.
