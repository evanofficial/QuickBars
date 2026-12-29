package dev.trooped.tvquickbars

import android.content.ActivityNotFoundException
import android.content.Intent
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import dev.trooped.tvquickbars.utils.getBestLaunchIntent
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Test
import org.junit.runner.RunWith

/** QuickBars itself is a leanback-only app without CATEGORY_DEFAULT, so it doubles as the fixture. */
@RunWith(AndroidJUnit4::class)
class LeanbackLaunchTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext
    private val pkg = context.packageName

    @Test
    fun oldImplicitIntentResolvesButCannotStart() {
        assertNull(context.packageManager.getLaunchIntentForPackage(pkg))
        val implicit = Intent(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LEANBACK_LAUNCHER)
            .setPackage(pkg)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        assertNotNull(context.packageManager.resolveActivity(implicit, 0))
        assertThrows(ActivityNotFoundException::class.java) { context.startActivity(implicit) }
    }

    @Test
    fun bestLaunchIntentStartsLeanbackOnlyApp() {
        val monitor = instrumentation.addMonitor(context.getBestLaunchIntent(pkg)!!.component!!.className, null, false)
        val intent = context.getBestLaunchIntent(pkg)
        assertNotNull(intent?.component)
        context.startActivity(intent!!.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        assertNotNull(instrumentation.waitForMonitorWithTimeout(monitor, 30_000))
    }
}
