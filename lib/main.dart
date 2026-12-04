import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const LivrariaApp());
}

const String baseUrl = 'http://10.0.2.2:3000/livros';

class Livro {
  final dynamic id;
  final String titulo;
  final String autor;
  final int ano;

  Livro({this.id, required this.titulo, required this.autor, required this.ano});

  factory Livro.fromJson(Map<String, dynamic> json) {
    return Livro(
      id: json['id'],
      titulo: json['titulo'] ?? '',
      autor: json['autor'] ?? '',
      ano: json['ano'] is int
          ? json['ano']
          : int.tryParse(json['ano'].toString()) ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'titulo': titulo,
        'autor': autor,
        'ano': ano,
      };
}

class LivroService {
  static const _headers = {'Content-Type': 'application/json'};

  Future<List<Livro>> listar() async {
    final resp = await http.get(Uri.parse(baseUrl));
    _verificar(resp, 'listar');
    final List dados = jsonDecode(resp.body);
    return dados.map((e) => Livro.fromJson(e)).toList();
  }

  Future<void> cadastrar(Livro livro) async {
    final resp = await http.post(
      Uri.parse(baseUrl),
      headers: _headers,
      body: jsonEncode(livro.toJson()),
    );
    _verificar(resp, 'cadastrar');
  }

  Future<void> atualizar(Livro livro) async {
    final resp = await http.put(
      Uri.parse('$baseUrl/${livro.id}'),
      headers: _headers,
      body: jsonEncode(livro.toJson()),
    );
    _verificar(resp, 'atualizar');
  }

  Future<void> excluir(dynamic id) async {
    final resp = await http.delete(Uri.parse('$baseUrl/$id'));
    _verificar(resp, 'excluir');
  }

  void _verificar(http.Response resp, String operacao) {
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Falha ao $operacao (HTTP ${resp.statusCode})');
    }
  }
}

class LivrariaApp extends StatelessWidget {
  const LivrariaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Livraria',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const ListaLivrosPage(),
    );
  }
}

class ListaLivrosPage extends StatefulWidget {
  const ListaLivrosPage({super.key});

  @override
  State<ListaLivrosPage> createState() => _ListaLivrosPageState();
}

class _ListaLivrosPageState extends State<ListaLivrosPage> {
  final _service = LivroService();
  List<Livro> _livros = [];
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final lista = await _service.listar();
      setState(() => _livros = lista);
    } catch (e) {
      setState(() => _erro = 'Não foi possível carregar os livros.\n$e');
    } finally {
      setState(() => _carregando = false);
    }
  }

  Future<void> _adicionar() async {
    final novo = await Navigator.push<Livro>(
      context,
      MaterialPageRoute(builder: (_) => const FormularioLivroPage()),
    );
    if (novo == null) return;
    await _executar(() => _service.cadastrar(novo), 'Livro cadastrado');
  }

  Future<void> _editar(Livro livro) async {
    final editado = await Navigator.push<Livro>(
      context,
      MaterialPageRoute(builder: (_) => FormularioLivroPage(livro: livro)),
    );
    if (editado == null) return;
    await _executar(() => _service.atualizar(editado), 'Livro atualizado');
  }

  Future<void> _excluir(Livro livro) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir livro'),
        content: Text('Deseja excluir "${livro.titulo}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    await _executar(() => _service.excluir(livro.id), 'Livro excluído');
  }

  Future<void> _executar(Future<void> Function() acao, String sucesso) async {
    try {
      await acao();
      _mensagem(sucesso);
    } catch (e) {
      _mensagem('Erro: $e', erro: true);
    }
    await _carregar();
  }

  void _mensagem(String texto, {bool erro = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(texto),
        backgroundColor: erro ? Colors.red : null,
      ));
  }

  Widget _corpo() {
    if (_carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erro != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(_erro!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _carregar,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }
    if (_livros.isEmpty) {
      return const Center(child: Text('Nenhum livro cadastrado'));
    }
    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView.separated(
        itemCount: _livros.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final livro = _livros[index];
          return ListTile(
            leading: const Icon(Icons.book),
            title: Text(livro.titulo),
            subtitle: Text('Autor: ${livro.autor}\nAno: ${livro.ano}'),
            isThreeLine: true,
            onTap: () => _editar(livro),
            trailing: IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _excluir(livro),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Livraria'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _carregar),
        ],
      ),
      body: _corpo(),
      floatingActionButton: FloatingActionButton(
        onPressed: _adicionar,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class FormularioLivroPage extends StatefulWidget {
  final Livro? livro;

  const FormularioLivroPage({super.key, this.livro});

  @override
  State<FormularioLivroPage> createState() => _FormularioLivroPageState();
}

class _FormularioLivroPageState extends State<FormularioLivroPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _tituloCtrl;
  late final TextEditingController _autorCtrl;
  late final TextEditingController _anoCtrl;

  @override
  void initState() {
    super.initState();
    _tituloCtrl = TextEditingController(text: widget.livro?.titulo ?? '');
    _autorCtrl = TextEditingController(text: widget.livro?.autor ?? '');
    _anoCtrl = TextEditingController(text: widget.livro?.ano.toString() ?? '');
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _autorCtrl.dispose();
    _anoCtrl.dispose();
    super.dispose();
  }

  String? _obrigatorio(String? v, String campo) {
    if (v == null || v.trim().isEmpty) return 'Informe o $campo';
    return null;
  }

  String? _validarAno(String? v) {
    if (v == null || v.trim().isEmpty) return 'Informe o ano';
    final ano = int.tryParse(v.trim());
    if (ano == null) return 'O ano deve ser um número inteiro';
    return null;
  }

  void _salvar() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      Livro(
        id: widget.livro?.id,
        titulo: _tituloCtrl.text.trim(),
        autor: _autorCtrl.text.trim(),
        ano: int.parse(_anoCtrl.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editando = widget.livro != null;
    return Scaffold(
      appBar: AppBar(title: Text(editando ? 'Editar livro' : 'Novo livro')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _tituloCtrl,
                decoration: const InputDecoration(
                    labelText: 'Título', border: OutlineInputBorder()),
                validator: (v) => _obrigatorio(v, 'título'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _autorCtrl,
                decoration: const InputDecoration(
                    labelText: 'Autor', border: OutlineInputBorder()),
                validator: (v) => _obrigatorio(v, 'autor'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _anoCtrl,
                decoration: const InputDecoration(
                    labelText: 'Ano', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
                validator: _validarAno,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _salvar,
                icon: const Icon(Icons.save),
                label: const Text('Salvar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
