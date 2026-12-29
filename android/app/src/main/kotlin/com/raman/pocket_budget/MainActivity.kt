package com.raman.pocket_budget

import android.app.Activity
import android.content.Intent
import android.content.pm.ActivityInfo
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.charset.CharacterCodingException
import java.nio.charset.CodingErrorAction
import java.nio.charset.StandardCharsets
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val BACKUP_CHANNEL = "com.raman.pocket_budget/backup_files"
        private const val REQUEST_CREATE_BACKUP = 4101
        private const val REQUEST_OPEN_BACKUP = 4102
        private const val MAX_BACKUP_BYTES = 10 * 1024 * 1024 // 10 MiB safety cap
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val ioExecutor: ExecutorService = Executors.newSingleThreadExecutor()

    private var pendingResult: MethodChannel.Result? = null
    private var pendingSaveContent: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Lock phones (smallest width < 600dp) to portrait so they don't flip
        // horizontally; allow full portrait/landscape/split-screen on tablets.
        requestedOrientation =
            if (resources.configuration.smallestScreenWidthDp < 600) {
                ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
            } else {
                ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
            }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BACKUP_CHANNEL,
        ).setMethodCallHandler { call, result ->
            handleBackupChannelCall(call, result)
        }
    }

    private fun handleBackupChannelCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "saveBackupFile" -> {
                val fileName = call.argument<String>("fileName")
                val contents = call.argument<String>("contents")
                if (fileName.isNullOrBlank() || contents == null) {
                    result.error("INVALID_ARGS", "Missing backup file name or contents.", null)
                    return
                }
                if (pendingResult != null) {
                    result.error("BUSY", "Another file operation is already in progress.", null)
                    return
                }
                pendingResult = result
                pendingSaveContent = contents
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "application/json"
                    putExtra(Intent.EXTRA_TITLE, fileName)
                }
                launchSafPicker(intent, REQUEST_CREATE_BACKUP)
            }

            "pickBackupFile" -> {
                if (pendingResult != null) {
                    result.error("BUSY", "Another file operation is already in progress.", null)
                    return
                }
                pendingResult = result
                pendingSaveContent = null
                // Show all files so devices that don't label .json MIME types
                // still let the user pick their backup; Dart validates contents.
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "*/*"
                }
                launchSafPicker(intent, REQUEST_OPEN_BACKUP)
            }

            else -> result.notImplemented()
        }
    }

    @Suppress("DEPRECATION")
    private fun launchSafPicker(intent: Intent, requestCode: Int) {
        try {
            startActivityForResult(intent, requestCode)
        } catch (e: Exception) {
            val callback = pendingResult
            pendingResult = null
            pendingSaveContent = null
            callback?.error(
                "PICKER_UNAVAILABLE",
                e.localizedMessage ?: "No file picker available on this device.",
                null,
            )
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != REQUEST_CREATE_BACKUP && requestCode != REQUEST_OPEN_BACKUP) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }

        val callback = pendingResult
        val contentToWrite = pendingSaveContent
        pendingResult = null
        pendingSaveContent = null

        if (callback == null) {
            return
        }

        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            if (requestCode == REQUEST_CREATE_BACKUP) {
                callback.success(false)
            } else {
                callback.success(null)
            }
            return
        }

        if (requestCode == REQUEST_CREATE_BACKUP) {
            writeUtf8InBackground(uri, contentToWrite ?: "", callback)
        } else {
            readUtf8InBackground(uri, callback)
        }
    }

    private fun writeUtf8InBackground(
        uri: Uri,
        contents: String,
        callback: MethodChannel.Result,
    ) {
        ioExecutor.execute {
            try {
                val bytes = contents.toByteArray(StandardCharsets.UTF_8)
                val stream =
                    try {
                        contentResolver.openOutputStream(uri, "wt")
                    } catch (_: Exception) {
                        contentResolver.openOutputStream(uri)
                    } ?: throw IOException("Could not open selected file for writing.")

                stream.use { output ->
                    output.write(bytes)
                    output.flush()
                }
                mainHandler.post { callback.success(true) }
            } catch (e: Exception) {
                mainHandler.post {
                    callback.error(
                        "WRITE_FAILED",
                        e.localizedMessage ?: "Could not save backup file.",
                        null,
                    )
                }
            }
        }
    }

    private fun readUtf8InBackground(
        uri: Uri,
        callback: MethodChannel.Result,
    ) {
        ioExecutor.execute {
            try {
                val stream = contentResolver.openInputStream(uri)
                    ?: throw IOException("Could not open selected file for reading.")

                val bytes = stream.use { input ->
                    val buffer = ByteArray(16 * 1024)
                    val out = ByteArrayOutputStream()
                    var total = 0
                    while (true) {
                        val read = input.read(buffer)
                        if (read == -1) break
                        total += read
                        if (total > MAX_BACKUP_BYTES) {
                            throw BackupFileTooLargeException()
                        }
                        out.write(buffer, 0, read)
                    }
                    out.toByteArray()
                }

                val decoder = StandardCharsets.UTF_8
                    .newDecoder()
                    .onMalformedInput(CodingErrorAction.REPORT)
                    .onUnmappableCharacter(CodingErrorAction.REPORT)
                val decoded = decoder.decode(ByteBuffer.wrap(bytes)).toString()
                mainHandler.post { callback.success(decoded) }
            } catch (_: BackupFileTooLargeException) {
                mainHandler.post {
                    callback.error(
                        "FILE_TOO_LARGE",
                        "Selected file is too large to be a Pocket Budget backup.",
                        null,
                    )
                }
            } catch (_: CharacterCodingException) {
                mainHandler.post {
                    callback.error(
                        "INVALID_ENCODING",
                        "Selected file is not a valid UTF-8 JSON backup.",
                        null,
                    )
                }
            } catch (e: Exception) {
                mainHandler.post {
                    callback.error(
                        "READ_FAILED",
                        e.localizedMessage ?: "Could not read selected file.",
                        null,
                    )
                }
            }
        }
    }

    override fun onDestroy() {
        ioExecutor.shutdown()
        super.onDestroy()
    }

    private class BackupFileTooLargeException : IOException()
}
