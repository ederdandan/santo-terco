import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../widgets/common.dart';
import '../../tv/tv_receptor.dart';

/// Conectar à TV (v1.4.0): pareia com a página receptora aberta no
/// navegador da Smart TV (https://ederdandan.github.io/santo-terco/),
/// escaneando o QR code da TV ou digitando o código de 6 dígitos.
/// Com a TV conectada, ela apresenta a pintura e as contas por conta
/// própria — a tela do celular pode apagar.
class ConectarTvScreen extends StatefulWidget {
  const ConectarTvScreen({super.key});

  @override
  State<ConectarTvScreen> createState() => _ConectarTvScreenState();
}

class _ConectarTvScreenState extends State<ConectarTvScreen> {
  final _tv = TvReceptor.instance;
  final _campo = TextEditingController();

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  Future<void> _conectarComCodigo(String codigo) async {
    final ok = await _tv.conectar(codigo);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'TV conectada. Pode apagar a tela do celular e avançar no volume.',
          ),
        ),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _escanear() async {
    // A câmera é pedida só aqui, só para ler o QR da TV. Nenhuma imagem
    // é salva ou enviada. Se negar, a digitação manual continua valendo.
    final status = await Permission.camera.request();
    if (!mounted) return;
    if (!status.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sem a câmera, é só digitar o código de 6 dígitos da TV.',
          ),
        ),
      );
      return;
    }
    final codigo = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _EscanearQrScreen()),
    );
    if (codigo != null && mounted) {
      _campo.text = codigo;
      await _conectarComCodigo(codigo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    return Scaffold(
      appBar: AppBar(title: const Text('CONECTAR À TV')),
      body: AnimatedBuilder(
        animation: _tv,
        builder: (context, _) {
          final conectando = _tv.estado == EstadoTv.conectando;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Icon(Icons.tv, size: 56, color: cores.primaria),
              const SizedBox(height: 12),
              Text(
                'Reze com a pintura na TV',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Na Smart TV, abra o navegador e entre em\n'
                'ederdandan.github.io/santo-terco\n'
                'A TV mostra um QR code e um código de 6 dígitos. '
                'Pareie aqui e ela apresenta a pintura e as contas — '
                'a tela do celular pode apagar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: cores.textoSecundario, height: 1.45),
              ),
              const SizedBox(height: 24),
              if (_tv.conectado) ...[
                Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.check_circle,
                      color: cores.primaria,
                    ),
                    title: Text('TV conectada · código ${_tv.codigo}'),
                    subtitle: const Text(
                      'Avance no volume, mesmo com a tela apagada.',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _tv.desconectar(),
                  icon: const Icon(Icons.tv_off),
                  label: const Text('Desconectar da TV'),
                ),
              ] else ...[
                FilledButton.icon(
                  onPressed: conectando ? null : _escanear,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Escanear QR code da TV'),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'ou digite o código',
                        style: TextStyle(color: cores.textoSecundario),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _campo,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 7,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d ]')),
                  ],
                  style: const TextStyle(
                    fontSize: 30,
                    letterSpacing: 6,
                    fontFamily: 'Inter',
                  ),
                  decoration: const InputDecoration(
                    hintText: '483 920',
                    counterText: '',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: _conectarComCodigo,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: conectando
                      ? null
                      : () => _conectarComCodigo(_campo.text),
                  child: Text(
                    conectando ? 'Conectando…' : 'Conectar com o código',
                  ),
                ),
              ],
              if (_tv.estado == EstadoTv.erro && _tv.mensagemErro != null) ...[
                const SizedBox(height: 16),
                Text(
                  _tv.mensagemErro!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              Text(
                'Esse modo usa a internet dos dois aparelhos. '
                'Sem a TV, o app continua 100% offline para rezar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: cores.textoSecundario, fontSize: 13),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Câmera para ler o QR da TV. Só aceita o formato do Santo Terço;
/// QR de outro app mostra aviso e continua escaneando.
class _EscanearQrScreen extends StatefulWidget {
  const _EscanearQrScreen();

  @override
  State<_EscanearQrScreen> createState() => _EscanearQrScreenState();
}

class _EscanearQrScreenState extends State<_EscanearQrScreen> {
  final _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _lido = false;
  String? _aviso;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  void _aoDetectar(BarcodeCapture captura) {
    if (_lido) return;
    for (final codigo in captura.barcodes) {
      final valor = codigo.rawValue;
      if (valor == null) continue;
      final pareamento = codigoDoQr(valor);
      if (pareamento != null) {
        _lido = true;
        Navigator.pop(context, pareamento);
        return;
      }
      setState(
        () => _aviso =
            'Esse QR não é o da TV do Santo Terço. '
            'Aponte para o QR code na tela da TV.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ESCANEAR QR DA TV')),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(controller: _scanner, onDetect: _aoDetectar),
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFD4AF37), width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 32,
            child: Text(
              _aviso ?? 'Aponte a câmera para o QR code na tela da TV.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                shadows: [Shadow(color: Colors.black, blurRadius: 10)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
