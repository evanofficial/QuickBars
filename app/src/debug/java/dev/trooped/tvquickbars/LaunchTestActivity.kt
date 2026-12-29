package dev.trooped.tvquickbars

import android.app.Activity
import android.os.Bundle
import android.widget.ArrayAdapter
import android.widget.LinearLayout
import android.widget.ListView
import android.widget.TextView
import dev.trooped.tvquickbars.utils.getBestLaunchIntent
import dev.trooped.tvquickbars.utils.getLeanbackLaunchables
import dev.trooped.tvquickbars.utils.launchPackage

/** Test build only: opens apps with the same code a trigger key uses, without any setup. */
class LaunchTestActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val apps = getLeanbackLaunchables().filter { it.packageName != packageName }
        val status = TextView(this).apply {
            textSize = 18f
            text = "QuickBars launch test: pick an app to open it"
        }
        val list = ListView(this).apply {
            adapter = ArrayAdapter(
                this@LaunchTestActivity,
                android.R.layout.simple_list_item_1,
                apps.map { "${it.label} (${it.packageName})" }
            )
            setOnItemClickListener { _, _, position, _ ->
                val pkg = apps[position].packageName
                status.text = "Last tried: $pkg\n${getBestLaunchIntent(pkg)?.component}"
                launchPackage(pkg)
            }
        }
        setContentView(LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(64, 40, 64, 40)
            addView(status)
            addView(list)
        })
        list.requestFocus()
    }
}
