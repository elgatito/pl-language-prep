package com.pltestprep.pl_test_prep

import android.content.Intent
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Live transcription of oral turns with the system recognizer; the Dart side
// is lib/speech/live_stt.dart. One utterance per "listen" call.
class MainActivity : FlutterActivity() {
    private var recognizer: SpeechRecognizer? = null
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pl.prep/live_stt")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "available" -> result.success(SpeechRecognizer.isRecognitionAvailable(this))
                    "listen" -> listen(
                        call.argument<String>("locale") ?: "pl-PL",
                        call.argument<Boolean>("preferOffline") ?: true,
                        result,
                    )
                    "stop" -> { recognizer?.stopListening(); result.success(null) }
                    "cancel" -> { recognizer?.cancel(); finish("cancelled"); result.success(null) }
                    else -> result.notImplemented()
                }
            }
    }

    private fun listen(locale: String, preferOffline: Boolean, result: MethodChannel.Result) {
        if (pending != null) return result.error("busy", "already listening", null)
        if (!SpeechRecognizer.isRecognitionAvailable(this)) {
            return result.error("unavailable", "no recognition service", null)
        }
        pending = result
        val r = SpeechRecognizer.createSpeechRecognizer(this)
        recognizer = r
        r.setRecognitionListener(object : RecognitionListener {
            override fun onResults(results: Bundle?) {
                val best = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                    ?.firstOrNull() ?: ""
                finish(null, best)
            }
            override fun onError(error: Int) = finish(codeOf(error))
            override fun onReadyForSpeech(p: Bundle?) {}
            override fun onBeginningOfSpeech() {}
            override fun onRmsChanged(v: Float) {}
            override fun onBufferReceived(b: ByteArray?) {}
            override fun onEndOfSpeech() {}
            override fun onPartialResults(p: Bundle?) {}
            override fun onEvent(t: Int, p: Bundle?) {}
        })
        r.startListening(Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, preferOffline)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, false)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
            putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, packageName)
            // A thinking candidate pauses; recognizers honour this only roughly.
            putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 4000L)
        })
    }

    private fun codeOf(error: Int) = when (error) {
        SpeechRecognizer.ERROR_NO_MATCH -> "no_match"
        SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "speech_timeout"
        SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT,
        SpeechRecognizer.ERROR_SERVER -> "network"
        SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> "busy"
        SpeechRecognizer.ERROR_AUDIO -> "audio"
        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "permission"
        SpeechRecognizer.ERROR_CLIENT -> "cancelled"
        else -> "error_$error" // includes ERROR_LANGUAGE_* on API 33+
    }

    // Ends the pending listen with a transcript or an error code.
    private fun finish(code: String?, text: String = "") {
        recognizer?.destroy()
        recognizer = null
        val p = pending ?: return
        pending = null
        if (code == null) p.success(text) else p.error(code, code, null)
    }

    override fun onDestroy() {
        recognizer?.destroy()
        super.onDestroy()
    }
}
