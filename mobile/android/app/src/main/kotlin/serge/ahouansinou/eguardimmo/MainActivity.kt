package serge.ahouansinou.eguardimmo

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PdfRendererChannel(applicationContext).register(flutterEngine.dartExecutor.binaryMessenger)
    }
}
