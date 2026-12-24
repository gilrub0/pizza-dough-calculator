package com.poolish.pizza_dough_calculator

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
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
                        val title = call.argument<String>("title") ?: "pizza night — Grocery List"
                        val text = call.argument<String>("text") ?: ""
                        result.success(openInGoogleKeep(title, text))
                    }

                    "shareText" -> {
                        val title = call.argument<String>("title") ?: "pizza night"
                        val text = call.argument<String>("text") ?: ""
                        result.success(sharePlainText(title, text))
                    }

                    "openUrl" -> {
                        val url = call.argument<String>("url") ?: ""
                        result.success(openWebUrl(url))
                    }

                    "addCalendarEvent" -> {
                        val title = call.argument<String>("title") ?: "pizza night"
                        val description = call.argument<String>("description") ?: ""
                        val startMillis = call.argument<Number>("startMillis")?.toLong() ?: 0L
                        val endMillis = call.argument<Number>("endMillis")?.toLong()
                            ?: (startMillis + 30 * 60 * 1000L)
                        result.success(openCalendarInsert(title, description, startMillis, endMillis))
                    }

                    "exportCalendarIcs" -> {
                        val icsContent = call.argument<String>("icsContent") ?: ""
                        result.success(openCalendarIcs(icsContent))
                    }

                    "loadToppings" -> {
                        result.success(readJsonFile("toppings.json"))
                    }

                    "saveToppings" -> {
                        val json = call.argument<String>("json") ?: "[]"
                        result.success(writeJsonFile("toppings.json", json))
                    }

                    "loadEvent" -> {
                        result.success(readJsonFile("event.json"))
                    }

                    "saveEvent" -> {
                        val json = call.argument<String>("json") ?: "{}"
                        result.success(writeJsonFile("event.json", json))
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun readJsonFile(name: String): String? {
        return try {
            val file = File(filesDir, name)
            if (file.exists()) file.readText() else null
        } catch (_: Exception) {
            null
        }
    }

    private fun writeJsonFile(name: String, content: String): Boolean {
        return try {
            File(filesDir, name).writeText(content)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun sharePlainText(title: String, text: String): Boolean {
        return try {
            val send = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_SUBJECT, title)
                putExtra(Intent.EXTRA_TEXT, text)
            }
            startActivity(Intent.createChooser(send, title))
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openWebUrl(rawUrl: String): Boolean {
        val trimmed = rawUrl.trim()
        if (!trimmed.startsWith("https://") && !trimmed.startsWith("http://")) {
            return false
        }
        return try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(trimmed)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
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
            val file = File(dir, "pizza_night_schedule.ics")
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
                    startActivity(Intent.createChooser(share, "Import pizza night timeline (.ics)"))
                    "share"
                }
            }
        } catch (_: Exception) {
            "error"
        }
    }
}
