import 'package:flutter/material.dart';
import '../../data/repository.dart';
import '../../engine/terco.dart';
import '../widgets/common.dart';

/// Imagem em tela cheia (modo contemplação): só o contador por cima.
/// O volume continua avançando (canal nativo ativo durante o terço).
class ImagemCheiaScreen extends StatelessWidget {
  const ImagemCheiaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final c = TercoController.instance;
    final img = c.imagemAtual();
    final passo = c.passos.isEmpty ? null : c.passoAtual;
    final misterio = passo?.misterioId == null
        ? null
        : Repository.instance.misterioPorId(passo!.misterioId!);
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: img == null
                  ? Icon(Icons.church_outlined,
                      size: 120, color: cores.dourado)
                  : Image.asset(
                      'assets/${img.arquivo}',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Icon(
                          Icons.church_outlined,
                          size: 120,
                          color: cores.dourado),
                    ),
            ),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  if (passo != null && passo.conta > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text('${passo.conta} / 10',
                          style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'Cormorant Garamond',
                              fontSize: 20,
                              fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
            ),
            if (img != null || misterio != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.black54,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (misterio != null)
                        Text(misterio.titulo,
                            style: const TextStyle(
                                color: Colors.white,
                                fontFamily: 'Cormorant Garamond',
                                fontSize: 22,
                                fontWeight: FontWeight.w600)),
                      if (img != null)
                        Text(
                            '${img.obra} · ${img.artista}${img.ano == null ? '' : ' · ${img.ano}'}',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 13)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
