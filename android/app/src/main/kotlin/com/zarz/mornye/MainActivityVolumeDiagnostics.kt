package com.zarz.mornye

import android.content.Context
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

// Diagnostic for the preview-volume issue: reports every Android audio
// stream's volume side by side, so a device test can show WHICH stream the
// volume keys actually move. The preview plays on STREAM_MUSIC; if MUSIC
// stays still while RING moves, the keys are routed to the wrong stream
// despite the dispatchKeyEvent intercept. Also reports whether music is
// currently active, the output route, and how many volume-key presses
// dispatchKeyEvent intercepted.
internal fun MainActivity.handleVolumeDiagnostics(
    call: MethodCall,
    result: MethodChannel.Result,
) {
    val audioManager =
        getSystemService(Context.AUDIO_SERVICE) as AudioManager
    fun level(stream: Int): Map<String, Int> = mapOf(
        "current" to audioManager.getStreamVolume(stream),
        "max" to audioManager.getStreamMaxVolume(stream),
    )
    val route = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
        val devices = audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
        when {
            devices.any { it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP } ->
                "bluetooth"
            devices.any {
                it.type == AudioDeviceInfo.TYPE_USB_DEVICE ||
                    it.type == AudioDeviceInfo.TYPE_USB_HEADSET
            } -> "usb"
            devices.any {
                it.type == AudioDeviceInfo.TYPE_WIRED_HEADSET ||
                    it.type == AudioDeviceInfo.TYPE_WIRED_HEADPHONES
            } -> "wired"
            devices.any { it.type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER } ->
                "speaker"
            devices.isNotEmpty() -> "other"
            else -> "none"
        }
    } else {
        "unknown"
    }
    result.success(
        mapOf(
            "music" to level(AudioManager.STREAM_MUSIC),
            "ring" to level(AudioManager.STREAM_RING),
            "notification" to level(AudioManager.STREAM_NOTIFICATION),
            "voiceCall" to level(AudioManager.STREAM_VOICE_CALL),
            "musicActive" to audioManager.isMusicActive,
            "route" to route,
            "keyEvents" to volumeKeyEventCount,
        ),
    )
}
