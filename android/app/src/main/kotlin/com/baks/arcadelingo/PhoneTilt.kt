package com.baks.arcadelingo

import android.app.Activity
import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.view.Surface
import io.flutter.plugin.common.EventChannel

/** Gravity along the visible screen's horizontal axis. Positive means downhill to the right. */
internal class PhoneTilt(private val activity: Activity) : EventChannel.StreamHandler, SensorEventListener {
    private val manager = activity.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val sensor = manager.getDefaultSensor(Sensor.TYPE_GRAVITY)
        ?: manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
    private var sink: EventChannel.EventSink? = null
    private var foreground = false
    private var listening = false

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        update()
    }

    override fun onCancel(arguments: Any?) {
        sink = null
        update()
    }

    fun setForeground(value: Boolean) {
        foreground = value
        update()
    }

    private fun update() {
        if (!foreground || sink == null) {
            if (listening) manager.unregisterListener(this)
            listening = false
        } else if (!listening && sensor != null) {
            listening = manager.registerListener(this, sensor, 33333)
        }
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (!listening) return
        val x = event.values[0]
        val y = event.values[1]
        // Android reports the support force, the opposite of downhill gravity.
        val downhill = when (activity.window.decorView.display?.rotation) {
            Surface.ROTATION_90 -> y
            Surface.ROTATION_180 -> x
            Surface.ROTATION_270 -> -y
            else -> -x
        }
        sink?.success(downhill.toDouble() / SensorManager.GRAVITY_EARTH)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
}
