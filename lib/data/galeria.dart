import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';
import 'repository.dart';

/// Uma imagem adicionada pelo usuário (arquivo copiado para o app).
class ImagemUsuario {
  final String id;
  final String caminho; // caminho absoluto no armazenamento do app
  final String titulo;
  final DateTime adicionadaEm;
  const ImagemUsuario({
    required this.id,
    required this.caminho,
    required this.titulo,
    required this.adicionadaEm,
  });
  Map<String, dynamic> toJson() => {
        'id': id,
        'caminho': caminho,
        'titulo': titulo,
        'adicionadaEm': adicionadaEm.toIso8601String(),
      };
  factory ImagemUsuario.fromJson(Map<String, dynamic> j) => ImagemUsuario(
        id: j['id'] as String,
        caminho: j['caminho'] as String,
        titulo: (j['titulo'] ?? 'Minha imagem') as String,
        adicionadaEm:
            DateTime.tryParse(j['adicionadaEm'] as String? ?? '') ??
                DateTime.now(),
      );
}

/// Regra do Eder, sem exceção: imagem que vem com o app NÃO pode ser
/// deletada. Só as imagens adicionadas pelo usuário podem.
bool podeDeletarImagem({required bool imagemDoApp}) => !imagemDoApp;

/// Galeria: imagens do app (somente leitura) + imagens do usuário.
class GaleriaStore extends ChangeNotifier {
  static final GaleriaStore instance = GaleriaStore._();
  GaleriaStore._();

  List<ImagemUsuario> minhas = [];
  bool _carregado = false;

  /// Imagens que vêm com o app. Nunca deletáveis.
  List<ImagemInfo> get imagensDoApp => Repository.instance.imagensDoApp;

  Future<void> load() async {
    if (_carregado) return;
    _carregado = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('galeria_usuario');
      if (raw != null) {
        minhas = (jsonDecode(raw) as List)
            .map((e) => ImagemUsuario.fromJson(e as Map<String, dynamic>))
            .where((i) => File(i.caminho).existsSync())
            .toList();
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _salvar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'galeria_usuario', jsonEncode(minhas.map((e) => e.toJson()).toList()));
  }

  /// Copia a imagem escolhida para o armazenamento do app e registra.
  Future<ImagemUsuario> adicionar(String caminhoOrigem,
      {String? titulo}) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/galeria');
    if (!await dir.exists()) await dir.create(recursive: true);
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final ext = caminhoOrigem.contains('.')
        ? caminhoOrigem.split('.').last.toLowerCase()
        : 'jpg';
    final destino = '${dir.path}/$id.$ext';
    await File(caminhoOrigem).copy(destino);
    final imagem = ImagemUsuario(
      id: id,
      caminho: destino,
      titulo: titulo ?? 'Minha imagem',
      adicionadaEm: DateTime.now(),
    );
    minhas = [...minhas, imagem];
    await _salvar();
    notifyListeners();
    return imagem;
  }

  /// Deleta uma imagem DO USUÁRIO (arquivo + registro).
  /// Retorna false — e não apaga nada — se o id não for de uma imagem do
  /// usuário. Imagens do app não têm caminho de exclusão.
  Future<bool> deletar(String id) async {
    final i = minhas.indexWhere((e) => e.id == id);
    if (i < 0) return false;
    if (!podeDeletarImagem(imagemDoApp: false)) return false;
    final imagem = minhas[i];
    minhas = [...minhas]..removeAt(i);
    try {
      final f = File(imagem.caminho);
      if (await f.exists()) await f.delete();
    } catch (_) {}
    await _salvar();
    notifyListeners();
    return true;
  }
}
