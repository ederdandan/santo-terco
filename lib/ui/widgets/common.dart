import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../theme/theme.dart';

AppCores coresDe(BuildContext context) {
  // O tema é escolhido pelo índice em Settings; o ThemeData já carrega as
  // cores, mas os widgets precisam dos tokens. Eles são passados via
  // herança através de CoresScope abaixo.
  final scope = _CoresScope.of(context);
  return scope?.cores ?? pergaminho;
}

class _CoresScope extends InheritedWidget {
  final AppCores cores;
  const _CoresScope({required this.cores, required super.child});
  static _CoresScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_CoresScope>();
  @override
  bool updateShouldNotify(_CoresScope old) => cores != old.cores;
}

class CoresScope extends StatelessWidget {
  final AppCores cores;
  final Widget child;
  const CoresScope({super.key, required this.cores, required this.child});
  @override
  Widget build(BuildContext context) => _CoresScope(cores: cores, child: child);
}

/// Ícone desenhado de cada devoção (Material, traço fino) — nada de
/// emoji colorido destoando do bordô/dourado/pergaminho (v1.2.1).
IconData iconeDevocao(String id) {
  switch (id) {
    case 'misericordia':
      return Icons.favorite_border;
    case 'lagrimas':
      return Icons.water_drop_outlined;
    case 'sao_miguel':
      return Icons.shield_outlined;
    case 'sao_jose':
      return Icons.carpenter_outlined;
    case 'santa_teresinha':
      return Icons.local_florist_outlined;
    case 'espirito_santo':
      return Icons.air;
    case 'livre':
      return Icons.menu_book_outlined;
    default:
      return Icons.church_outlined;
  }
}

/// Ícone de devoção dentro de um medalhão dourado, tamanho consistente.
class IconeDevocao extends StatelessWidget {
  final String devocaoId;
  final AppCores cores;
  final double tamanho;
  const IconeDevocao({
    super.key,
    required this.devocaoId,
    required this.cores,
    this.tamanho = 40,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cores.fundo,
        border: Border.all(color: cores.dourado),
      ),
      child: Icon(
        iconeDevocao(devocaoId),
        size: tamanho * 0.55,
        color: cores.douradoTextoPequeno,
      ),
    );
  }
}

/// Cartão de sequência redesenhado (v1.2.1): numeral em Inter tabular
/// (o "0" em Cormorant parecia a letra "o"), rótulo numa linha e os
/// círculos da semana em largura inteira, sem espremer.
class CartaoSequencia extends StatelessWidget {
  final int diasSeguidos;
  final int totalTercos;
  final bool Function(DateTime) rezouNoDia;
  final AppCores cores;
  final VoidCallback? onTap;
  const CartaoSequencia({
    super.key,
    required this.diasSeguidos,
    required this.totalTercos,
    required this.rezouNoDia,
    required this.cores,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final hoje = DateTime.now();
    const letras = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];
    final conteudo = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$diasSeguidos',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: cores.texto,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  diasSeguidos == 1 ? 'dia seguido' : 'dias seguidos',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                '$totalTercos terços',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(7, (i) {
              final d = hoje.subtract(Duration(days: (hoje.weekday % 7) - i));
              final rezou = rezouNoDia(d);
              final ehHoje =
                  d.year == hoje.year &&
                  d.month == hoje.month &&
                  d.day == hoje.day;
              return Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: rezou ? cores.dourado : Colors.transparent,
                        border: Border.all(
                          color: ehHoje ? cores.primaria : cores.dourado,
                          width: ehHoje ? 2 : 1,
                        ),
                      ),
                      child: rezou
                          ? Icon(Icons.check, size: 16, color: cores.fundo)
                          : null,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      letras[i],
                      style: TextStyle(
                        fontSize: 12,
                        color: cores.textoSecundario,
                        fontWeight: ehHoje
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
    return Card(
      child: onTap == null
          ? conteudo
          : InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: conteudo,
            ),
    );
  }
}

/// Medalhão desenhado (sol com cruz), usado no Início e na Conclusão.
class Medalhao extends StatelessWidget {
  final double tamanho;
  final AppCores cores;
  const Medalhao({super.key, this.tamanho = 84, required this.cores});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cores.superficie,
        border: Border.all(color: cores.dourado, width: 2),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.wb_sunny_outlined,
            size: tamanho * 0.62,
            color: cores.dourado,
          ),
          Text(
            '✝',
            style: TextStyle(
              fontSize: tamanho * 0.34,
              color: cores.primaria,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// 5 barras das dezenas no topo.
class BarrasDezenas extends StatelessWidget {
  final int dezenaAtual; // 0..5 (0 = fora das dezenas)
  final AppCores cores;
  const BarrasDezenas({
    super.key,
    required this.dezenaAtual,
    required this.cores,
  });
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (i) {
        final atual = i + 1 == dezenaAtual;
        final feita = i + 1 < dezenaAtual;
        return Container(
          width: 44,
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: atual
                ? cores.primaria
                : feita
                ? cores.dourado
                : cores.borda,
          ),
        );
      }),
    );
  }
}

/// Barrinhas de progresso das seções (5 mistérios, 9 coros, 15/20 do
/// Rosário completo, 7 dores/dons, 24 Glórias).
class BarrasProgresso extends StatelessWidget {
  final int total;
  final int atual; // 1..total, 0 = fora das seções
  final AppCores cores;
  const BarrasProgresso({
    super.key,
    required this.total,
    required this.atual,
    required this.cores,
  });
  @override
  Widget build(BuildContext context) {
    if (total <= 0) return const SizedBox.shrink();
    return Row(
      children: List.generate(total, (i) {
        final n = i + 1;
        return Expanded(
          child: Container(
            height: 6,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              color: n == atual
                  ? cores.primaria
                  : n < atual
                  ? cores.dourado
                  : cores.borda,
            ),
          ),
        );
      }),
    );
  }
}

/// Segmentos das contas da seção (10 Ave-Marias, 7 contas, 3, 24...).
class SegmentosContas extends StatelessWidget {
  final int contaAtual;
  final int totalContas;
  final AppCores cores;
  const SegmentosContas({
    super.key,
    required this.contaAtual,
    this.totalContas = 10,
    required this.cores,
  });
  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(totalContas, (i) {
        final n = i + 1;
        final atual = n == contaAtual;
        final feita = n < contaAtual;
        return Expanded(
          child: Container(
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: atual
                  ? cores.primaria
                  : feita
                  ? cores.dourado
                  : cores.borda,
            ),
          ),
        );
      }),
    );
  }
}

/// Imagem do mistério com legenda e pontos de página.
class ImagemMisterio extends StatelessWidget {
  final ImagemInfo? imagem;
  final String? tituloObra;
  final int indiceImagem; // 0..2
  final int totalImagens;
  final AppCores cores;
  final double altura;
  final VoidCallback? onTap;
  const ImagemMisterio({
    super.key,
    required this.imagem,
    this.tituloObra,
    required this.indiceImagem,
    required this.totalImagens,
    required this.cores,
    this.altura = 260,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final conteudo = ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: altura,
        width: double.infinity,
        color: cores.fundo,
        child: imagem == null
            ? _placeholderGrande()
            : Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/${imagem!.arquivo}',
                    fit: BoxFit.cover,
                    // Decodifica perto do tamanho exibido, não nos
                    // 1080px do arquivo (memória e fluidez, v1.2.0).
                    cacheWidth:
                        (MediaQuery.sizeOf(context).width *
                                MediaQuery.devicePixelRatioOf(context))
                            .round()
                            .clamp(600, 1200),
                    alignment: Alignment(
                      imagem!.focalX * 2 - 1,
                      imagem!.focalY * 2 - 1,
                    ),
                    errorBuilder: (_, __, ___) => _placeholderGrande(),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      color: Colors.black.withValues(alpha: 0.72),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Imagem ${indiceImagem + 1} de $totalImagens',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ),
                          Row(
                            children: List.generate(totalImagens, (i) {
                              return Container(
                                width: i == indiceImagem ? 16 : 8,
                                height: 8,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  color: i == indiceImagem
                                      ? Colors.white
                                      : Colors.white54,
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
    if (onTap == null) return conteudo;
    return GestureDetector(onTap: onTap, child: conteudo);
  }

  Widget _placeholderGrande() {
    return Container(
      color: cores.fundo,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.church_outlined, size: 56, color: cores.dourado),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              tituloObra ?? 'Mistério',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cormorant Garamond',
                fontSize: 20,
                color: cores.texto,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge do modo no topo das telas do terço.
class BadgeModo extends StatelessWidget {
  final String texto;
  final AppCores cores;
  final VoidCallback? onTap;
  final IconData icone;
  const BadgeModo({
    super.key,
    required this.texto,
    required this.cores,
    this.onTap,
    this.icone = Icons.volume_up,
  });
  @override
  Widget build(BuildContext context) {
    final pill = Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cores.superficie,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cores.borda),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 16, color: cores.douradoTextoPequeno),
          const SizedBox(width: 6),
          Text(
            texto,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: cores.texto,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return pill;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: pill,
    );
  }
}

/// Rodapé de controles do terço: voltar, avançar, lua (modo bolso).
class RodapeTerco extends StatelessWidget {
  final AppCores cores;
  final VoidCallback onVoltar;
  final VoidCallback onAvancar;
  final VoidCallback onBolso;
  final bool ultimoPasso;
  const RodapeTerco({
    super.key,
    required this.cores,
    required this.onVoltar,
    required this.onAvancar,
    required this.onBolso,
    this.ultimoPasso = false,
  });
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 56,
          height: 56,
          child: OutlinedButton(
            onPressed: onVoltar,
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              side: BorderSide(color: cores.borda),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Icon(Icons.chevron_left, color: cores.texto),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: onAvancar,
            child: Text(ultimoPasso ? 'Concluir' : 'Avançar'),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 56,
          height: 56,
          child: ElevatedButton(
            onPressed: onBolso,
            style: ElevatedButton.styleFrom(
              backgroundColor: cores.texto,
              foregroundColor: cores.fundo,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Icon(Icons.dark_mode),
          ),
        ),
      ],
    );
  }
}
