package com.simplebash.card304

import android.content.res.Configuration
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        requestFastestDisplayMode()
    }

    // A foldable swaps panels without recreating the activity, and each panel has its own modes.
    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        requestFastestDisplayMode()
    }

    // Some Android firmware keeps an app at 60 Hz unless it asks for a faster mode.
    private fun requestFastestDisplayMode() {
        val display = window.decorView.display
        val current = display.mode
        val fastest = display.supportedModes
            .filter {
                it.physicalWidth == current.physicalWidth &&
                    it.physicalHeight == current.physicalHeight
            }
            .maxBy { it.refreshRate }
        window.attributes = window.attributes.apply { preferredDisplayModeId = fastest.modeId }
    }
}
