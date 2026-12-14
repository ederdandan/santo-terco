package com.ederssilva.santo_terco

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.view.KeyEvent
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * MainActivity do Santo Terço.
 *
 * Enquanto um terço está ativo (flag vinda do Dart), as teclas de volume
 * são consumidas pelo app: Volume+ avança um passo, Volume- volta um passo,
 * e o volume do sistema NÃO muda. Ao sair do terço, as teclas voltam ao
 * comportamento normal. Com a tela apagada, o volume chega pelo
 * MediaSession do audio_service (volume remoto); esta Activity cobre o
 * caso da tela acesa.
 *
 * Estende AudioServiceActivity (audio_service 0.18.19) para compartilhar
 * o FlutterEngine com o service de mídia; a interceptação de volume
 * continua aqui.
 */
class MainActivity : AudioServiceActivity() {
    private var tercoAtivo = false
    private var canal: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "santo_terco/volume")
        canal?.setMethodCallHandler { call, result ->
            when (call.method) {
                "setAtivo" -> {
                    tercoAtivo = call.argument<Boolean>("ativo") ?: false
                    result.success(null)
                }
                "versaoApp" -> {
                    // Versão real do pacote instalado (versionName do
                    // pubspec/APK), para os Ajustes nunca mostrarem número
                    // fixo desatualizado (bug v1.5.0 mostrando v1.3.0).
                    val v = try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            packageManager.getPackageInfo(
                                packageName,
                                android.content.pm.PackageManager.PackageInfoFlags.of(0)
                            ).versionName
                        } else {
                            @Suppress("DEPRECATION")
                            packageManager.getPackageInfo(packageName, 0).versionName
                        }
                    } catch (_: Exception) {
                        null
                    }
                    result.success(v)
                }
                "bateriaIsenta" -> {
                    val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                    result.success(pm.isIgnoringBatteryOptimizations(packageName))
                }
                "pedirIsencaoBateria" -> {
                    try {
                        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                            data = Uri.parse("package:$packageName")
                        }
                        startActivity(intent)
                    } catch (_: Exception) {
                        try {
                            startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                        } catch (_: Exception) {
                        }
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent): Boolean {
        if (tercoAtivo) {
            when (keyCode) {
                KeyEvent.KEYCODE_VOLUME_UP -> {
                    canal?.invokeMethod("volumeUp", null)
                    return true
                }
                KeyEvent.KEYCODE_VOLUME_DOWN -> {
                    canal?.invokeMethod("volumeDown", null)
                    return true
                }
            }
        }
        return super.onKeyDown(keyCode, event)
    }

    override fun onKeyUp(keyCode: Int, event: KeyEvent): Boolean {
        if (tercoAtivo &&
            (keyCode == KeyEvent.KEYCODE_VOLUME_UP || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN)
        ) {
            return true
        }
        return super.onKeyUp(keyCode, event)
    }
}
