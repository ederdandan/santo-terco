import 'package:flutter/material.dart';
import '../../data/repository.dart';
import '../../engine/terco.dart';
import '../widgets/visualizador.dart';

/// Imagem em tela cheia durante a oração (modo contemplação).
/// v1.2.0: dá para deslizar / usar as setas entre as imagens da dezena
/// atual — navegar na foto NÃO avança nem volta a Ave-Maria; ao fechar,
/// volta para a imagem da conta atual. O volume continua avançando a
/// oração por trás (canal nativo ativo durante o terço).
class ImagemCheiaScreen extends StatelessWidget {
  const ImagemCheiaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = TercoController.instance;
    final passo = c.passos.isEmpty ? null : c.passoAtual;
    final misterioId = passo?.misterioId;
    final lista = misterioId == null
        ? const []
        : Repository.instance.imagensDe(misterioId);
    if (passo == null || lista.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const Expanded(
                child: Center(
                  child: Icon(Icons.church_outlined,
                      size: 120, color: Colors.white54),
                ),
              ),
            ],
          ),
        ),
      );
    }
    // Mesma ordem da rotação da dezena (1ª fixa, demais embaralhadas).
    final ordem = c.ordemImagens[misterioId] ??
        List.generate(lista.length, (i) => i);
    final itens = [
      for (final idx in ordem)
        if (idx >= 0 && idx < lista.length)
          ItemVisualizador.doApp(lista[idx]),
    ];
    final misterio = Repository.instance.misterioPorId(misterioId!);
    return VisualizadorImagens(
      itens: itens,
      indiceInicial: c.indiceImagemAtual().clamp(0, itens.length - 1),
      rotuloTopo: misterio?.titulo ??
          (passo.conta > 0 ? 'Conta ${passo.conta} de ${passo.totalContas}' : null),
    );
  }
}
