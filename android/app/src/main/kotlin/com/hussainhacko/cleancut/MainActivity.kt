package com.hussainhacko.cleancut

import android.content.Intent
import android.os.Bundle
import android.view.View
import com.hussainhacko.cleancut.engine.EngineFlutterApi
import com.hussainhacko.cleancut.engine.EngineHost
import com.hussainhacko.cleancut.engine.EngineHostApi
import com.hussainhacko.cleancut.media.MediaPicker
import com.hussainhacko.cleancut.media.MediaPickerHostApi
import com.hussainhacko.cleancut.voice.VoiceRecorder
import com.hussainhacko.cleancut.voice.VoiceRecorderFlutterApi
import com.hussainhacko.cleancut.voice.VoiceRecorderHostApi
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var mediaPicker: MediaPicker? = null
    private var voiceRecorder: VoiceRecorder? = null
    private var engine: EngineHost? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // After any key input (hardware/Bluetooth keyboard, emulator
        // keyboard, adb key events) Android draws its default focus highlight,
        // a green ring around the whole focused FlutterView, and a touch does
        // not clear it. Flutter draws its own focus indicators, so turn it off.
        findViewById<View>(FLUTTER_VIEW_ID)?.defaultFocusHighlightEnabled = false
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val picker = MediaPicker(this)
        mediaPicker = picker
        MediaPickerHostApi.setUp(messenger, picker)

        val recorder = VoiceRecorder(this, VoiceRecorderFlutterApi(messenger))
        voiceRecorder = recorder
        VoiceRecorderHostApi.setUp(messenger, recorder)

        val host = EngineHost(applicationContext, flutterEngine.renderer, EngineFlutterApi(messenger))
        engine = host
        EngineHostApi.setUp(messenger, host)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MediaPickerHostApi.setUp(messenger, null)
        VoiceRecorderHostApi.setUp(messenger, null)
        EngineHostApi.setUp(messenger, null)
        engine?.dispose()
        engine = null
        voiceRecorder?.dispose()
        voiceRecorder = null
        mediaPicker?.dispose()
        mediaPicker = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    @Deprecated("FlutterActivity has no ActivityResult registry")
    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (mediaPicker?.onActivityResult(requestCode, resultCode, data) != true) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (voiceRecorder?.onRequestPermissionsResult(requestCode, permissions, grantResults) != true) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        }
    }
}
