package com.skillora.skill_ora

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool

class SoundEffectsManager(context: Context) {
    private val soundPool: SoundPool
    private val soundIds = HashMap<String, Int>()
    private val loaded = HashSet<Int>()
    private val pendingPlay = HashSet<Int>()

    init {
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        soundPool = SoundPool.Builder()
            .setMaxStreams(8)
            .setAudioAttributes(attrs)
            .build()

        soundPool.setOnLoadCompleteListener { _, sampleId, status ->
            if (status == 0) {
                loaded.add(sampleId)
                if (pendingPlay.remove(sampleId)) {
                    soundPool.play(sampleId, 0.95f, 0.95f, 1, 0, 1.0f)
                }
            }
        }

        soundIds["open"] = soundPool.load(context, R.raw.ui_open, 1)
        soundIds["tap"] = soundPool.load(context, R.raw.ui_tap, 1)
        soundIds["cardTap"] = soundPool.load(context, R.raw.ui_card_tap, 1)
        soundIds["toggle"] = soundPool.load(context, R.raw.ui_toggle, 1)
        soundIds["switch"] = soundPool.load(context, R.raw.ui_switch, 1)
        soundIds["success"] = soundPool.load(context, R.raw.ui_success, 1)
    }

    fun play(effect: String) {
        val id = soundIds[effect] ?: soundIds["tap"] ?: return
        if (!loaded.contains(id)) {
            pendingPlay.add(id)
            return
        }
        val vol = when (effect) {
            "open", "success" -> 1.0f
            "switch", "toggle" -> 0.92f
            "cardTap" -> 0.88f
            else -> 0.85f
        }
        soundPool.play(id, vol, vol, 1, 0, 1.0f)
    }

    fun release() {
        soundPool.release()
        soundIds.clear()
        loaded.clear()
        pendingPlay.clear()
    }
}
