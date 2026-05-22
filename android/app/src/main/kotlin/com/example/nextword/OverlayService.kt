package com.example.nextword

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.view.Gravity
import android.view.LayoutInflater
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.*
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

class OverlayService : Service() {

    private lateinit var windowManager: WindowManager
    private var bubbleView: View? = null
    private var inputView: View? = null
    private var definitionView: View? = null
    private var channel: MethodChannel? = null
    private var flutterEngine: FlutterEngine? = null
    private var bubbleParams: WindowManager.LayoutParams? = null
    private val handler = Handler(Looper.getMainLooper())

    companion object {
        const val CHANNEL_NAME = "com.nextword/overlay"
        const val NOTIFICATION_ID = 1001
        const val CHANNEL_ID = "overlay_service_channel"
        var isRunning = false
    }

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        isRunning = true
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, buildNotification())
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        setupFlutterChannel()
        showBubble()
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        super.onDestroy()
        isRunning = false
        removeAllViews()
        flutterEngine?.destroy()
        flutterEngine = null
    }

    private fun setupFlutterChannel() {
        flutterEngine = FlutterEngine(this)
        flutterEngine!!.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint.createDefault()
        )

        handler.postDelayed({
            channel = MethodChannel(
                flutterEngine!!.dartExecutor.binaryMessenger,
                CHANNEL_NAME
            )
        }, 500)
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Word Lookup Overlay",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows floating word lookup button"
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val intent = Intent(this, MainActivity::class.java)
        val pendingIntent = PendingIntent.getActivity(
            this, 0, intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
                .setContentTitle("NextWord")
                .setContentText("Tap + to look up words")
                .setSmallIcon(android.R.drawable.ic_menu_search)
                .setContentIntent(pendingIntent)
                .setOngoing(true)
                .build()
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
                .setContentTitle("NextWord")
                .setContentText("Tap + to look up words")
                .setSmallIcon(android.R.drawable.ic_menu_search)
                .setContentIntent(pendingIntent)
                .setOngoing(true)
                .build()
        }
    }

    private fun showBubble() {
        val inflater = getSystemService(LAYOUT_INFLATER_SERVICE) as LayoutInflater
        bubbleView = inflater.inflate(R.layout.overlay_bubble, null)

        val layoutFlag = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        bubbleParams = WindowManager.LayoutParams(
            56.dpToPx(),
            56.dpToPx(),
            layoutFlag,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = resources.displayMetrics.widthPixels - 72.dpToPx()
            y = resources.displayMetrics.heightPixels / 3
        }

        bubbleView!!.setOnTouchListener(object : View.OnTouchListener {
            private var initialX = 0
            private var initialY = 0
            private var initialTouchX = 0f
            private var initialTouchY = 0f
            private var isDragging = false

            override fun onTouch(v: View?, event: MotionEvent?): Boolean {
                event ?: return false
                when (event.action) {
                    MotionEvent.ACTION_DOWN -> {
                        initialX = bubbleParams!!.x
                        initialY = bubbleParams!!.y
                        initialTouchX = event.rawX
                        initialTouchY = event.rawY
                        isDragging = false
                        return true
                    }
                    MotionEvent.ACTION_MOVE -> {
                        val deltaX = (event.rawX - initialTouchX).toInt()
                        val deltaY = (event.rawY - initialTouchY).toInt()
                        if (Math.abs(deltaX) > 10 || Math.abs(deltaY) > 10) {
                            isDragging = true
                        }
                        if (isDragging) {
                            bubbleParams!!.x = initialX + deltaX
                            bubbleParams!!.y = clampY(initialY + deltaY)
                            windowManager.updateViewLayout(bubbleView, bubbleParams)
                        }
                        return true
                    }
                    MotionEvent.ACTION_UP -> {
                        if (!isDragging) {
                            showInputView()
                        } else {
                            snapToEdge()
                        }
                        return true
                    }
                }
                return false
            }
        })

        windowManager.addView(bubbleView, bubbleParams)
    }

    private fun snapToEdge() {
        val screenWidth = resources.displayMetrics.widthPixels
        val bubbleWidth = 56.dpToPx()
        val centerX = bubbleParams!!.x + bubbleWidth / 2

        bubbleParams!!.x = if (centerX < screenWidth / 2) {
            16.dpToPx()
        } else {
            screenWidth - bubbleWidth - 16.dpToPx()
        }
        windowManager.updateViewLayout(bubbleView, bubbleParams)
    }

    private fun clampY(y: Int): Int {
        val screenHeight = resources.displayMetrics.heightPixels
        val statusBarHeight = getStatusBarHeight()
        val bubbleHeight = 56.dpToPx()
        return y.coerceIn(statusBarHeight, screenHeight - bubbleHeight - 48.dpToPx())
    }

    private fun showInputView() {
        removeView(bubbleView)
        bubbleView = null

        val inflater = getSystemService(LAYOUT_INFLATER_SERVICE) as LayoutInflater
        inputView = inflater.inflate(R.layout.overlay_input, null)

        val layoutFlag = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            layoutFlag,
            WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        )

        val wordInput = inputView!!.findViewById<EditText>(R.id.wordInput)
        val lookupBtn = inputView!!.findViewById<Button>(R.id.lookupBtn)
        val cancelBtn = inputView!!.findViewById<Button>(R.id.cancelBtn)
        val loadingSpinner = inputView!!.findViewById<ProgressBar>(R.id.loadingSpinner)

        cancelBtn.setOnClickListener {
            removeView(inputView)
            inputView = null
            showBubble()
        }

        lookupBtn.setOnClickListener {
            val word = wordInput.text.toString().trim()
            if (word.isEmpty()) {
                wordInput.error = "Enter a word"
                return@setOnClickListener
            }
            loadingSpinner.visibility = View.VISIBLE
            lookupBtn.isEnabled = false
            lookupWord(word) { result ->
                handler.post {
                    loadingSpinner.visibility = View.GONE
                    lookupBtn.isEnabled = true
                    removeView(inputView)
                    inputView = null
                    showDefinition(result)
                }
            }
        }

        wordInput.setOnEditorActionListener { _, actionId, _ ->
            if (actionId == android.view.inputmethod.EditorInfo.IME_ACTION_DONE) {
                lookupBtn.performClick()
                true
            } else false
        }

        windowManager.addView(inputView, params)
    }

    private fun lookupWord(word: String, callback: (JSONObject) -> Unit) {
        if (channel == null) {
            val errorResult = JSONObject().apply {
                put("word", word)
                put("phonetic", "")
                put("definitions", JSONArray())
                put("examples", JSONArray())
                put("error", "Service initializing, try again")
            }
            callback(errorResult)
            return
        }

        channel!!.invokeMethod("lookupWord", word, object : MethodChannel.Result {
            override fun success(result: Any?) {
                val json = when (result) {
                    is Map<*, *> -> JSONObject(result as Map<*, *>)
                    is String -> JSONObject(result)
                    else -> JSONObject().apply {
                        put("word", word)
                        put("error", "Unexpected response")
                    }
                }
                callback(json)
            }

            override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                val errorResult = JSONObject().apply {
                    put("word", word)
                    put("phonetic", "")
                    put("definitions", JSONArray())
                    put("examples", JSONArray())
                    put("error", errorMessage ?: "Unknown error")
                }
                callback(errorResult)
            }

            override fun notImplemented() {
                val errorResult = JSONObject().apply {
                    put("word", word)
                    put("error", "Lookup not available")
                }
                callback(errorResult)
            }
        })
    }

    private fun showDefinition(result: JSONObject) {
        val inflater = getSystemService(LAYOUT_INFLATER_SERVICE) as LayoutInflater
        definitionView = inflater.inflate(R.layout.overlay_definition, null)

        val layoutFlag = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            layoutFlag,
            WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        )

        val wordTitle = definitionView!!.findViewById<TextView>(R.id.wordTitle)
        val phoneticText = definitionView!!.findViewById<TextView>(R.id.phoneticText)
        val definitionsLabel = definitionView!!.findViewById<TextView>(R.id.definitionsLabel)
        val definitionsText = definitionView!!.findViewById<TextView>(R.id.definitionsText)
        val nextBtn = definitionView!!.findViewById<Button>(R.id.nextBtn)

        val error = result.optString("error", "")
        if (error.isNotEmpty()) {
            wordTitle.text = result.optString("word", "")
            phoneticText.text = error
            definitionsLabel.visibility = View.GONE
            definitionsText.visibility = View.GONE
        } else {
            wordTitle.text = result.optString("word", "").uppercase()

            val phoneticStr = result.optString("phonetic", "")
            val defs = result.optJSONArray("definitions")

            var wordTypeStr = ""
            val meanings = mutableListOf<String>()

            if (defs != null && defs.length() > 0) {
                for (i in 0 until defs.length()) {
                    val item = defs.getString(i)
                    if (i == 0 && (item.contains("Danh từ") || item.contains("Động từ") ||
                                item.contains("Tính từ") || item.contains("Trạng từ") ||
                                item.contains("Đại từ") || item.contains("Giới từ") ||
                                item.contains("Liên từ") || item.contains("Thán từ") ||
                                item.contains("Mạo từ") || item.contains("Số từ") ||
                                item.contains("Từ hạn định") || item.contains(","))) {
                        wordTypeStr = item
                    } else {
                        meanings.add(item)
                    }
                }
            }

            if (wordTypeStr.isNotEmpty() && phoneticStr.isNotEmpty()) {
                phoneticText.text = "$phoneticStr  |  $wordTypeStr"
            } else if (wordTypeStr.isNotEmpty()) {
                phoneticText.text = wordTypeStr
            } else if (phoneticStr.isNotEmpty()) {
                phoneticText.text = phoneticStr
            } else {
                phoneticText.text = ""
            }

            if (meanings.isNotEmpty()) {
                val sb = StringBuilder()
                for (i in 0 until meanings.size) {
                    if (i > 0) sb.append("\n")
                    if (i == 0) {
                        sb.append(meanings[i])
                    } else {
                        sb.append("  ")
                        sb.append(meanings[i])
                    }
                }
                definitionsText.text = sb.toString().trim()
            } else {
                definitionsLabel.visibility = View.GONE
                definitionsText.visibility = View.GONE
            }
        }

        nextBtn.setOnClickListener {
            removeView(definitionView)
            definitionView = null
            showBubble()
        }

        windowManager.addView(definitionView, params)
    }

    private fun getStatusBarHeight(): Int {
        val resourceId = resources.getIdentifier("status_bar_height", "dimen", "android")
        return if (resourceId > 0) resources.getDimensionPixelSize(resourceId) else 48.dpToPx()
    }

    private fun Int.dpToPx(): Int = (this * resources.displayMetrics.density).toInt()

    private fun removeView(view: View?) {
        if (view != null) {
            try {
                windowManager.removeView(view)
            } catch (_: Exception) {}
        }
    }

    private fun removeAllViews() {
        removeView(bubbleView)
        removeView(inputView)
        removeView(definitionView)
        bubbleView = null
        inputView = null
        definitionView = null
    }
}
