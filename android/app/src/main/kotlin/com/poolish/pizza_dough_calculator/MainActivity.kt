package com.poolish.pizza_dough_calculator

import android.content.ActivityNotFoundException
import android.content.Intent
import android.provider.CalendarContract
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "com.poolish.pizza_dough_calculator/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveToGoogleKeep" -> {
                        val title = call.argument<String>("title") ?: "pizzzza — Grocery List"
                        val text = call.argument<String>("text") ?: ""
                        result.success(openInGoogleKeep(title, text))
                    }

                    "addCalendarEvent" -> {
                        val title = call.argument<String>("title") ?: "pizzzza"
                        val description = call.argument<String>("description") ?: ""
                        val startMillis = call.argument<Long>("startMillis") ?: 0L
                        val endMillis = call.argument<Long>("endMillis") ?: (startMillis + 30 * 60 * 1000L)
                        result.success(openCalendarInsert(title, description, startMillis, endMillis))
                    }

                    "exportCalendarIcs" -> {
                        val icsContent = call.argument<String>("icsContent") ?: ""
                        result.success(openCalendarIcs(icsContent))
                    }

                    "loadToppings" -> {
                        try {
                            val file = File(filesDir, "toppings.json")
                            result.success(if (file.exists()) file.readText() else null)
                        } catch (e: Exception) {
                            result.success(null)
                        }
                    }

                    "saveToppings" -> {
                        try {
                            val json = call.argument<String>("json") ?: "[]"
                            File(filesDir, "toppings.json").writeText(json)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun openInGoogleKeep(title: String, text: String): String {
        val keepIntent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_SUBJECT, title)
            putExtra(Intent.EXTRA_TITLE, title)
            putExtra(Intent.EXTRA_TEXT, "$title\n\n$text")
            setPackage("com.google.android.keep")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return try {
            startActivity(keepIntent)
            "keep"
        } catch (_: ActivityNotFoundException) {
            val fallback = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_SUBJECT, title)
                putExtra(Intent.EXTRA_TEXT, "$title\n\n$text")
            }
            try {
                startActivity(Intent.createChooser(fallback, "Save grocery list to..."))
                "share"
            } catch (_: Exception) {
                "error"
            }
        }
    }

    private fun openCalendarInsert(
        title: String,
        description: String,
        startMillis: Long,
        endMillis: Long,
    ): String {
        val googleIntent = Intent(Intent.ACTION_INSERT).apply {
            data = CalendarContract.Events.CONTENT_URI
            putExtra(CalendarContract.Events.TITLE, title)
            putExtra(CalendarContract.Events.DESCRIPTION, description)
            putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, startMillis)
            putExtra(CalendarContract.EXTRA_EVENT_END_TIME, endMillis)
            putExtra(CalendarContract.Events.HAS_ALARM, 1)
            setPackage("com.google.android.calendar")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return try {
            startActivity(googleIntent)
            "google_calendar"
        } catch (_: ActivityNotFoundException) {
            val genericIntent = Intent(Intent.ACTION_INSERT).apply {
                data = CalendarContract.Events.CONTENT_URI
                putExtra(CalendarContract.Events.TITLE, title)
                putExtra(CalendarContract.Events.DESCRIPTION, description)
                putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, startMillis)
                putExtra(CalendarContract.EXTRA_EVENT_END_TIME, endMillis)
                putExtra(CalendarContract.Events.HAS_ALARM, 1)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            try {
                startActivity(genericIntent)
                "calendar"
            } catch (_: Exception) {
                "error"
            }
        }
    }

    private fun openCalendarIcs(icsContent: String): String {
        return try {
            val dir = File(cacheDir, "calendar")
            if (!dir.exists()) dir.mkdirs()
            val file = File(dir, "pizzzza_schedule.ics")
            file.writeText(icsContent)
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                file,
            )

            val googleView = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "text/calendar")
                setPackage("com.google.android.calendar")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            try {
                startActivity(googleView)
                "google_calendar"
            } catch (_: ActivityNotFoundException) {
                val genericView = Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, "text/calendar")
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                try {
                    startActivity(genericView)
                    "calendar"
                } catch (_: ActivityNotFoundException) {
                    val share = Intent(Intent.ACTION_SEND).apply {
                        type = "text/calendar"
                        putExtra(Intent.EXTRA_STREAM, uri)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    startActivity(Intent.createChooser(share, "Import pizza timeline (.ics)"))
                    "share"
                }
            }
        } catch (_: Exception) {
            "error"
        }
    }
}
