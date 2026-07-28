package com.kardo.kardo_contact_scanner

import android.os.Bundle
import android.net.Uri
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val ocrChannelName = "com.kardo.kardo_contact_scanner/ocr"

    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ocrChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "recognizeText" -> recognizeText(call, result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun recognizeText(call: MethodCall, result: MethodChannel.Result) {
        val imagePath = call.argument<String>("imagePath")
        if (imagePath.isNullOrBlank()) {
            result.error("invalid_args", "Missing imagePath argument.", null)
            return
        }

        val inputImage = try {
            InputImage.fromFilePath(this, Uri.fromFile(File(imagePath)))
        } catch (error: Exception) {
            result.error(
                "image_load_failed",
                error.localizedMessage ?: "Could not load the selected image for OCR.",
                null,
            )
            return
        }

        val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        recognizer
            .process(inputImage)
            .addOnSuccessListener { recognizedText ->
                val lines = recognizedText.textBlocks.flatMap { block -> block.lines }
                result.success(
                    mapOf(
                        "text" to recognizedText.text.trim(),
                        "lineCount" to lines.size,
                    ),
                )
            }
            .addOnFailureListener { error ->
                result.error(
                    "ocr_failed",
                    error.localizedMessage ?: "Text recognition failed.",
                    null,
                )
            }
            .addOnCompleteListener {
                recognizer.close()
            }
    }
}
