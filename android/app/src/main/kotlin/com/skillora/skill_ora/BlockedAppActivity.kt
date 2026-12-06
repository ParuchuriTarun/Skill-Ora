package com.skillora.skill_ora

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.window.OnBackInvokedDispatcher
import android.widget.Button
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView

class BlockedAppActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val appName = intent.getStringExtra("blocked_app_name") ?: "This App"
        val reason = intent.getStringExtra("blocked_reason") ?: "Focus Shield is active"

        window.statusBarColor = Color.parseColor("#FFFFFF")
        window.navigationBarColor = Color.parseColor("#FFFFFF")

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#FFFFFF"))
            setPadding(72, 96, 72, 96)
        }

        val logoView = ImageView(this).apply {
            setImageResource(R.mipmap.ic_launcher)
        }

        val badge = TextView(this).apply {
            text = "SKILL ORA FOCUS SHIELD"
            setTextColor(Color.parseColor("#FFFFFF"))
            textSize = 11.5f
            typeface = Typeface.DEFAULT_BOLD
            letterSpacing = 0.14f
            gravity = Gravity.CENTER
            setPadding(38, 16, 38, 16)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#258BE6"))
                cornerRadius = 100f
            }
        }

        val title = TextView(this).apply {
            text = "$appName is Blocked"
            setTextColor(Color.parseColor("#132642"))
            textSize = 28f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 36, 0, 14)
        }

        val reasonText = TextView(this).apply {
            text = reason
            setTextColor(Color.parseColor("#258BE6"))
            textSize = 15f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 18)
        }

        val message = TextView(this).apply {
            text = "Stay locked in on your courses, textbooks, and daily goals. This boundary protects your focus."
            setTextColor(Color.parseColor("#4D6485"))
            textSize = 15f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 48)
        }

        val returnBtn = Button(this).apply {
            text = "Back to Skill Ora"
            setTextColor(Color.parseColor("#FFFFFF"))
            textSize = 16f
            typeface = Typeface.DEFAULT_BOLD
            isAllCaps = false
            setPadding(48, 34, 48, 34)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#258BE6"))
                cornerRadius = 32f
            }
            setOnClickListener {
                val launch = Intent(this@BlockedAppActivity, MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                }
                startActivity(launch)
                finish()
            }
        }

        val homeBtn = Button(this).apply {
            text = "Go to Home Screen"
            setTextColor(Color.parseColor("#132642"))
            textSize = 14.5f
            isAllCaps = false
            setPadding(48, 28, 48, 28)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#F2F7FD"))
                cornerRadius = 32f
                setStroke(2, Color.parseColor("#D8E6F7"))
            }
            setOnClickListener {
                val home = Intent(Intent.ACTION_MAIN).apply {
                    addCategory(Intent.CATEGORY_HOME)
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                startActivity(home)
                finish()
            }
        }

        root.addView(
            logoView,
            LinearLayout.LayoutParams(176, 176).apply { bottomMargin = 28 }
        )
        root.addView(badge)
        root.addView(title)
        root.addView(reasonText)
        root.addView(message)
        root.addView(
            returnBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = 24 }
        )
        root.addView(
            homeBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        setContentView(root)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            onBackInvokedDispatcher.registerOnBackInvokedCallback(
                OnBackInvokedDispatcher.PRIORITY_DEFAULT
            ) {
                goHomeScreen()
            }
        }
    }

    private fun goHomeScreen() {
        val home = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        startActivity(home)
        finish()
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        goHomeScreen()
    }
}
