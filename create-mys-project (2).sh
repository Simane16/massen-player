#!/bin/bash
set -e

ROOT="MY-S"
APP="$ROOT/app"
SRC="$APP/src/main"
JAVA="$SRC/java/com/mys/launcher"
FOOT="$JAVA/football"
RES="$SRC/res"

mkdir -p "$JAVA" "$FOOT" "$RES/layout" "$RES/values" "$RES/drawable"

cat > "$ROOT/settings.gradle.kts" <<'EOF'
pluginManagement {
    repositories { google(); mavenCentral(); gradlePluginPortal() }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories { google(); mavenCentral() }
}
rootProject.name = "MY-S"
include(":app")
EOF

cat > "$ROOT/build.gradle.kts" <<'EOF'
plugins {
    id("com.android.application") version "8.1.4" apply false
    id("org.jetbrains.kotlin.android") version "1.9.22" apply false
}
EOF

cat > "$ROOT/gradle.properties" <<'EOF'
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
kotlin.code.style=official
android.nonTransitiveRClass=true
EOF

cat > "$APP/build.gradle.kts" <<'EOF'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.mys.launcher"
    compileSdk = 34

    defaultConfig {
        applicationId = "com.mys.launcher"
        minSdk = 24
        targetSdk = 34
        versionCode = 1
        versionName = "1.0"
    }
    buildTypes {
        release {
            isMinifyEnabled = false
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
}

dependencies {
    implementation("androidx.core:core-ktx:1.12.0")
    implementation("androidx.appcompat:appcompat:1.6.1")
    implementation("androidx.recyclerview:recyclerview:1.3.2")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.7.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.7.3")
    implementation("dev.rikka.shizuku:api:13.1.5")
    implementation("dev.rikka.shizuku:provider:13.1.5")
    implementation("com.squareup.retrofit2:retrofit:2.9.0")
    implementation("com.squareup.retrofit2:converter-gson:2.9.0")
    implementation("com.squareup.okhttp3:okhttp:4.12.0")
    implementation("org.jsoup:jsoup:1.17.2")
    implementation("io.coil-kt:coil:2.5.0")
}
EOF

cat > "$APP/proguard-rules.pro" <<'EOF'
-keep class rikka.shizuku.** { *; }
-keep class moe.shizuku.** { *; }
-keep class com.mys.launcher.** { *; }
-keep class com.mys.launcher.football.** { *; }
EOF

cat > "$SRC/AndroidManifest.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
    <uses-permission android:name="android.permission.QUERY_ALL_PACKAGES" />
    <uses-feature android:name="android.software.leanback" android:required="false" />
    <uses-feature android:name="android.hardware.touchscreen" android:required="false" />

    <application
        android:allowBackup="true"
        android:icon="@drawable/ic_launcher"
        android:banner="@drawable/ic_launcher"
        android:label="@string/app_name"
        android:theme="@style/Theme.MyS">

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTask"
            android:screenOrientation="landscape"
            android:stateNotNeeded="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.HOME" />
                <category android:name="android.intent.category.DEFAULT" />
            </intent-filter>
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LEANBACK_LAUNCHER" />
            </intent-filter>
        </activity>

        <activity android:name=".SettingsActivity" android:exported="false" android:screenOrientation="landscape" />
        <activity android:name=".FootballActivity" android:exported="false" android:screenOrientation="landscape" />

        <provider
            android:name="rikka.shizuku.ShizukuProvider"
            android:authorities="${applicationId}.shizuku"
            android:enabled="true"
            android:exported="true"
            android:multiprocess="false"
            android:permission="android.permission.INTERACT_ACROSS_USERS_FULL" />
    </application>
</manifest>
EOF

cat > "$JAVA/AppInfo.kt" <<'EOF'
package com.mys.launcher

import android.graphics.drawable.Drawable

data class AppInfo(
    val packageName: String,
    val name: String,
    val icon: Drawable,
    val isSystem: Boolean,
    val isEnabled: Boolean,
    val isSuspended: Boolean
)
EOF

cat > "$JAVA/PackageUtils.kt" <<'EOF'
package com.mys.launcher

import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager

object PackageUtils {
    fun loadLaunchableApps(context: Context): List<AppInfo> {
        val pm = context.packageManager
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val leanback = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LEANBACK_LAUNCHER)
        val all = (pm.queryIntentActivities(launcher, 0) + pm.queryIntentActivities(leanback, 0))
            .map { it.activityInfo.applicationInfo }.distinctBy { it.packageName }
        return all.map { it.toAppInfo(pm) }.filter { it.isEnabled }.sortedBy { it.name.lowercase() }
    }

    fun loadAllApps(context: Context): List<AppInfo> {
        val pm = context.packageManager
        return pm.getInstalledApplications(PackageManager.MATCH_DISABLED_COMPONENTS)
            .map { it.toAppInfo(pm) }
            .sortedWith(compareBy({ !it.isSystem }, { it.name.lowercase() }))
    }

    private fun ApplicationInfo.toAppInfo(pm: PackageManager): AppInfo {
        val isSystem = (flags and ApplicationInfo.FLAG_SYSTEM) != 0 ||
                       (flags and ApplicationInfo.FLAG_UPDATED_SYSTEM_APP) != 0
        val suspended = (flags and ApplicationInfo.FLAG_SUSPENDED) != 0
        return AppInfo(
            packageName = packageName,
            name = loadLabel(pm).toString(),
            icon = loadIcon(pm) ?: pm.defaultActivityIcon,
            isSystem = isSystem,
            isEnabled = enabled && !suspended,
            isSuspended = suspended
        )
    }
}
EOF

cat > "$JAVA/ShizukuManager.kt" <<'EOF'
package com.mys.launcher

import android.content.pm.PackageManager
import rikka.shizuku.Shizuku

object ShizukuManager {
    const val REQUEST_CODE = 1001

    fun isRunning(): Boolean = try { Shizuku.pingBinder() } catch (t: Throwable) { false }

    fun hasPermission(): Boolean = try {
        isRunning() && Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
    } catch (t: Throwable) { false }

    fun requestPermission() {
        if (isRunning()) try { Shizuku.requestPermission(REQUEST_CODE) } catch (t: Throwable) {}
    }

    fun exec(command: String): Result<String> {
        if (!hasPermission()) return Result.failure(Exception("Permission Shizuku absente"))
        return try {
            val m = Shizuku::class.java.getDeclaredMethod(
                "newProcess",
                Array<String>::class.java,
                Array<String>::class.java,
                String::class.java
            )
            m.isAccessible = true
            val process = m.invoke(null, arrayOf("sh", "-c", command), null, null) as Process
            val stdout = process.inputStream.bufferedReader().readText()
            val stderr = process.errorStream.bufferedReader().readText()
            val code = process.waitFor()
            if (code == 0) Result.success(stdout)
            else Result.failure(Exception("Code $code : ${stderr.ifBlank { stdout }}"))
        } catch (t: Throwable) { Result.failure(t) }
    }

    fun suspendApp(pkg: String) = exec("pm suspend $pkg")
    fun unsuspendApp(pkg: String) = exec("pm unsuspend $pkg")
    fun disableApp(pkg: String) = exec("pm disable-user --user 0 $pkg")
    fun enableApp(pkg: String) = exec("pm enable $pkg")
    fun setAsHome(pkg: String) = exec("cmd package set-home-activity $pkg/.MainActivity")
}
EOF

cat > "$JAVA/StreamingApps.kt" <<'EOF'
package com.mys.launcher

object StreamingApps {
    val KNOWN_STREAMING = listOf(
        "com.netflix.ninja",
        "com.amazon.amazonvideo.livingroom",
        "com.disney.disneyplus",
        "com.google.android.youtube.tv",
        "com.google.android.youtube.tvkids",
        "com.google.android.videos",
        "com.google.android.music",
        "com.spotify.tv.android",
        "com.plexapp.android",
        "com.apple.atve.androidtv.appletv",
        "tv.molotov.app",
        "com.canal.android.canal",
        "com.canal.android.canalplus",
        "com.orange.ocs",
        "com.rmc.rmcsport",
        "org.videolan.vlc",
        "org.xbmc.kodi",
        "tv.twitch.android.app"
    )

    val CRITICAL_BLACKLIST = setOf(
        "fr.bouyguestelecom.tv.bbui",
        "com.android.tv.settings",
        "com.google.android.gms",
        "com.google.android.gsf",
        "com.android.systemui",
        "com.android.providers.settings",
        "com.android.tv",
        "fr.bouyguestelecom.tv"
    )

    fun isSafeToDisable(pkg: String): Boolean = pkg !in CRITICAL_BLACKLIST
}
EOF

cat > "$JAVA/AppGridAdapter.kt" <<'EOF'
package com.mys.launcher

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import androidx.recyclerview.widget.RecyclerView

class AppGridAdapter(
    private var apps: List<AppInfo> = emptyList(),
    private val onClick: (AppInfo) -> Unit
) : RecyclerView.Adapter<AppGridAdapter.VH>() {

    class VH(view: View) : RecyclerView.ViewHolder(view) {
        val icon: ImageView = view.findViewById(R.id.app_icon)
        val name: TextView = view.findViewById(R.id.app_name)
        val root: View = view
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int) = VH(
        LayoutInflater.from(parent.context).inflate(R.layout.item_app, parent, false)
    )

    override fun onBindViewHolder(holder: VH, position: Int) {
        val app = apps[position]
        holder.name.text = app.name
        holder.icon.setImageDrawable(app.icon)
        holder.root.setOnClickListener { onClick(app) }
    }

    override fun getItemCount() = apps.size
    fun submit(newList: List<AppInfo>) { apps = newList; notifyDataSetChanged() }
}
EOF

cat > "$JAVA/AppManageAdapter.kt" <<'EOF'
package com.mys.launcher

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import androidx.recyclerview.widget.RecyclerView

class AppManageAdapter(
    private var apps: List<AppInfo> = emptyList(),
    private val onAction: (AppInfo) -> Unit
) : RecyclerView.Adapter<AppManageAdapter.VH>() {

    class VH(view: View) : RecyclerView.ViewHolder(view) {
        val icon: ImageView = view.findViewById(R.id.app_icon)
        val name: TextView = view.findViewById(R.id.app_name)
        val pkg: TextView = view.findViewById(R.id.app_package)
        val status: TextView = view.findViewById(R.id.app_status)
        val action: TextView = view.findViewById(R.id.app_action)
        val root: View = view
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int) = VH(
        LayoutInflater.from(parent.context).inflate(R.layout.item_manage_app, parent, false)
    )

    override fun onBindViewHolder(holder: VH, position: Int) {
        val app = apps[position]
        holder.icon.setImageDrawable(app.icon)
        holder.name.text = app.name
        holder.pkg.text = app.packageName
        holder.status.text = if (app.isEnabled) "Activée" else "Désactivée"
        holder.action.text = if (app.isEnabled) "Suspendre" else "Réactiver"
        holder.root.setOnClickListener { onAction(app) }
    }

    override fun getItemCount() = apps.size
    fun submit(newList: List<AppInfo>) { apps = newList; notifyDataSetChanged() }
}
EOF

cat > "$JAVA/MatchAdapter.kt" <<'EOF'
package com.mys.launcher

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.recyclerview.widget.RecyclerView
import com.mys.launcher.football.Match

class MatchAdapter(private var matches: List<Match> = emptyList()) : RecyclerView.Adapter<MatchAdapter.VH>() {
    class VH(view: View) : RecyclerView.ViewHolder(view) {
        val comp: TextView = view.findViewById(R.id.match_competition)
        val home: TextView = view.findViewById(R.id.match_home)
        val away: TextView = view.findViewById(R.id.match_away)
        val score: TextView = view.findViewById(R.id.match_score)
        val status: TextView = view.findViewById(R.id.match_status)
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int) = VH(
        LayoutInflater.from(parent.context).inflate(R.layout.item_match, parent, false)
    )

    override fun onBindViewHolder(holder: VH, position: Int) {
        val m = matches[position]
        holder.comp.text = m.competition
        holder.home.text = m.homeTeam
        holder.away.text = m.awayTeam
        holder.score.text = if (m.homeScore != null && m.awayScore != null) "${m.homeScore} - ${m.awayScore}" else "vs"
        holder.status.text = when {
            m.isLive -> "🔴 ${m.minute ?: ""}'"
            m.isFinished -> "Terminé"
            else -> m.utcDate.take(16).replace("T", " ")
        }
    }

    override fun getItemCount() = matches.size
    fun submit(n: List<Match>) { matches = n; notifyDataSetChanged() }
}
EOF

cat > "$JAVA/MainActivity.kt" <<'EOF'
package com.mys.launcher

import android.content.Intent
import android.os.Bundle
import android.widget.ImageButton
import android.widget.Toast
import androidx.appcompat.app.AppCompatActivity
import androidx.lifecycle.lifecycleScope
import androidx.recyclerview.widget.GridLayoutManager
import androidx.recyclerview.widget.RecyclerView
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class MainActivity : AppCompatActivity() {

    private lateinit var grid: RecyclerView
    private lateinit var adapter: AppGridAdapter

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        grid = findViewById(R.id.app_grid)
        grid.layoutManager = GridLayoutManager(this, 5)
        adapter = AppGridAdapter(emptyList()) { launchApp(it) }
        grid.adapter = adapter

        findViewById<ImageButton>(R.id.btn_settings).setOnClickListener {
            startActivity(Intent(this, SettingsActivity::class.java))
        }
        findViewById<ImageButton>(R.id.btn_football).setOnClickListener {
            startActivity(Intent(this, FootballActivity::class.java))
        }
        refresh()
    }

    override fun onResume() { super.onResume(); refresh() }

    private fun refresh() {
        lifecycleScope.launch {
            val apps = withContext(Dispatchers.IO) { PackageUtils.loadLaunchableApps(this@MainActivity) }
            adapter.submit(apps)
            if (apps.isNotEmpty()) grid.post { grid.requestFocus() }
        }
    }

    private fun launchApp(app: AppInfo) {
        val pm = packageManager
        val intent = pm.getLaunchIntentForPackage(app.packageName)
            ?: Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_LEANBACK_LAUNCHER)
                setPackage(app.packageName)
            }
        try { startActivity(intent) }
        catch (t: Throwable) {
            Toast.makeText(this, "Impossible de lancer ${app.name}", Toast.LENGTH_SHORT).show()
        }
    }
}
EOF

cat > "$JAVA/SettingsActivity.kt" <<'EOF'
package com.mys.launcher

import android.os.Bundle
import android.widget.Button
import android.widget.TextView
import android.widget.Toast
import androidx.appcompat.app.AlertDialog
import androidx.appcompat.app.AppCompatActivity
import androidx.lifecycle.lifecycleScope
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class SettingsActivity : AppCompatActivity() {

    private lateinit var status: TextView
    private lateinit var list: RecyclerView
    private lateinit var adapter: AppManageAdapter
    private lateinit var btnRequest: Button
    private lateinit var btnHome: Button
    private lateinit var btnQuickClean: Button

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_settings)

        status = findViewById(R.id.tv_status)
        btnRequest = findViewById(R.id.btn_request)
        btnHome = findViewById(R.id.btn_home)
        btnQuickClean = findViewById(R.id.btn_quick_clean)
        list = findViewById(R.id.app_list)
        list.layoutManager = LinearLayoutManager(this)
        adapter = AppManageAdapter(emptyList()) { toggleApp(it) }
        list.adapter = adapter

        btnRequest.setOnClickListener {
            ShizukuManager.requestPermission()
            Toast.makeText(this, "Autorisez MY-S dans Shizuku", Toast.LENGTH_LONG).show()
        }
        btnHome.setOnClickListener {
            ShizukuManager.setAsHome(packageName)
                .onSuccess { Toast.makeText(this, "MY-S défini comme launcher", Toast.LENGTH_SHORT).show() }
                .onFailure { Toast.makeText(this, "Échec: ${it.message}", Toast.LENGTH_LONG).show() }
        }
        btnQuickClean.setOnClickListener { showQuickCleanDialog() }
    }

    override fun onResume() { super.onResume(); updateStatus(); loadApps() }

    private fun updateStatus() {
        val running = ShizukuManager.isRunning()
        val perm = ShizukuManager.hasPermission()
        status.text = when {
            !running -> "Shizuku : non démarré ❌"
            !perm    -> "Shizuku : actif, permission non accordée ⚠️"
            else     -> "Shizuku : prêt ✅"
        }
        btnRequest.isEnabled = running && !perm
        btnHome.isEnabled = perm
        btnQuickClean.isEnabled = perm
    }

    private fun loadApps() {
        lifecycleScope.launch {
            val apps = withContext(Dispatchers.IO) { PackageUtils.loadAllApps(this@SettingsActivity) }
            adapter.submit(apps)
        }
    }

    private fun toggleApp(app: AppInfo) {
        if (!ShizukuManager.hasPermission()) {
            Toast.makeText(this, "Permission Shizuku requise", Toast.LENGTH_LONG).show(); return
        }
        if (app.isEnabled && (app.packageName == packageName ||
                    app.packageName == "moe.shizuku.privileged.api" ||
                    !StreamingApps.isSafeToDisable(app.packageName))) {
            Toast.makeText(this, "${app.name} est protégée", Toast.LENGTH_LONG).show(); return
        }
        lifecycleScope.launch {
            val result = withContext(Dispatchers.IO) {
                when {
                    app.isEnabled -> ShizukuManager.suspendApp(app.packageName)
                    app.isSuspended -> ShizukuManager.unsuspendApp(app.packageName)
                    else -> ShizukuManager.enableApp(app.packageName)
                }
            }
            result.onSuccess {
                Toast.makeText(this@SettingsActivity,
                    if (app.isEnabled) "${app.name} suspendue" else "${app.name} réactivée",
                    Toast.LENGTH_SHORT).show()
                loadApps()
            }.onFailure {
                Toast.makeText(this@SettingsActivity, "Échec: ${it.message}", Toast.LENGTH_LONG).show()
            }
        }
    }

    private fun showQuickCleanDialog() {
        if (!ShizukuManager.hasPermission()) {
            Toast.makeText(this, "Permission Shizuku requise", Toast.LENGTH_LONG).show(); return
        }
        lifecycleScope.launch {
            val installed = withContext(Dispatchers.IO) {
                PackageUtils.loadAllApps(this@SettingsActivity).filter {
                    it.packageName in StreamingApps.KNOWN_STREAMING &&
                    it.isEnabled && StreamingApps.isSafeToDisable(it.packageName)
                }
            }
            if (installed.isEmpty()) {
                Toast.makeText(this@SettingsActivity, "Aucune application streaming activée", Toast.LENGTH_LONG).show(); return@launch
            }
            val names = installed.joinToString("\n• ") { it.name }
            AlertDialog.Builder(this@SettingsActivity)
                .setTitle("Suspendre ${installed.size} application(s) ?")
                .setMessage("Ces applications seront suspendues :\n• $names\n\nRéversible.")
                .setPositiveButton("Suspendre tout") { _, _ -> suspendAll(installed) }
                .setNegativeButton("Annuler", null).show()
        }
    }

    private fun suspendAll(apps: List<AppInfo>) {
        lifecycleScope.launch {
            val results = apps.map { app ->
                async(Dispatchers.IO) { app to ShizukuManager.suspendApp(app.packageName) }
            }.awaitAll()
            val success = results.count { it.second.isSuccess }
            Toast.makeText(this@SettingsActivity, "✅ $success application(s) suspendue(s)", Toast.LENGTH_LONG).show()
            loadApps()
        }
    }
}
EOF

cat > "$JAVA/FootballActivity.kt" <<'EOF'
package com.mys.launcher

import android.os.Bundle
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.lifecycle.lifecycleScope
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.mys.launcher.football.*
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import okhttp3.OkHttpClient
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory
import java.util.concurrent.TimeUnit

class FootballActivity : AppCompatActivity() {
    private lateinit var adapter: MatchAdapter
    private lateinit var bigMatchTv: TextView
    private lateinit var repository: FootballRepository

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_football)

        bigMatchTv = findViewById(R.id.big_match_tv)
        val list = findViewById<RecyclerView>(R.id.match_list)
        list.layoutManager = LinearLayoutManager(this)
        adapter = MatchAdapter()
        list.adapter = adapter

        repository = buildRepository()
        loadData()
        startAutoRefresh()
    }

    private fun buildRepository(): FootballRepository {
        val client = OkHttpClient.Builder()
            .connectTimeout(10, TimeUnit.SECONDS)
            .readTimeout(10, TimeUnit.SECONDS).build()

        val espnApi = Retrofit.Builder()
            .baseUrl("https://site.api.espn.com/")
            .client(client).addConverterFactory(GsonConverterFactory.create()).build()
            .create(EspnApiService::class.java)

        val koooraApi = Retrofit.Builder()
            .baseUrl("https://api-koora-production.up.railway.app/")
            .client(client).addConverterFactory(GsonConverterFactory.create()).build()
            .create(KoooraApiService::class.java)

        val sources = listOf<FootballDataSource>(
            EspnDataSource(espnApi),
            KoooraDataSource(koooraApi),
            LiveOnSatDataSource()
        )
        return FootballRepository(sources, FootballCache(applicationContext))
    }

    private fun loadData() {
        lifecycleScope.launch {
            val live = withContext(Dispatchers.IO) { repository.getLiveMatches() }
            val today = withContext(Dispatchers.IO) { repository.getTodayMatches() }
            val big = withContext(Dispatchers.IO) { repository.getBigMatch() }

            bigMatchTv.text = if (big != null)
                "🔥 Big match : ${big.homeTeam} vs ${big.awayTeam}\n${big.utcDate.take(16).replace("T", " ")}"
            else "Pas de big match cette semaine"

            adapter.submit(if (live.isNotEmpty()) live + today.filter { !it.isLive } else today)
        }
    }

    private fun startAutoRefresh() {
        lifecycleScope.launch {
            while (true) { delay(60_000); loadData() }
        }
    }
}
EOF

cat > "$FOOT/Match.kt" <<'EOF'
package com.mys.launcher.football

data class Match(
    val id: Int,
    val homeTeam: String,
    val awayTeam: String,
    val homeScore: Int?,
    val awayScore: Int?,
    val status: String,
    val minute: Int?,
    val competition: String,
    val utcDate: String,
    val homeCrestUrl: String? = null,
    val awayCrestUrl: String? = null
) {
    val isLive: Boolean get() = status == "in"
    val isFinished: Boolean get() = status == "post"
    val isScheduled: Boolean get() = status == "pre"
}
EOF

cat > "$FOOT/FootballDataSource.kt" <<'EOF'
package com.mys.launcher.football

interface FootballDataSource {
    val name: String
    suspend fun fetchLiveMatches(): List<Match>
    suspend fun fetchTodayMatches(): List<Match>
    suspend fun fetchBigMatchOfWeek(): Match?
}
EOF

cat > "$FOOT/EspnDataSource.kt" <<'EOF'
package com.mys.launcher.football

import retrofit2.http.GET
import retrofit2.http.Path
import retrofit2.http.Query

interface EspnApiService {
    @GET("apis/site/v2/sports/soccer/{league}/scoreboard")
    suspend fun getScoreboard(
        @Path("league") league: String,
        @Query("dates") dates: String? = null
    ): EspnResponse
}

data class EspnResponse(val events: List<EspnEvent> = emptyList())
data class EspnEvent(val id: String, val date: String, val status: EspnStatus, val competitions: List<EspnCompetition>)
data class EspnStatus(val type: EspnStatusType, val displayClock: String? = null)
data class EspnStatusType(val state: String)
data class EspnCompetition(val competitors: List<EspnCompetitor>)
data class EspnCompetitor(val homeAway: String, val score: String? = null, val team: EspnTeam)
data class EspnTeam(val displayName: String, val logo: String? = null)

class EspnDataSource(
    private val api: EspnApiService,
    private val leagues: List<String> = listOf("eng.1", "esp.1", "ita.1", "fra.1", "uefa.champions")
) : FootballDataSource {
    override val name = "ESPN"

    override suspend fun fetchLiveMatches(): List<Match> = fetchAllLeagues().filter { it.isLive }
    override suspend fun fetchTodayMatches(): List<Match> = fetchAllLeagues()

    override suspend fun fetchBigMatchOfWeek(): Match? {
        val all = fetchAllLeagues()
        return all.firstOrNull { m ->
            val combined = "${m.homeTeam} ${m.awayTeam}".lowercase()
            listOf("real madrid", "barcelona", "milan", "inter", "psg", "marseille", "bayern", "juventus")
                .any { it in combined }
        } ?: all.firstOrNull()
    }

    private suspend fun fetchAllLeagues(): List<Match> =
        leagues.flatMap { league ->
            try { api.getScoreboard(league).events.map { it.toMatch(league) } }
            catch (e: Exception) { emptyList() }
        }

    private fun EspnEvent.toMatch(league: String): Match {
        val comp = competitions.firstOrNull() ?: return Match(
            id.toIntOrNull() ?: 0, "?", "?", null, null, "pre", null, league, date
        )
        val home = comp.competitors.firstOrNull { it.homeAway == "home" }
        val away = comp.competitors.firstOrNull { it.homeAway == "away" }
        return Match(
            id = id.toIntOrNull() ?: 0,
            homeTeam = home?.team?.displayName ?: "?",
            awayTeam = away?.team?.displayName ?: "?",
            homeScore = home?.score?.toIntOrNull(),
            awayScore = away?.score?.toIntOrNull(),
            status = status.type.state,
            minute = status.displayClock?.filter { it.isDigit() }?.toIntOrNull(),
            competition = league,
            utcDate = date,
            homeCrestUrl = home?.team?.logo,
            awayCrestUrl = away?.team?.logo
        )
    }
}
EOF

cat > "$FOOT/KoooraDataSource.kt" <<'EOF'
package com.mys.launcher.football

import retrofit2.http.GET

interface KoooraApiService {
    @GET("api/football/live") suspend fun getLive(): KoooraResponse
    @GET("api/football/today") suspend fun getToday(): KoooraResponse
}

data class KoooraResponse(val data: List<KoooraMatch> = emptyList())
data class KoooraMatch(val fixture: KoooraFixture, val league: KoooraLeague, val teams: KoooraTeams, val goals: KoooraGoals)
data class KoooraFixture(val id: Int, val date: String, val status: KoooraStatus)
data class KoooraStatus(val short: String, val elapsed: Int? = null)
data class KoooraLeague(val name: String)
data class KoooraTeams(val home: KoooraTeam, val away: KoooraTeam)
data class KoooraTeam(val name: String, val logo: String? = null)
data class KoooraGoals(val home: Int? = null, val away: Int? = null)

class KoooraDataSource(private val api: KoooraApiService) : FootballDataSource {
    override val name = "Kooora"

    override suspend fun fetchLiveMatches(): List<Match> =
        try { api.getLive().data.map { it.toMatch() } } catch (e: Exception) { emptyList() }

    override suspend fun fetchTodayMatches(): List<Match> =
        try { api.getToday().data.map { it.toMatch() } } catch (e: Exception) { emptyList() }

    override suspend fun fetchBigMatchOfWeek(): Match? = null

    private fun KoooraMatch.toMatch(): Match {
        val state = when (fixture.status.short.uppercase()) {
            "1H", "2H", "HT", "ET", "P", "LIVE" -> "in"
            "FT", "AET", "PEN" -> "post"
            else -> "pre"
        }
        return Match(
            id = fixture.id,
            homeTeam = teams.home.name,
            awayTeam = teams.away.name,
            homeScore = goals.home,
            awayScore = goals.away,
            status = state,
            minute = fixture.status.elapsed,
            competition = league.name,
            utcDate = fixture.date,
            homeCrestUrl = teams.home.logo,
            awayCrestUrl = teams.away.logo
        )
    }
}
EOF

cat > "$FOOT/LiveOnSatDataSource.kt" <<'EOF'
package com.mys.launcher.football

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.jsoup.Jsoup

class LiveOnSatDataSource : FootballDataSource {
    override val name = "LiveOnSat"

    override suspend fun fetchLiveMatches(): List<Match> = withContext(Dispatchers.IO) {
        try {
            val doc = Jsoup.connect("https://www.liveonsat.com/los_socc_uk.php")
                .userAgent("Mozilla/5.0 (Android TV)")
                .timeout(15_000).get()
            doc.select("table.losTable tr").mapNotNull { row ->
                val cells = row.select("td")
                if (cells.size >= 4) Match(
                    0, cells[1].text(), cells[2].text(), null, null,
                    "pre", null, cells[0].text(), cells[3].text()
                ) else null
            }
        } catch (e: Exception) { emptyList() }
    }

    override suspend fun fetchTodayMatches(): List<Match> = fetchLiveMatches()
    override suspend fun fetchBigMatchOfWeek(): Match? = null
}
EOF

cat > "$FOOT/FootballCache.kt" <<'EOF'
package com.mys.launcher.football

import android.content.Context
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken

class FootballCache(context: Context) {
    private val prefs = context.getSharedPreferences("football_cache", Context.MODE_PRIVATE)
    private val gson = Gson()

    fun saveLive(m: List<Match>) { prefs.edit().putString("live", gson.toJson(m)).apply() }
    fun loadLive(): List<Match> = try {
        gson.fromJson(prefs.getString("live", "[]") ?: "[]", object : TypeToken<List<Match>>() {}.type)
    } catch (e: Exception) { emptyList() }

    fun saveToday(m: List<Match>) { prefs.edit().putString("today", gson.toJson(m)).apply() }
    fun loadToday(): List<Match> = try {
        gson.fromJson(prefs.getString("today", "[]") ?: "[]", object : TypeToken<List<Match>>() {}.type)
    } catch (e: Exception) { emptyList() }
}
EOF

cat > "$FOOT/FootballRepository.kt" <<'EOF'
package com.mys.launcher.football

class FootballRepository(
    private val sources: List<FootballDataSource>,
    private val cache: FootballCache
) {
    suspend fun getLiveMatches(): List<Match> {
        sources.forEach { s ->
            try {
                val m = s.fetchLiveMatches()
                if (m.isNotEmpty()) { cache.saveLive(m); return m }
            } catch (e: Exception) {}
        }
        return cache.loadLive()
    }

    suspend fun getTodayMatches(): List<Match> {
        sources.forEach { s ->
            try {
                val m = s.fetchTodayMatches()
                if (m.isNotEmpty()) { cache.saveToday(m); return m }
            } catch (e: Exception) {}
        }
        return cache.loadToday()
    }

    suspend fun getBigMatch(): Match? {
        for (s in sources) try { s.fetchBigMatchOfWeek()?.let { return it } } catch (e: Exception) {}
        return null
    }
}
EOF

cat > "$RES/layout/activity_main.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="@color/background" android:padding="32dp">
    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
        android:orientation="horizontal" android:gravity="center_vertical" android:paddingBottom="24dp">
        <TextView android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
            android:text="@string/app_name" android:textColor="@color/text_primary"
            android:textSize="28sp" android:textStyle="bold"/>
        <ImageButton android:id="@+id/btn_football" android:layout_width="56dp" android:layout_height="56dp"
            android:layout_marginEnd="12dp" android:background="@drawable/bg_button"
            android:src="@drawable/ic_football" android:focusable="true" android:contentDescription="@string/football"/>
        <ImageButton android:id="@+id/btn_settings" android:layout_width="56dp" android:layout_height="56dp"
            android:background="@drawable/bg_button" android:src="@drawable/ic_settings"
            android:focusable="true" android:contentDescription="@string/settings"/>
    </LinearLayout>
    <androidx.recyclerview.widget.RecyclerView android:id="@+id/app_grid"
        android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1"
        android:clipToPadding="false" android:padding="8dp"/>
</LinearLayout>
EOF

cat > "$RES/layout/activity_football.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="@color/background" android:padding="32dp">
    <TextView android:layout_width="wrap_content" android:layout_height="wrap_content"
        android:text="@string/football_title" android:textColor="@color/text_primary"
        android:textSize="24sp" android:textStyle="bold"/>
    <TextView android:id="@+id/big_match_tv" android:layout_width="match_parent"
        android:layout_height="wrap_content" android:layout_marginTop="12dp" android:padding="16dp"
        android:background="@drawable/bg_match_item" android:text="@string/loading"
        android:textColor="@color/accent" android:textSize="16sp"/>
    <androidx.recyclerview.widget.RecyclerView android:id="@+id/match_list"
        android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1"
        android:layout_marginTop="16dp" android:clipToPadding="false"/>
</LinearLayout>
EOF

cat > "$RES/layout/activity_settings.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="@color/background" android:padding="32dp">
    <TextView android:layout_width="wrap_content" android:layout_height="wrap_content"
        android:text="@string/settings_title" android:textColor="@color/text_primary"
        android:textSize="24sp" android:textStyle="bold"/>
    <TextView android:id="@+id/tv_status" android:layout_width="wrap_content"
        android:layout_height="wrap_content" android:layout_marginTop="12dp"
        android:textColor="@color/text_secondary" android:textSize="16sp"/>
    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_marginTop="12dp" android:orientation="horizontal">
        <Button android:id="@+id/btn_request" android:layout_width="wrap_content"
            android:layout_height="wrap_content" android:background="@drawable/bg_button"
            android:text="@string/request_permission"/>
        <Button android:id="@+id/btn_home" android:layout_width="wrap_content"
            android:layout_height="wrap_content" android:layout_marginStart="12dp"
            android:background="@drawable/bg_button" android:text="@string/set_home"/>
        <Button android:id="@+id/btn_quick_clean" android:layout_width="wrap_content"
            android:layout_height="wrap_content" android:layout_marginStart="12dp"
            android:background="@drawable/bg_button" android:text="@string/quick_clean"/>
    </LinearLayout>
    <androidx.recyclerview.widget.RecyclerView android:id="@+id/app_list"
        android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1"
        android:layout_marginTop="16dp"/>
</LinearLayout>
EOF

cat > "$RES/layout/item_app.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="140dp" android:layout_height="140dp" android:layout_margin="8dp"
    android:orientation="vertical" android:gravity="center" android:padding="12dp"
    android:focusable="true" android:clickable="true" android:background="@drawable/bg_app_item">
    <ImageView android:id="@+id/app_icon" android:layout_width="72dp" android:layout_height="72dp"/>
    <TextView android:id="@+id/app_name" android:layout_width="match_parent"
        android:layout_height="wrap_content" android:gravity="center"
        android:textColor="@color/text_primary" android:textSize="13sp" android:maxLines="2"/>
</LinearLayout>
EOF

cat > "$RES/layout/item_manage_app.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_margin="4dp"
    android:orientation="horizontal" android:gravity="center_vertical" android:padding="12dp"
    android:focusable="true" android:clickable="true" android:background="@drawable/bg_manage_item">
    <ImageView android:id="@+id/app_icon" android:layout_width="48dp" android:layout_height="48dp"/>
    <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
        android:layout_weight="1" android:layout_marginStart="16dp" android:orientation="vertical">
        <TextView android:id="@+id/app_name" android:layout_width="wrap_content"
            android:layout_height="wrap_content" android:textColor="@color/text_primary" android:textSize="18sp"/>
        <TextView android:id="@+id/app_package" android:layout_width="wrap_content"
            android:layout_height="wrap_content" android:textColor="@color/text_secondary" android:textSize="12sp"/>
    </LinearLayout>
    <TextView android:id="@+id/app_status" android:layout_width="wrap_content"
        android:layout_height="wrap_content" android:layout_marginEnd="16dp"
        android:textColor="@color/accent" android:textSize="14sp"/>
    <TextView android:id="@+id/app_action" android:layout_width="wrap_content"
        android:layout_height="wrap_content" android:textColor="@color/text_primary"
        android:textSize="14sp" android:textStyle="bold"/>
</LinearLayout>
EOF

cat > "$RES/layout/item_match.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_margin="4dp"
    android:orientation="horizontal" android:gravity="center_vertical" android:padding="12dp"
    android:background="@drawable/bg_match_item">
    <TextView android:id="@+id/match_competition" android:layout_width="80dp"
        android:layout_height="wrap_content" android:textColor="@color/text_secondary" android:textSize="12sp"/>
    <TextView android:id="@+id/match_home" android:layout_width="0dp" android:layout_height="wrap_content"
        android:layout_weight="1" android:textColor="@color/text_primary" android:textSize="16sp" android:gravity="end"/>
    <TextView android:id="@+id/match_score" android:layout_width="80dp" android:layout_height="wrap_content"
        android:gravity="center" android:textColor="@color/accent" android:textSize="18sp" android:textStyle="bold"/>
    <TextView android:id="@+id/match_away" android:layout_width="0dp" android:layout_height="wrap_content"
        android:layout_weight="1" android:textColor="@color/text_primary" android:textSize="16sp"/>
    <TextView android:id="@+id/match_status" android:layout_width="120dp" android:layout_height="wrap_content"
        android:gravity="end" android:textColor="@color/text_secondary" android:textSize="12sp"/>
</LinearLayout>
EOF

cat > "$RES/values/colors.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="background">#0D1117</color>
    <color name="surface">#161B22</color>
    <color name="accent">#58A6FF</color>
    <color name="text_primary">#FFFFFF</color>
    <color name="text_secondary">#8B949E</color>
    <color name="focus_bg">#1F6FEB</color>
    <color name="pressed_bg">#30363D</color>
    <color name="item_bg">#21262D</color>
</resources>
EOF

cat > "$RES/values/strings.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">MY-S Launcher</string>
    <string name="settings">Paramètres</string>
    <string name="football">Football</string>
    <string name="settings_title">Gestion des applications</string>
    <string name="football_title">⚽ Scores en direct</string>
    <string name="loading">Chargement…</string>
    <string name="request_permission">Permission Shizuku</string>
    <string name="set_home">Définir comme launcher</string>
    <string name="quick_clean">Nettoyage rapide</string>
</resources>
EOF

cat > "$RES/values/themes.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="Theme.MyS" parent="Theme.AppCompat.NoActionBar">
        <item name="android:windowBackground">@color/background</item>
        <item name="android:windowNoTitle">true</item>
        <item name="colorAccent">@color/accent</item>
    </style>
</resources>
EOF

cat > "$RES/drawable/bg_app_item.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<selector xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:state_focused="true">
        <shape android:shape="rectangle">
            <solid android:color="@color/focus_bg"/>
            <corners android:radius="12dp"/>
            <stroke android:width="3dp" android:color="@color/accent"/>
        </shape>
    </item>
    <item>
        <shape android:shape="rectangle">
            <solid android:color="@color/item_bg"/>
            <corners android:radius="12dp"/>
        </shape>
    </item>
</selector>
EOF

cat > "$RES/drawable/bg_manage_item.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<selector xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:state_focused="true">
        <shape android:shape="rectangle">
            <solid android:color="@color/focus_bg"/>
            <corners android:radius="8dp"/>
            <stroke android:width="2dp" android:color="@color/accent"/>
        </shape>
    </item>
    <item>
        <shape android:shape="rectangle">
            <solid android:color="@color/item_bg"/>
            <corners android:radius="8dp"/>
        </shape>
    </item>
</selector>
EOF

cat > "$RES/drawable/bg_button.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<selector xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:state_focused="true">
        <shape android:shape="rectangle">
            <solid android:color="@color/focus_bg"/>
            <corners android:radius="8dp"/>
            <stroke android:width="2dp" android:color="@color/accent"/>
        </shape>
    </item>
    <item>
        <shape android:shape="rectangle">
            <solid android:color="@color/item_bg"/>
            <corners android:radius="8dp"/>
        </shape>
    </item>
</selector>
EOF

cat > "$RES/drawable/bg_match_item.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<selector xmlns:android="http://schemas.android.com/apk/res/android">
    <item>
        <shape android:shape="rectangle">
            <solid android:color="@color/item_bg"/>
            <corners android:radius="8dp"/>
        </shape>
    </item>
</selector>
EOF

cat > "$RES/drawable/ic_launcher.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#0D1117" android:pathData="M0,0h108v108h-108z"/>
    <path android:fillColor="#58A6FF" android:pathData="M24,30h60v8h-60zM24,50h60v8h-60zM24,70h60v8h-60z"/>
</vector>
EOF

cat > "$RES/drawable/ic_settings.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFF"
        android:pathData="M19.14,12.94c0.04,-0.3 0.06,-0.61 0.06,-0.94c0,-0.32 -0.02,-0.64 -0.07,-0.94l2.03,-1.58c0.18,-0.14 0.23,-0.41 0.12,-0.61l-1.92,-3.32c-0.12,-0.22 -0.37,-0.29 -0.59,-0.22l-2.39,0.96c-0.5,-0.38 -1.03,-0.7 -1.62,-0.94L14.4,2.81c-0.04,-0.24 -0.24,-0.41 -0.48,-0.41h-3.84c-0.24,0 -0.43,0.17 -0.47,0.41L9.25,5.35C8.66,5.59 8.12,5.92 7.63,6.29L5.24,5.33c-0.22,-0.08 -0.47,0 -0.59,0.22L2.74,8.87C2.62,9.08 2.66,9.34 2.86,9.48l2.03,1.58C4.84,11.36 4.8,11.69 4.8,12s0.02,0.64 0.07,0.94l-2.03,1.58c-0.18,0.14 -0.23,0.41 -0.12,0.61l1.92,3.32c0.12,0.22 0.37,0.29 0.59,0.22l2.39,-0.96c0.5,0.38 1.03,0.7 1.62,0.94l0.36,2.54c0.05,0.24 0.24,0.41 0.48,0.41h3.84c0.24,0 0.44,-0.17 0.47,-0.41l0.36,-2.54c0.59,-0.24 1.13,-0.56 1.62,-0.94l2.39,0.96c0.22,0.08 0.47,0 0.59,-0.22l1.92,-3.32c0.12,-0.22 0.07,-0.47 -0.12,-0.61L19.14,12.94zM12,15.6c-1.98,0 -3.6,-1.62 -3.6,-3.6s1.62,-3.6 3.6,-3.6s3.6,1.62 3.6,3.6S13.98,15.6 12,15.6z"/>
</vector>
EOF

cat > "$RES/drawable/ic_football.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFF"
        android:pathData="M12,2C6.48,2 2,6.48 2,12s4.48,10 10,10s10,-4.48 10,-10S17.52,2 12,2zM12,20c-4.41,0 -8,-3.59 -8,-8s3.59,-8 8,-8s8,3.59 8,8S16.41,20 12,20zM12,6l-3,2.5l1,3.5h4l1,-3.5L12,6zM9.5,15l-1.5,4c1.2,0.6 2.6,1 4,1s2.8,-0.4 4,-1l-1.5,-4h-5z"/>
</vector>
EOF

cat > "$ROOT/README.md" <<'EOF'
# MY-S Launcher

Launcher Android TV personnalisé pour Bbox 4K Bouygues.

## Fonctionnalités
- Grille d'applications
- Gestion avancée (suspend/unsuspend via Shizuku)
- Nettoyage rapide des apps streaming
- Scores football en direct (ESPN, Kooora, LiveOnSat)
- Big match de la semaine

## Installation

```bash
./gradlew assembleDebug
adb connect <IP_BOX>:5555
adb install -r app/build/outputs/apk/debug/app-debug.apk

EOF

# ============ V2 : tableau de bord ============
sed -i 's/versionCode = 1/versionCode = 3/; s/versionName = "1.0"/versionName = "3.0"/' "$APP/build.gradle.kts"
sed -i 's|<activity android:name=".SettingsActivity"|<activity android:name=".AppsActivity" android:exported="false" android:screenOrientation="landscape" />\n        <activity android:name=".SettingsActivity"|' "$SRC/AndroidManifest.xml"

cat > "$JAVA/Favorites.kt" <<'EOF'
package com.mys.launcher

import android.content.Context

object Favorites {
    private fun prefs(c: Context) = c.getSharedPreferences("mys", Context.MODE_PRIVATE)
    fun get(c: Context): List<String> =
        (prefs(c).getString("favorites", "") ?: "").split(",").filter { it.isNotBlank() }

    /** Retourne true si l'application vient d'être ajoutée. */
    fun toggle(c: Context, pkg: String): Boolean {
        val list = get(c).toMutableList()
        val added = !list.remove(pkg)
        if (added) list.add(pkg)
        prefs(c).edit().putString("favorites", list.joinToString(",")).apply()
        return added
    }
}
EOF

cat > "$JAVA/AppGridAdapter.kt" <<'EOF'
package com.mys.launcher

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import androidx.recyclerview.widget.RecyclerView

class AppGridAdapter(
    private var apps: List<AppInfo> = emptyList(),
    private val onLongClick: (AppInfo) -> Unit,
    private val onClick: (AppInfo) -> Unit
) : RecyclerView.Adapter<AppGridAdapter.VH>() {

    class VH(view: View) : RecyclerView.ViewHolder(view) {
        val icon: ImageView = view.findViewById(R.id.app_icon)
        val name: TextView = view.findViewById(R.id.app_name)
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int) = VH(
        LayoutInflater.from(parent.context).inflate(R.layout.item_app, parent, false)
    )

    override fun onBindViewHolder(holder: VH, position: Int) {
        val app = apps[position]
        holder.name.text = app.name
        holder.icon.setImageDrawable(app.icon)
        holder.itemView.setOnClickListener { onClick(app) }
        holder.itemView.setOnLongClickListener { onLongClick(app); true }
    }

    override fun getItemCount() = apps.size
    fun submit(newList: List<AppInfo>) { apps = newList; notifyDataSetChanged() }
}
EOF

sed -e 's/class MainActivity/class AppsActivity/' -e 's/this@MainActivity/this@AppsActivity/' \
    -e 's/AppGridAdapter(emptyList()) { launchApp(it) }/AppGridAdapter(emptyList(), { fav(it) }) { launchApp(it) }/' \
    -e 's/    private fun refresh() {/    private fun fav(app: AppInfo) {\n        val added = Favorites.toggle(this, app.packageName)\n        Toast.makeText(this, app.name + if (added) " ajoutée aux favoris" else " retirée des favoris", Toast.LENGTH_SHORT).show()\n    }\n\n    private fun refresh() {/' \
    "$JAVA/MainActivity.kt" > "$JAVA/AppsActivity.kt"

cat > "$JAVA/Data.kt" <<'EOF'
package com.mys.launcher

import okhttp3.HttpUrl.Companion.toHttpUrl
import okhttp3.OkHttpClient
import okhttp3.Request
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.TimeUnit

data class Game(
    val league: String, val rank: Int, val kickoff: Date,
    val home: String, val away: String, val homeLogo: String, val awayLogo: String,
    val homeScore: String, val awayScore: String, val state: String, val type: String, val clock: String
)

data class Weather(val temp: String, val icon: String, val details: String, val hours: List<String>)
data class Prayer(val name: String, val time: String)

object Data {
    private val client = OkHttpClient.Builder()
        .connectTimeout(10, TimeUnit.SECONDS).readTimeout(10, TimeUnit.SECONDS).build()

    private val leagues = listOf(
        "eng.1" to "Premier League", "esp.1" to "Liga", "ita.1" to "Serie A", "fra.1" to "Ligue 1",
        "ger.1" to "Bundesliga", "uefa.champions" to "Champions League",
        "uefa.europa" to "Europa League", "mar.1" to "Botola Pro"
    )

    private fun json(url: String, params: Map<String, String>): JSONObject {
        val b = url.toHttpUrl().newBuilder()
        params.forEach { (k, v) -> b.addQueryParameter(k, v) }
        client.newCall(Request.Builder().url(b.build()).build()).execute().use {
            if (!it.isSuccessful) throw Exception("HTTP ${it.code}")
            return JSONObject(it.body!!.string())
        }
    }

    fun prayers(city: String, country: String, method: Int): List<Prayer> {
        val t = json("https://api.aladhan.com/v1/timingsByCity",
            mapOf("city" to city, "country" to country, "method" to method.toString()))
            .getJSONObject("data").getJSONObject("timings")
        return listOf("Fajr" to "Fajr", "Dhuhr" to "Dohr", "Asr" to "Asr", "Maghrib" to "Maghrib", "Isha" to "Isha")
            .map { Prayer(it.second, t.getString(it.first).take(5)) }
    }

    private fun label(code: Int) = when (code) {
        0 -> "☀ Dégagé"
        1, 2 -> "⛅ Peu nuageux"
        3 -> "☁ Couvert"
        45, 48 -> "🌫 Brouillard"
        in 51..67, in 80..82 -> "🌧 Pluie"
        in 71..77, 85, 86 -> "❄ Neige"
        in 95..99 -> "⛈ Orage"
        else -> "—"
    }

    fun weather(city: String): Weather {
        val place = json("https://geocoding-api.open-meteo.com/v1/search",
            mapOf("name" to city, "count" to "1", "language" to "fr"))
            .getJSONArray("results").getJSONObject(0)
        val r = json("https://api.open-meteo.com/v1/forecast", mapOf(
            "latitude" to place.getDouble("latitude").toString(),
            "longitude" to place.getDouble("longitude").toString(),
            "current" to "temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code",
            "hourly" to "temperature_2m,weather_code",
            "timezone" to "auto", "forecast_days" to "2"
        ))
        val c = r.getJSONObject("current")
        val h = r.getJSONObject("hourly")
        val times = h.getJSONArray("time")
        val now = c.getString("time").take(13)
        val start = (0 until times.length()).firstOrNull { times.getString(it).take(13) > now } ?: 0
        val hours = (start until minOf(start + 3, times.length())).map { i ->
            "${times.getString(i).substring(11, 13)} h  ${h.getJSONArray("temperature_2m").getDouble(i).toInt()}°  " +
                label(h.getJSONArray("weather_code").getInt(i)).substringBefore(" ")
        }
        val text = label(c.getInt("weather_code"))
        return Weather(
            "${c.getDouble("temperature_2m").toInt()}°C",
            text.substringBefore(" "),
            "${text.substringAfter(" ")} • Ressenti ${c.getDouble("apparent_temperature").toInt()}° • " +
                "Humidité ${c.getInt("relative_humidity_2m")}%",
            hours
        )
    }

    /** Matchs d'hier à J+6, classés par compétition puis par heure. */
    fun games(): List<Game> {
        val day = SimpleDateFormat("yyyyMMdd", Locale.US)
        val cal = Calendar.getInstance().apply { add(Calendar.DATE, -1) }
        val from = day.format(cal.time)
        cal.add(Calendar.DATE, 7)
        val range = "$from-${day.format(cal.time)}"
        val iso = SimpleDateFormat("yyyy-MM-dd'T'HH:mm'Z'", Locale.US)
        iso.timeZone = TimeZone.getTimeZone("UTC")
        var failures = 0
        val all = leagues.flatMapIndexed { rank, (code, name) ->
            try {
                val events = json("https://site.api.espn.com/apis/site/v2/sports/soccer/$code/scoreboard",
                    mapOf("dates" to range)).getJSONArray("events")
                (0 until events.length()).mapNotNull { i ->
                    val e = events.getJSONObject(i)
                    val status = e.getJSONObject("status")
                    val type = status.getJSONObject("type")
                    val sides = e.getJSONArray("competitions").getJSONObject(0).getJSONArray("competitors")
                    val list = (0 until sides.length()).map { sides.getJSONObject(it) }
                    val h = list.firstOrNull { it.getString("homeAway") == "home" } ?: return@mapNotNull null
                    val a = list.firstOrNull { it.getString("homeAway") == "away" } ?: return@mapNotNull null
                    Game(
                        name, rank, iso.parse(e.getString("date"))!!,
                        h.getJSONObject("team").getString("displayName"),
                        a.getJSONObject("team").getString("displayName"),
                        h.getJSONObject("team").optString("logo"),
                        a.getJSONObject("team").optString("logo"),
                        h.optString("score"), a.optString("score"),
                        type.getString("state"), type.optString("name"), status.optString("displayClock")
                    )
                }
            } catch (e: Exception) { failures++; emptyList<Game>() }
        }
        if (failures == leagues.size) throw Exception("Scores indisponibles")
        return all.sortedWith(compareBy<Game>({ it.rank }, { it.kickoff }))
    }

    private val bigClubs = listOf("Real Madrid", "Barcelona", "Paris Saint-Germain", "Marseille",
        "Manchester City", "Manchester United", "Liverpool", "Arsenal", "Chelsea", "Bayern",
        "Dortmund", "Juventus", "Internazionale", "AC Milan", "Napoli", "Atlético", "Wydad", "Raja")

    fun bigMatch(games: List<Game>): Game? {
        val valid = games.filter { "POSTPONED" !in it.type && "CANCEL" !in it.type }
        val day = SimpleDateFormat("yyyyMMdd", Locale.US)
        val today = day.format(Date())
        val pool = valid.filter { it.state == "in" }
            .ifEmpty { valid.filter { day.format(it.kickoff) == today } }
            .ifEmpty { valid.filter { it.state == "pre" } }
            .ifEmpty { valid }
        return pool.maxByOrNull { g ->
            bigClubs.count { g.home.contains(it) || g.away.contains(it) } * 100 +
                (if (g.league == "Champions League") 50 else 20 - g.rank)
        }
    }
}
EOF

cat > "$JAVA/MainActivity.kt" <<'EOF'
package com.mys.launcher

import android.content.Intent
import android.graphics.Color
import android.graphics.Outline
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.StateListDrawable
import android.os.Bundle
import android.provider.Settings
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewOutlineProvider
import android.widget.*
import androidx.appcompat.app.AlertDialog
import androidx.appcompat.app.AppCompatActivity
import androidx.lifecycle.lifecycleScope
import coil.load
import kotlinx.coroutines.*
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/** Accueil dessiné sur une maquette de 1344 x 756, mise à l'échelle de l'écran. */
class MainActivity : AppCompatActivity() {

    private val grey = Color.parseColor("#B8BDC7")
    private val red = Color.parseColor("#FF5A5A")
    private val green = Color.parseColor("#3FD07A")
    private var k = 1f

    private lateinit var stage: FrameLayout
    private lateinit var clock: TextView
    private lateinit var date: TextView
    private lateinit var nextName: TextView
    private lateinit var nextTime: TextView
    private val prayerNames = mutableListOf<TextView>()
    private val prayerTimes = mutableListOf<TextView>()
    private lateinit var cityLabel: TextView
    private lateinit var temp: TextView
    private lateinit var weatherIcon: TextView
    private lateinit var weatherText: TextView
    private val hourly = mutableListOf<TextView>()
    private lateinit var matchTitle: TextView
    private lateinit var badge: TextView
    private lateinit var homeLogo: ImageView
    private lateinit var awayLogo: ImageView
    private lateinit var bigScore: TextView
    private lateinit var competition: TextView
    private lateinit var bigInfo: TextView
    private lateinit var scores: LinearLayout
    private lateinit var dock: LinearLayout

    private var prayers: List<Prayer> = emptyList()
    private var big: Game? = null
    private val jobs = mutableListOf<Job>()

    private val prefs by lazy { getSharedPreferences("mys", MODE_PRIVATE) }
    private val city get() = prefs.getString("city", "Paris")!!
    private val country get() = prefs.getString("country", "France")!!
    private val method get() = prefs.getInt("method", 12)

    private val tvApps = listOf("com.canal.android.canal", "com.canal.android.canalplus", "com.rmc.rmcsport",
        "tv.molotov.app", "fr.bouyguestelecom.tv", "com.amazon.amazonvideo.livingroom")

    private fun s(v: Int) = (v * k).toInt()

    private fun shape(color: String, radius: Int, stroke: String = "#33FFFFFF", width: Int = 1) =
        GradientDrawable().apply {
            setColor(Color.parseColor(color))
            cornerRadius = s(radius).toFloat()
            setStroke(maxOf(1, s(width)), Color.parseColor(stroke))
        }

    private fun focusable(color: String, radius: Int, stroke: String = "#33FFFFFF") = StateListDrawable().apply {
        addState(intArrayOf(android.R.attr.state_focused), shape(color, radius, "#FFFFFFFF", 3))
        addState(intArrayOf(), shape(color, radius, stroke))
    }

    private fun <T : View> put(view: T, x: Int, y: Int, w: Int, h: Int): T {
        stage.addView(view, FrameLayout.LayoutParams(s(w), s(h)).apply { leftMargin = s(x); topMargin = s(y) })
        return view
    }

    private fun tv(value: String, size: Int, color: Int = Color.WHITE, bold: Boolean = false, g: Int = Gravity.START) =
        TextView(this).apply {
            text = value
            setTextSize(TypedValue.COMPLEX_UNIT_PX, size * k)
            setTextColor(color)
            if (bold) typeface = Typeface.DEFAULT_BOLD
            gravity = g or Gravity.CENTER_VERTICAL
            includeFontPadding = false
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
        }

    private fun label(value: String, x: Int, y: Int, w: Int, h: Int, size: Int,
                      color: Int = Color.WHITE, bold: Boolean = false, g: Int = Gravity.START) =
        put(tv(value, size, color, bold, g), x, y, w, h)

    private fun panel(x: Int, y: Int, w: Int, h: Int, radius: Int = 14, color: String = "#B31C222E") =
        put(View(this).apply { background = shape(color, radius) }, x, y, w, h)

    private fun clickable(view: View, action: () -> Unit) {
        view.isFocusable = true
        view.isClickable = true
        view.setOnClickListener { action() }
    }

    private fun icon(value: String, x: Int, y: Int, color: String = "#33FFFFFF") =
        label(value, x, y, 36, 36, 19, g = Gravity.CENTER_HORIZONTAL).apply { background = shape(color, 9) }

    private fun open(cls: Class<*>) = startActivity(Intent(this, cls))

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_FULLSCREEN or
            View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
        val screen = resources.displayMetrics
        k = minOf(screen.widthPixels / 1344f, screen.heightPixels / 756f)

        val root = FrameLayout(this).apply { setBackgroundColor(Color.BLACK) }
        root.addView(ImageView(this).apply {
            setImageResource(R.drawable.stadium)
            scaleType = ImageView.ScaleType.CENTER_CROP
        }, FrameLayout.LayoutParams(-1, -1))
        stage = FrameLayout(this)
        root.addView(stage, FrameLayout.LayoutParams(s(1344), s(756), Gravity.CENTER))

        buildNav()
        buildPrayers()
        buildWeather()
        buildMatch()
        buildScores()
        buildDock()
        setContentView(root)
    }

    private fun buildNav() {
        panel(56, 56, 674, 48, 24)
        label("🖵", 72, 62, 36, 36, 22, g = Gravity.CENTER_HORIZONTAL)
        fun tab(name: String, x: Int, w: Int, selected: Boolean = false, action: () -> Unit) {
            val t = label(name, x, 62, w, 36, 16, bold = selected, g = Gravity.CENTER_HORIZONTAL)
            t.background = focusable(if (selected) "#59FFFFFF" else "#00000000", 18, "#00000000")
            clickable(t, action)
        }
        tab("Accueil", 136, 88, true) {}
        tab("Sport", 232, 64) { open(FootballActivity::class.java) }
        tab("TV en direct", 304, 120) { watch() }
        tab("Applications", 430, 120) { open(AppsActivity::class.java) }
        tab("Paramètres", 558, 112) { open(SettingsActivity::class.java) }
        tab("🔍", 680, 42) { open(AppsActivity::class.java) }

        clock = label("", 1000, 60, 159, 24, 21, bold = true, g = Gravity.END)
        date = label("", 940, 84, 219, 16, 12, grey, g = Gravity.END)
        val wifi = label("📶", 1192, 62, 37, 37, 17, g = Gravity.CENTER_HORIZONTAL)
        wifi.background = focusable("#59303644", 19)
        clickable(wifi) { startActivity(Intent(Settings.ACTION_WIFI_SETTINGS)) }
        val gear = label("⚙", 1243, 62, 37, 37, 20, g = Gravity.CENTER_HORIZONTAL)
        gear.background = focusable("#59303644", 19)
        clickable(gear) { startActivity(Intent(Settings.ACTION_SETTINGS)) }
    }

    private fun buildPrayers() {
        val card = panel(57, 196, 292, 183)
        card.background = focusable("#B31C222E", 14)
        clickable(card) { askCity() }
        icon("☾", 73, 212)
        label("Adhan", 121, 212, 210, 20, 17, bold = true)
        nextName = label("Chargement…", 121, 234, 215, 16, 12, grey)
        nextTime = label("--:--", 73, 262, 160, 44, 36, bold = true)
        label("🕌", 260, 258, 70, 52, 42, g = Gravity.CENTER_HORIZONTAL).alpha = 0.4f
        panel(73, 318, 260, 1, 0, "#33FFFFFF")
        listOf("Fajr", "Dohr", "Asr", "Maghrib", "Isha").forEachIndexed { i, n ->
            prayerNames.add(label(n, 66 + i * 55, 328, 55, 16, 12, grey, g = Gravity.CENTER_HORIZONTAL))
            prayerTimes.add(label("--:--", 66 + i * 55, 346, 55, 18, 14, bold = true, g = Gravity.CENTER_HORIZONTAL))
        }
    }

    private fun buildWeather() {
        val card = panel(57, 396, 292, 182)
        card.background = focusable("#B31C222E", 14)
        clickable(card) { askCity() }
        icon("☀", 73, 413)
        label("Météo", 121, 412, 180, 20, 17, bold = true)
        cityLabel = label(city, 121, 434, 180, 16, 12, grey)
        temp = label("--°", 73, 462, 160, 40, 36, bold = true)
        weatherIcon = label("", 255, 420, 80, 70, 50, g = Gravity.CENTER_HORIZONTAL)
        weatherText = label("Chargement…", 73, 506, 268, 16, 11, grey)
        panel(73, 532, 260, 1, 0, "#33FFFFFF")
        for (i in 0..2) hourly.add(label("", 73 + i * 90, 544, 86, 22, 12, grey))
    }

    private fun buildMatch() {
        val card = panel(371, 193, 602, 390, 18, "#CC1C222E")
        card.background = shape("#CC1C222E", 18, "#B3FFFFFF", 2)
        icon("◉", 388, 212, "#FFE5484D")
        matchTitle = label("Match du jour", 435, 216, 340, 28, 20, bold = true)
        badge = label("", 838, 217, 118, 26, 13, bold = true, g = Gravity.CENTER_HORIZONTAL)

        val pitch = put(ImageView(this), 388, 265, 568, 301)
        pitch.setImageResource(R.drawable.stadium)
        pitch.scaleType = ImageView.ScaleType.CENTER_CROP
        pitch.setColorFilter(Color.parseColor("#80000000"))
        pitch.clipToOutline = true
        pitch.outlineProvider = object : ViewOutlineProvider() {
            override fun getOutline(view: View, outline: Outline) {
                outline.setRoundRect(0, 0, view.width, view.height, s(12).toFloat())
            }
        }

        homeLogo = put(ImageView(this), 484, 328, 88, 88)
        awayLogo = put(ImageView(this), 772, 328, 88, 88)
        bigScore = label("", 580, 340, 184, 64, 54, bold = true, g = Gravity.CENTER_HORIZONTAL)
        competition = label("Chargement…", 400, 438, 544, 18, 14, grey, true, Gravity.CENTER_HORIZONTAL)
        bigInfo = label("", 400, 462, 544, 30, 22, bold = true, g = Gravity.CENTER_HORIZONTAL)
        val watchButton = label("▶  Regarder en direct", 569, 509, 206, 43, 16, bold = true, g = Gravity.CENTER_HORIZONTAL)
        watchButton.background = focusable("#D9303644", 8, "#66FFFFFF")
        clickable(watchButton) { watch() }
        watchButton.requestFocus()
    }

    private fun buildScores() {
        panel(995, 197, 292, 381)
        icon("⚽", 1012, 213)
        label("Scores", 1059, 213, 200, 20, 17, bold = true)
        label("Scores du jour", 1059, 235, 200, 16, 12, grey)
        scores = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        put(ScrollView(this).apply {
            isVerticalScrollBarEnabled = false
            addView(scores)
        }, 1003, 265, 276, 308)
    }

    private fun buildDock() {
        panel(0, 669, 1344, 87, 0, "#D9121722")
        dock = LinearLayout(this)
        put(HorizontalScrollView(this).apply {
            isHorizontalScrollBarEnabled = false
            addView(dock)
        }, 56, 686, 1232, 44)
    }

    private fun watch() {
        val apps = (Favorites.get(this) + tvApps).distinct().mapNotNull { pkg ->
            val intent = packageManager.getLeanbackLaunchIntentForPackage(pkg)
                ?: packageManager.getLaunchIntentForPackage(pkg) ?: return@mapNotNull null
            val name = packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
            name to intent
        }
        if (apps.isEmpty()) {
            open(AppsActivity::class.java)
            return
        }
        AlertDialog.Builder(this).setTitle("Regarder avec")
            .setItems(apps.map { it.first }.toTypedArray()) { _, i ->
                try { startActivity(apps[i].second) } catch (e: Exception) {
                    Toast.makeText(this, "Impossible de lancer l'application", Toast.LENGTH_SHORT).show()
                }
            }.show()
    }

    override fun onStart() {
        super.onStart()
        every(1_000) { tick() }
        every(30_000) { loadGames() }
        every(30 * 60_000L) { loadWeather(); loadPrayers() }
    }

    override fun onResume() {
        super.onResume()
        loadDock()
    }

    override fun onStop() {
        jobs.forEach { it.cancel() }
        jobs.clear()
        super.onStop()
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        // Écran d'accueil : la touche retour ne fait rien.
    }

    private fun every(ms: Long, block: suspend () -> Unit) {
        jobs += lifecycleScope.launch { while (isActive) { block(); delay(ms) } }
    }

    private suspend fun <T> io(block: () -> T): T? = try {
        withContext(Dispatchers.IO) { block() }
    } catch (e: CancellationException) {
        throw e
    } catch (e: Exception) {
        null
    }

    private fun tick() {
        clock.text = SimpleDateFormat("HH:mm", Locale.FRANCE).format(Date())
        date.text = SimpleDateFormat("EEEE d MMMM", Locale.FRANCE).format(Date()).replaceFirstChar { it.uppercase() }
        updateNextPrayer()
        updateCountdown()
    }

    private suspend fun loadPrayers() {
        val result = io { Data.prayers(city, country, method) }
        if (result == null) {
            if (prayers.isEmpty()) nextName.text = "Horaires indisponibles"
            return
        }
        prayers = result
        result.forEachIndexed { i, p -> prayerTimes[i].text = p.time }
        updateNextPrayer()
    }

    private fun updateNextPrayer() {
        if (prayers.isEmpty()) return
        val now = Calendar.getInstance()
        val minutes = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)
        fun at(p: Prayer) = p.time.substringBefore(":").toInt() * 60 + p.time.substringAfter(":").toInt()
        val next = prayers.firstOrNull { at(it) > minutes } ?: prayers.first()
        val left = (at(next) - minutes + 1440) % 1440
        val wait = if (left >= 60) "${left / 60} h ${left % 60} min" else "$left min"
        nextName.text = "Prochaine prière : ${next.name} dans $wait"
        nextTime.text = next.time
        prayers.forEachIndexed { i, p ->
            val color = if (p == next) Color.parseColor("#D4AF37") else Color.WHITE
            prayerNames[i].setTextColor(color)
            prayerTimes[i].setTextColor(color)
        }
    }

    private suspend fun loadWeather() {
        cityLabel.text = city
        val w = io { Data.weather(city) }
        if (w == null) {
            temp.text = "--°"
            weatherIcon.text = ""
            weatherText.text = "Météo indisponible"
            hourly.forEach { it.text = "" }
            return
        }
        temp.text = w.temp
        weatherIcon.text = w.icon
        weatherText.text = w.details
        hourly.forEachIndexed { i, v -> v.text = w.hours.getOrElse(i) { "" } }
    }

    private fun time(d: Date) = SimpleDateFormat("HH:mm", Locale.FRANCE).format(d)

    private fun isToday(d: Date): Boolean {
        val f = SimpleDateFormat("yyyyMMdd", Locale.US)
        return f.format(d) == f.format(Date())
    }

    private fun off(g: Game) = "POSTPONED" in g.type || "CANCEL" in g.type

    private fun status(g: Game): Pair<String, Int> = when {
        "POSTPONED" in g.type -> "Reporté" to grey
        "CANCEL" in g.type -> "Annulé" to grey
        g.type == "STATUS_HALFTIME" -> "Mi-temps" to green
        g.state == "in" -> "Direct ${g.clock}" to green
        g.state == "post" -> "Terminé" to red
        isToday(g.kickoff) -> time(g.kickoff) to grey
        else -> SimpleDateFormat("EEE d MMM HH:mm", Locale.FRANCE).format(g.kickoff) to grey
    }

    private fun scoreText(g: Game) = if (g.state == "pre" || off(g)) "vs" else "${g.homeScore} - ${g.awayScore}"

    private suspend fun loadGames() {
        val games = io { Data.games() }
        val g = games?.let { Data.bigMatch(it) }
        big = g
        if (g == null) {
            matchTitle.text = "Match du jour"
            competition.text = if (games == null) "Scores indisponibles" else "Aucun match programmé"
            bigScore.text = ""
            bigInfo.text = ""
            badge.text = ""
            badge.background = null
            homeLogo.setImageDrawable(null)
            awayLogo.setImageDrawable(null)
        } else {
            matchTitle.text = when {
                g.state == "in" -> "Match en direct"
                isToday(g.kickoff) -> "Match du jour"
                else -> "Prochain match"
            }
            badge.text = if (g.state == "in") "● DIRECT ${g.clock}" else status(g).first
            badge.background = shape(if (g.state == "in" || g.state == "post") "#FFD93A40" else "#66000000", 6)
            homeLogo.load(g.homeLogo)
            awayLogo.load(g.awayLogo)
            bigScore.text = scoreText(g)
            bigScore.setTextColor(if (g.state == "in") green else if (g.state == "post") red else Color.WHITE)
            competition.text = "${g.league.uppercase()} — ${g.home} / ${g.away}"
            updateCountdown()
        }
        showScores(games)
    }

    private fun showScores(games: List<Game>?) {
        val focused = scores.indexOfChild(scores.findFocus())
        scores.removeAllViews()
        val today = games.orEmpty().filter { it.state == "in" || isToday(it.kickoff) }
            .sortedBy { if (it.state == "in") 0 else 1 }
        val shown = today.ifEmpty { games.orEmpty().filter { it.state == "pre" }.sortedBy { it.kickoff }.take(5) }
        if (shown.isEmpty()) {
            scores.addView(tv(if (games == null) "  Indisponibles" else "  Aucun match", 13, grey), s(270), s(40))
        }
        shown.forEach { m ->
            val (state, color) = status(m)
            val row = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                background = focusable("#00000000", 8, "#14FFFFFF")
                setPadding(s(9), s(7), s(6), s(5))
            }
            val line = LinearLayout(this)
            line.addView(tv(m.home, 13), LinearLayout.LayoutParams(0, -2, 1f))
            line.addView(tv(scoreText(m), 14, if (m.state == "pre") Color.WHITE else color, true, Gravity.CENTER_HORIZONTAL),
                s(52), -2)
            line.addView(tv(m.away, 13, g = Gravity.END), LinearLayout.LayoutParams(0, -2, 1f))
            row.addView(line, -1, s(22))
            row.addView(tv("● $state", 11, color), -1, s(17))
            clickable(row) { open(FootballActivity::class.java) }
            scores.addView(row, LinearLayout.LayoutParams(s(276), s(58)).apply { bottomMargin = s(3) })
        }
        if (focused >= 0) scores.getChildAt(minOf(focused, scores.childCount - 1))?.requestFocus()
    }

    private fun updateCountdown() {
        val g = big ?: return
        val left = (g.kickoff.time - System.currentTimeMillis()) / 1000
        bigInfo.text = when {
            g.state == "in" -> status(g).first
            g.state == "pre" && left > 0 && !off(g) ->
                "Coup d'envoi dans %02d:%02d:%02d".format(left / 3600, left % 3600 / 60, left % 60)
            else -> status(g).first
        }
    }

    private fun loadDock() {
        val focused = dock.indexOfChild(dock.findFocus())
        dock.removeAllViews()
        fun chip(name: String, action: () -> Unit): TextView {
            val t = tv(name, 14, bold = true, g = Gravity.CENTER_HORIZONTAL)
            t.background = focusable("#B3303644", 9)
            t.setPadding(s(14), 0, s(14), 0)
            clickable(t, action)
            dock.addView(t, LinearLayout.LayoutParams(s(142), s(42)).apply { marginEnd = s(14) })
            return t
        }
        // Favoris choisis, sinon les applications de la maquette qui sont installées.
        val defaults = tvApps + listOf("com.google.android.youtube.tv", "com.netflix.ninja")
        Favorites.get(this).ifEmpty { defaults }.forEach { pkg ->
            val intent = packageManager.getLeanbackLaunchIntentForPackage(pkg)
                ?: packageManager.getLaunchIntentForPackage(pkg) ?: return@forEach
            val info = try { packageManager.getApplicationInfo(pkg, 0) } catch (e: Exception) { return@forEach }
            val item = chip(packageManager.getApplicationLabel(info).toString()) {
                try { startActivity(intent) } catch (e: Exception) {
                    Toast.makeText(this, "Impossible de lancer l'application", Toast.LENGTH_SHORT).show()
                }
            }
            val image = packageManager.getApplicationIcon(info)
            image.setBounds(0, 0, s(24), s(24))
            item.setCompoundDrawables(image, null, null, null)
            item.compoundDrawablePadding = s(8)
        }
        chip("⊞ Applications") { open(AppsActivity::class.java) }
        if (focused >= 0) dock.getChildAt(minOf(focused, dock.childCount - 1))?.requestFocus()
    }

    private fun askCity() {
        val form = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(s(32), s(12), s(32), s(12))
        }
        val cityInput = EditText(this).apply { setText(city); hint = "Ville"; setSingleLine(true) }
        val countryInput = EditText(this).apply { setText(country); hint = "Pays"; setSingleLine(true) }
        val methods = listOf(12 to "France (UOIF)", 3 to "Ligue islamique mondiale", 21 to "Maroc")
        val spinner = Spinner(this)
        spinner.adapter = ArrayAdapter(this, android.R.layout.simple_spinner_dropdown_item, methods.map { it.second })
        spinner.setSelection(methods.indexOfFirst { it.first == method }.coerceAtLeast(0))
        listOf<View>(cityInput, countryInput, spinner).forEach { form.addView(it) }
        AlertDialog.Builder(this).setTitle("Ville et calcul des prières").setView(form)
            .setPositiveButton("Enregistrer") { _, _ ->
                prefs.edit()
                    .putString("city", cityInput.text.toString().trim())
                    .putString("country", countryInput.text.toString().trim())
                    .putInt("method", methods[spinner.selectedItemPosition].first)
                    .apply()
                prayers = emptyList()
                prayerTimes.forEach { it.text = "--:--" }
                nextTime.text = "--:--"
                nextName.text = "Chargement…"
                lifecycleScope.launch { loadPrayers(); loadWeather() }
            }
            .setNegativeButton("Annuler", null).show()
    }
}
EOF
mkdir -p "$RES/drawable-nodpi"
base64 -d > "$RES/drawable-nodpi/stadium.jpg" <<'EOF'
/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBQYFBAYGBQYHBwYIChAKCgkJChQODwwQFxQYGBcU
FhYaHSUfGhsjHBYWICwgIyYnKSopGR8tMC0oMCUoKSj/2wBDAQcHBwoIChMKChMoGhYaKCgoKCgo
KCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCj/wAARCAL0BUADASIA
AhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQA
AAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3
ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWm
p6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEA
AwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSEx
BhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElK
U1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3
uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD5kxRR
RWhIUUUtACUUuKMUAJRS4paAG0U6kpgJRS4opAJRS0YpgNNLiiigBKKWigY+CQwyBgAauPFFeLuj
IWTuKoU5GKNlSQaaZLRHLE0bYcEGo8VrRyx3QEc4w3Y1TubZ4DyMr2NFgKtFOoxQA2gUuKKACrdj
ciHcrrlG61UpcUAXbuzXZ5tudyHkj0qhVu0umgOPvIeoqxcWyTxedb9e609xGZRTiMcGkxSGJRS4
ooASilooA0bOaOaH7PMAPQ1Uu7dreTB5XsahBweK07W4S5j8i469jT3EZdFTXUJglKnp2NRUhiUU
tFACUUtFAAp2sCO1asqrf26uhHmqORWVU1pO1vKGHTuKaEQEYOD1orTv7cSKJ4MFSOQKzaVgEopa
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
etT+R7UeR7UXYWIMp6
