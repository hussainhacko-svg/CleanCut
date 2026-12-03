package com.hussainhacko.cleancut.voice

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.media.MediaMetadataRetriever
import android.media.MediaRecorder
import android.os.Build
import android.os.SystemClock
import android.util.Log
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import kotlin.math.sqrt

/**
 * Native Android microphone voiceover recorder (Phase 9).
 *
 * Handles `RECORD_AUDIO` runtime permission and records mono 48 kHz AAC `.m4a`
 * files via [MediaRecorder], streaming normalized mic amplitude levels back to
 * Flutter at ~20 Hz.
 */
class VoiceRecorder(
    private val activity: Activity,
    private val flutterApi: VoiceRecorderFlutterApi,
) : VoiceRecorderHostApi {
    private val scope: CoroutineScope = MainScope()
    private var pendingPermission: CompletableDeferred<Boolean>? = null
    private var recorder: MediaRecorder? = null
    private var outputFile: File? = null
    private var startedAtMs: Long = 0L
    private var meterJob: Job? = null

    override suspend fun hasMicPermission(): Boolean =
        activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
            PackageManager.PERMISSION_GRANTED

    override suspend fun requestMicPermission(): Boolean {
        if (hasMicPermission()) return true
        check(pendingPermission == null) { "A mic permission request is already open" }
        val deferred = CompletableDeferred<Boolean>()
        pendingPermission = deferred
        try {
            activity.requestPermissions(
                arrayOf(Manifest.permission.RECORD_AUDIO),
                PERMISSION_REQUEST_CODE,
            )
        } catch (e: Exception) {
            pendingPermission = null
            throw e
        }
        return deferred.await()
    }

    /** Forward from [Activity.onRequestPermissionsResult]; returns true when ours. */
    fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != PERMISSION_REQUEST_CODE) return false
        val deferred = pendingPermission ?: return true
        pendingPermission = null
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        deferred.complete(granted)
        return true
    }

    override suspend fun startRecording(outputPath: String) {
        if (!hasMicPermission()) {
            throw FlutterError("permission-denied", "RECORD_AUDIO permission not granted", null)
        }
        stopAndRelease(deleteFile = true)

        val file = File(outputPath)
        withContext(Dispatchers.IO) {
            file.parentFile?.mkdirs()
            if (file.exists()) file.delete()
        }

        val mr = createMediaRecorder()
        try {
            mr.setAudioSource(MediaRecorder.AudioSource.MIC)
            mr.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            mr.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            mr.setAudioSamplingRate(SAMPLE_RATE_HZ)
            mr.setAudioChannels(1)
            mr.setAudioEncodingBitRate(BIT_RATE_BPS)
            mr.setOutputFile(file.absolutePath)
            mr.setOnErrorListener { _, what, extra ->
                Log.w(TAG, "MediaRecorder error what=$what extra=$extra")
                scope.launch {
                    stopAndRelease(deleteFile = true)
                    runCatching { flutterApi.onError("Recorder error ($what/$extra)") }
                }
            }
            withContext(Dispatchers.IO) {
                mr.prepare()
                mr.start()
            }
            recorder = mr
            outputFile = file
            startedAtMs = SystemClock.elapsedRealtime()
            startMeter()
        } catch (e: Exception) {
            runCatching { mr.release() }
            runCatching { file.delete() }
            throw FlutterError("record-failed", e.message ?: "Failed to start recording", null)
        }
    }

    override suspend fun stopRecording(): RecordedAudio? {
        val mr = recorder ?: return null
        val file = outputFile
        val elapsedMs = (SystemClock.elapsedRealtime() - startedAtMs).coerceAtLeast(0L)
        stopMeter()
        recorder = null
        outputFile = null

        val stoppedCleanly = withContext(Dispatchers.IO) {
            try {
                mr.stop()
                true
            } catch (e: RuntimeException) {
                // Ultra-short takes (<~100ms) have no valid audio frames.
                Log.w(TAG, "Short or failed recording on stop", e)
                false
            } finally {
                runCatching { mr.release() }
            }
        }

        if (!stoppedCleanly || file == null || !file.isFile || file.length() <= 0L) {
            runCatching { file?.delete() }
            return null
        }

        val durationUs = withContext(Dispatchers.IO) {
            readDurationUs(file) ?: (elapsedMs * 1000L)
        }
        if (durationUs < MIN_DURATION_US) {
            runCatching { file.delete() }
            return null
        }
        return RecordedAudio(path = file.absolutePath, durationUs = durationUs)
    }

    override suspend fun cancelRecording() {
        stopAndRelease(deleteFile = true)
    }

    fun dispose() {
        pendingPermission?.complete(false)
        pendingPermission = null
        stopAndRelease(deleteFile = true)
        scope.cancel()
    }

    private fun startMeter() {
        stopMeter()
        meterJob = scope.launch {
            while (isActive && recorder != null) {
                val amp = runCatching { recorder?.maxAmplitude ?: 0 }.getOrDefault(0)
                val linear = (amp / 32767.0).coerceIn(0.0, 1.0)
                // Perceptual curve so speech levels read clearly on the meter.
                val level = sqrt(linear)
                runCatching { flutterApi.onAmplitude(level) }
                delay(METER_INTERVAL_MS)
            }
        }
    }

    private fun stopMeter() {
        meterJob?.cancel()
        meterJob = null
    }

    private fun stopAndRelease(deleteFile: Boolean) {
        stopMeter()
        val mr = recorder
        recorder = null
        val file = outputFile
        outputFile = null
        if (mr != null) {
            runCatching { mr.stop() }
            runCatching { mr.release() }
        }
        if (deleteFile) {
            runCatching { file?.delete() }
        }
    }

    @Suppress("DEPRECATION")
    private fun createMediaRecorder(): MediaRecorder =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            MediaRecorder(activity)
        } else {
            MediaRecorder()
        }

    private fun readDurationUs(file: File): Long? {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(file.absolutePath)
            val ms = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                ?.toLongOrNull()
            if (ms != null && ms > 0L) ms * 1000L else null
        } catch (e: Exception) {
            Log.w(TAG, "Could not read recorded duration for ${file.name}", e)
            null
        } finally {
            runCatching { retriever.release() }
        }
    }

    companion object {
        private const val TAG = "CleanCutVoiceRecorder"
        private const val PERMISSION_REQUEST_CODE = 0xC1C8
        private const val SAMPLE_RATE_HZ = 48_000
        private const val BIT_RATE_BPS = 128_000
        private const val METER_INTERVAL_MS = 50L
        private const val MIN_DURATION_US = 100_000L
    }
}
