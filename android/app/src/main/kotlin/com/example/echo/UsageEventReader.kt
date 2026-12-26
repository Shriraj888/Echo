package com.example.echo

import android.Manifest
import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Process
import androidx.core.content.ContextCompat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * Thin Android UsageStatsManager reader that returns normalized event maps
 * matching Echo's shared `ActivityObservation` contract.
 *
 * Does not inspect URLs, page titles, screen content, or background services.
 */
class UsageEventReader(private val context: Context) {
    private val seenEventKeys = LinkedHashSet<String>()
    private val maxSeenKeys = 512
    private val labelCache = HashMap<String, String>()
    private var launcherPackages: Set<String>? = null

    private val isoFormatter = ThreadLocal.withInitial {
        SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).apply {
            timeZone = TimeZone.getTimeZone("UTC")
        }
    }

    fun resetSession() {
        seenEventKeys.clear()
        launcherPackages = null
    }

    fun readNewForegroundEvents(startTimeMs: Long, endTimeMs: Long): List<Map<String, Any?>> {
        if (endTimeMs <= startTimeMs) return emptyList()
        val usageStatsManager =
            context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
                ?: return emptyList()

        val events = try {
            usageStatsManager.queryEvents(startTimeMs, endTimeMs)
        } catch (_: SecurityException) {
            return emptyList()
        } ?: return emptyList()

        val ignoredPackages = buildIgnoredPackages()
        val event = UsageEvents.Event()
        val results = ArrayList<Map<String, Any?>>()

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (!isForegroundEvent(event.eventType)) continue

            val pkg = event.packageName ?: continue
            if (pkg.isBlank() || ignoredPackages.contains(pkg)) continue

            val dedupKey = "$pkg|${event.timeStamp}|${event.eventType}"
            if (!rememberEventKey(dedupKey)) continue

            val timestampIso = isoFormatter.get()?.format(Date(event.timeStamp))
                ?: continue

            results.add(
                mapOf(
                    "eventId" to "android_${pkg}_${event.timeStamp}_${event.eventType}",
                    "observedAt" to timestampIso,
                    "platform" to "android",
                    "kind" to "application",
                    "identifier" to pkg,
                    "displayName" to resolveAppLabel(pkg),
                    // UsageStatsManager alone does not expose browser URLs or titles.
                    "title" to null,
                    "channel" to null,
                    "source" to "usage_stats",
                    "granularity" to "application",
                    "confidence" to 1.0,
                    "isForeground" to true,
                    "collectorVersion" to "android-1.0",
                ),
            )
        }
        return results
    }

    private fun isForegroundEvent(eventType: Int): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            eventType == UsageEvents.Event.ACTIVITY_RESUMED
        } else {
            @Suppress("DEPRECATION")
            eventType == UsageEvents.Event.MOVE_TO_FOREGROUND
        }
    }

    private fun rememberEventKey(key: String): Boolean {
        if (seenEventKeys.contains(key)) return false
        seenEventKeys.add(key)
        while (seenEventKeys.size > maxSeenKeys) {
            val oldest = seenEventKeys.iterator()
            if (oldest.hasNext()) {
                oldest.next()
                oldest.remove()
            }
        }
        return true
    }

    private fun buildIgnoredPackages(): Set<String> {
        val ignored = HashSet<String>()
        ignored.add(context.packageName)
        ignored.add("com.android.systemui")
        ignored.addAll(getLauncherPackages())
        return ignored
    }

    private fun getLauncherPackages(): Set<String> {
        val cached = launcherPackages
        if (cached != null) return cached

        val resolved = HashSet<String>()
        try {
            val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_HOME)
            }
            val matches = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.packageManager.queryIntentActivities(
                    homeIntent,
                    PackageManager.ResolveInfoFlags.of(0L),
                )
            } else {
                @Suppress("DEPRECATION")
                context.packageManager.queryIntentActivities(homeIntent, 0)
            }
            for (info in matches) {
                val pkg = info.activityInfo?.packageName
                if (!pkg.isNullOrBlank()) resolved.add(pkg)
            }
        } catch (_: Exception) {
            // Leave empty if launcher query fails on a restricted device.
        }
        launcherPackages = resolved
        return resolved
    }

    fun resolveAppLabel(packageName: String): String {
        labelCache[packageName]?.let { return it }

        val label = try {
            val pm = context.packageManager
            val appInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getApplicationInfo(
                    packageName,
                    PackageManager.ApplicationInfoFlags.of(0L),
                )
            } else {
                @Suppress("DEPRECATION")
                pm.getApplicationInfo(packageName, 0)
            }
            pm.getApplicationLabel(appInfo).toString().takeIf { it.isNotBlank() }
        } catch (_: Exception) {
            null
        } ?: formatFallbackLabel(packageName)

        labelCache[packageName] = label
        return label
    }

    companion object {
        fun hasUsageStatsPermission(context: Context): Boolean {
            val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager
                ?: return false
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName,
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName,
                )
            }
            return when (mode) {
                AppOpsManager.MODE_ALLOWED -> true
                AppOpsManager.MODE_DEFAULT ->
                    context.checkCallingOrSelfPermission(
                        Manifest.permission.PACKAGE_USAGE_STATS,
                    ) == PackageManager.PERMISSION_GRANTED
                else -> false
            }
        }

        fun getNotificationPermissionStatus(context: Context): String {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                return "notRequired"
            }
            val granted = ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
            return if (granted) "granted" else "denied"
        }

        fun listLaunchableApps(context: Context): List<Map<String, String>> {
            val pm = context.packageManager
            val intent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_LAUNCHER)
            }
            val matches = try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    pm.queryIntentActivities(
                        intent,
                        PackageManager.ResolveInfoFlags.of(0L),
                    )
                } else {
                    @Suppress("DEPRECATION")
                    pm.queryIntentActivities(intent, 0)
                }
            } catch (_: Exception) {
                return emptyList()
            }

            val seen = HashSet<String>()
            val apps = ArrayList<Map<String, String>>()
            for (info in matches) {
                val pkg = info.activityInfo?.packageName ?: continue
                if (pkg == context.packageName || !seen.add(pkg)) continue
                val label = info.loadLabel(pm)?.toString()?.takeIf { it.isNotBlank() }
                    ?: formatFallbackLabel(pkg)
                apps.add(
                    mapOf(
                        "packageName" to pkg,
                        "displayName" to label,
                    ),
                )
            }
            apps.sortBy { it["displayName"]?.lowercase(Locale.ROOT) ?: "" }
            return apps
        }

        private fun formatFallbackLabel(packageName: String): String {
            val tail = packageName.substringAfterLast('.').replace('_', ' ').trim()
            if (tail.isEmpty()) return packageName
            return tail.replaceFirstChar { ch ->
                if (ch.isLowerCase()) ch.titlecase(Locale.ROOT) else ch.toString()
            }
        }
    }
}
