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
sed -i 's/versionCode = 1/versionCode = 2/; s/versionName = "1.0"/versionName = "2.0"/' "$APP/build.gradle.kts"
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

data class Weather(val now: String, val details: String, val days: String)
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
            "daily" to "weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max",
            "timezone" to "auto", "forecast_days" to "5"
        ))
        val c = r.getJSONObject("current")
        val d = r.getJSONObject("daily")
        val parser = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val dayName = SimpleDateFormat("EEE", Locale.FRANCE)
        val days = (0 until d.getJSONArray("time").length()).joinToString("\n") { i ->
            val day = dayName.format(parser.parse(d.getJSONArray("time").getString(i))!!)
            "$day  ${label(d.getJSONArray("weather_code").getInt(i))}  " +
                "${d.getJSONArray("temperature_2m_min").getDouble(i).toInt()}° / " +
                "${d.getJSONArray("temperature_2m_max").getDouble(i).toInt()}°  " +
                "💧${d.getJSONArray("precipitation_probability_max").optInt(i)}%"
        }
        return Weather(
            "${c.getDouble("temperature_2m").toInt()}°C  ${label(c.getInt("weather_code"))}",
            "Ressenti ${c.getDouble("apparent_temperature").toInt()}° • Humidité ${c.getInt("relative_humidity_2m")}% • " +
                "Vent ${c.getDouble("wind_speed_10m").toInt()} km/h",
            days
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
        val open = games.filter { it.state != "post" && "POSTPONED" !in it.type && "CANCEL" !in it.type }
        return open.ifEmpty { games }.maxByOrNull { g ->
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
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.StateListDrawable
import android.os.Bundle
import android.view.Gravity
import android.view.View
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

class MainActivity : AppCompatActivity() {

    private val gold = Color.parseColor("#D4AF37")
    private val green = Color.parseColor("#3FD07A")
    private val red = Color.parseColor("#FF5A5A")
    private val grey = Color.parseColor("#A8ADB7")

    private lateinit var clock: TextView
    private lateinit var nextPrayer: TextView
    private lateinit var prayerList: TextView
    private lateinit var weatherNow: TextView
    private lateinit var weatherDetails: TextView
    private lateinit var homeLogo: ImageView
    private lateinit var awayLogo: ImageView
    private lateinit var bigTitle: TextView
    private lateinit var bigScore: TextView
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

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()

    private fun shape(color: String, stroke: Int? = null) = GradientDrawable().apply {
        setColor(Color.parseColor(color))
        cornerRadius = dp(14).toFloat()
        if (stroke != null) setStroke(dp(2), stroke)
    }

    private fun focusBg() = StateListDrawable().apply {
        addState(intArrayOf(android.R.attr.state_focused), shape("#F0342B12", gold))
        addState(intArrayOf(), shape("#D914161C"))
    }

    private fun text(value: String, size: Float, color: Int = Color.WHITE, bold: Boolean = false) =
        TextView(this).apply {
            text = value
            textSize = size
            setTextColor(color)
            if (bold) typeface = Typeface.DEFAULT_BOLD
        }

    private fun box(vertical: Boolean) = LinearLayout(this).apply {
        orientation = if (vertical) LinearLayout.VERTICAL else LinearLayout.HORIZONTAL
    }

    private fun card() = box(true).apply {
        background = focusBg()
        setPadding(dp(14), dp(10), dp(14), dp(10))
        isFocusable = true
        isClickable = true
    }

    private fun button(label: String, action: () -> Unit) = text(label, 14f).apply {
        background = focusBg()
        setPadding(dp(16), dp(8), dp(16), dp(8))
        isFocusable = true
        isClickable = true
        setOnClickListener { action() }
    }

    private fun gap() = LinearLayout.LayoutParams(-2, -2).apply { marginEnd = dp(8) }

    private fun column(weight: Float) = LinearLayout.LayoutParams(0, -1, weight).apply { marginEnd = dp(10) }

    private fun open(cls: Class<*>) = startActivity(Intent(this, cls))

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val root = box(true).apply {
            setPadding(dp(24), dp(16), dp(24), dp(16))
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.parseColor("#101A2E"), Color.BLACK, Color.parseColor("#0B2416"))
            )
        }

        val top = box(false).apply { gravity = Gravity.CENTER_VERTICAL }
        top.addView(text("MY-S TV", 18f, gold, true), LinearLayout.LayoutParams(-2, -2).apply { marginEnd = dp(20) })
        top.addView(button("Sport") { open(FootballActivity::class.java) }, gap())
        top.addView(button("Applications") { open(AppsActivity::class.java) }, gap())
        top.addView(button("Ville et prières") { askCity() }, gap())
        top.addView(button("Paramètres") { open(SettingsActivity::class.java) }, gap())
        clock = text("", 16f, Color.WHITE, true).apply { gravity = Gravity.END }
        top.addView(clock, LinearLayout.LayoutParams(0, -2, 1f))
        root.addView(top)

        val middle = box(false)
        val left = box(true)

        val prayerCard = card()
        prayerCard.addView(text("☾ Prières", 15f, gold, true))
        nextPrayer = text("Chargement…", 16f, Color.WHITE, true)
        prayerList = text("", 13f, grey)
        prayerCard.addView(nextPrayer)
        prayerCard.addView(prayerList)
        prayerCard.setOnClickListener { askCity() }
        left.addView(prayerCard, LinearLayout.LayoutParams(-1, 0, 1f).apply { bottomMargin = dp(10) })

        val weatherCard = card()
        weatherCard.addView(text("Météo", 15f, gold, true))
        weatherNow = text("Chargement…", 20f, Color.WHITE, true)
        weatherDetails = text("", 12f, grey)
        weatherCard.addView(weatherNow)
        weatherCard.addView(weatherDetails)
        left.addView(weatherCard, LinearLayout.LayoutParams(-1, 0, 1f))
        middle.addView(left, column(1f))

        val match = card().apply { gravity = Gravity.CENTER }
        match.addView(text("MATCH DE LA SEMAINE", 14f, gold, true).apply { gravity = Gravity.CENTER })
        val logos = box(false).apply { gravity = Gravity.CENTER }
        homeLogo = ImageView(this)
        awayLogo = ImageView(this)
        bigScore = text("", 34f, Color.WHITE, true).apply { gravity = Gravity.CENTER }
        logos.addView(homeLogo, LinearLayout.LayoutParams(dp(80), dp(80)))
        logos.addView(bigScore, LinearLayout.LayoutParams(0, -2, 1f))
        logos.addView(awayLogo, LinearLayout.LayoutParams(dp(80), dp(80)))
        match.addView(logos, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(16); bottomMargin = dp(12) })
        bigTitle = text("Chargement…", 17f, Color.WHITE, true).apply { gravity = Gravity.CENTER }
        bigInfo = text("", 13f, grey).apply { gravity = Gravity.CENTER }
        match.addView(bigTitle)
        match.addView(bigInfo)
        match.setOnClickListener { open(FootballActivity::class.java) }
        middle.addView(match, column(1.7f))

        scores = box(true).apply { setPadding(dp(2), dp(2), dp(2), dp(2)) }
        middle.addView(ScrollView(this).apply { addView(scores) }, LinearLayout.LayoutParams(0, -1, 1.2f))
        root.addView(middle, LinearLayout.LayoutParams(-1, 0, 1f).apply { topMargin = dp(12) })

        dock = box(false)
        root.addView(
            HorizontalScrollView(this).apply { addView(dock) },
            LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(12) }
        )
        setContentView(root)
    }

    override fun onStart() {
        super.onStart()
        every(1_000) { tick() }
        every(60_000) { loadGames() }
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
        clock.text = SimpleDateFormat("HH:mm\nEEEE d MMMM", Locale.FRANCE).format(Date())
        updateNextPrayer()
        updateCountdown()
    }

    private suspend fun loadPrayers() {
        val result = io { Data.prayers(city, country, method) }
        if (result == null) {
            if (prayers.isEmpty()) nextPrayer.text = "Horaires indisponibles"
            return
        }
        prayers = result
        prayerList.text = result.joinToString("\n") { "${it.name}   ${it.time}" }
        updateNextPrayer()
    }

    private fun updateNextPrayer() {
        if (prayers.isEmpty()) return
        val now = Calendar.getInstance()
        val seconds = now.get(Calendar.HOUR_OF_DAY) * 3600 + now.get(Calendar.MINUTE) * 60 + now.get(Calendar.SECOND)
        fun at(p: Prayer) = p.time.substringBefore(":").toInt() * 3600 + p.time.substringAfter(":").toInt() * 60
        val next = prayers.firstOrNull { at(it) > seconds } ?: prayers.first()
        val left = (at(next) - seconds + 86400) % 86400
        nextPrayer.text = "%s %s  (dans %d:%02d:%02d)".format(next.name, next.time, left / 3600, left % 3600 / 60, left % 60)
    }

    private suspend fun loadWeather() {
        val w = io { Data.weather(city) }
        if (w == null) {
            weatherNow.text = "Météo indisponible"
            weatherDetails.text = ""
            return
        }
        weatherNow.text = w.now
        weatherDetails.text = "$city\n${w.details}\n${w.days}"
    }

    private fun hour(d: Date) = SimpleDateFormat("EEE d MMM HH:mm", Locale.FRANCE).format(d)

    private fun status(g: Game): Pair<String, Int> = when {
        "POSTPONED" in g.type -> "REPORTÉ" to grey
        "CANCEL" in g.type -> "ANNULÉ" to grey
        g.type == "STATUS_HALFTIME" -> "MI-TEMPS" to green
        g.state == "in" -> "EN DIRECT ${g.clock}" to green
        g.state == "post" -> "TERMINÉ" to red
        else -> hour(g.kickoff) to grey
    }

    private fun scoreText(g: Game) =
        if (g.state == "pre" || "POSTPONED" in g.type || "CANCEL" in g.type) "vs" else "${g.homeScore} - ${g.awayScore}"

    private suspend fun loadGames() {
        val games = io { Data.games() }
        if (games == null) {
            big = null
            scores.removeAllViews()
            scores.addView(button("Scores indisponibles") { open(FootballActivity::class.java) })
            bigTitle.text = "Données indisponibles"
            bigScore.text = ""
            bigInfo.text = ""
            homeLogo.setImageDrawable(null)
            awayLogo.setImageDrawable(null)
            return
        }
        val g = Data.bigMatch(games)
        big = g
        if (g == null) {
            bigTitle.text = "Aucun match programmé"
        } else {
            homeLogo.load(g.homeLogo)
            awayLogo.load(g.awayLogo)
            bigTitle.text = "${g.home} — ${g.away}"
            bigScore.text = scoreText(g)
            bigScore.setTextColor(if (g.state == "pre") Color.WHITE else status(g).second)
            updateCountdown()
        }

        // En direct d'abord, puis les matchs du jour.
        val today = SimpleDateFormat("yyyyMMdd", Locale.US)
        val shown = games.filter { it.state == "in" || today.format(it.kickoff) == today.format(Date()) }
            .sortedBy { if (it.state == "in") 0 else 1 }
        val focused = scores.indexOfChild(scores.findFocus())
        scores.removeAllViews()
        if (shown.isEmpty()) scores.addView(button("Aucun match aujourd'hui") { open(FootballActivity::class.java) })
        shown.forEach { m ->
            val (label, color) = status(m)
            val row = card()
            row.addView(text("${m.home}  ${scoreText(m)}  ${m.away}", 13f, if (m.state == "pre") Color.WHITE else color, true))
            row.addView(text("${m.league} • $label", 11f, color))
            scores.addView(row, LinearLayout.LayoutParams(-1, -2).apply { bottomMargin = dp(6) })
        }
        if (focused >= 0) scores.getChildAt(minOf(focused, scores.childCount - 1))?.requestFocus()
    }

    private fun updateCountdown() {
        val g = big ?: return
        val (label, _) = status(g)
        val left = (g.kickoff.time - System.currentTimeMillis()) / 1000
        bigInfo.text = if (g.state == "pre" && left > 0 && "POSTPONED" !in g.type && "CANCEL" !in g.type)
            "${g.league} • $label\nCoup d'envoi dans %d j %02d:%02d:%02d".format(
                left / 86400, left % 86400 / 3600, left % 3600 / 60, left % 60)
        else "${g.league} • $label"
    }

    private fun loadDock() {
        val favorites = Favorites.get(this)
        val focused = dock.indexOfChild(dock.findFocus())
        dock.removeAllViews()
        favorites.forEach { pkg ->
            val intent = packageManager.getLeanbackLaunchIntentForPackage(pkg)
                ?: packageManager.getLaunchIntentForPackage(pkg) ?: return@forEach
            val info = try { packageManager.getApplicationInfo(pkg, 0) } catch (e: Exception) { return@forEach }
            val item = button(packageManager.getApplicationLabel(info).toString()) {
                try { startActivity(intent) } catch (e: Exception) {
                    Toast.makeText(this, "Impossible de lancer l'application", Toast.LENGTH_SHORT).show()
                }
            }
            val icon = packageManager.getApplicationIcon(info)
            icon.setBounds(0, 0, dp(24), dp(24))
            item.setCompoundDrawables(icon, null, null, null)
            item.compoundDrawablePadding = dp(8)
            item.gravity = Gravity.CENTER_VERTICAL
            dock.addView(item, gap())
        }
        dock.addView(button(if (favorites.isEmpty()) "＋ Ajouter des favoris (appui long sur une appli)" else "⊞ Applications") {
            open(AppsActivity::class.java)
        })
        dock.getChildAt(if (focused >= 0) minOf(focused, dock.childCount - 1) else -1)?.requestFocus()
    }

    private fun askCity() {
        val form = box(true).apply { setPadding(dp(24), dp(8), dp(24), dp(8)) }
        val cityInput = EditText(this).apply { setText(city); hint = "Ville"; isSingleLine = true }
        val countryInput = EditText(this).apply { setText(country); hint = "Pays"; isSingleLine = true }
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
                prayerList.text = ""
                nextPrayer.text = "Chargement…"
                lifecycleScope.launch { loadPrayers(); loadWeather() }
            }
            .setNegativeButton("Annuler", null).show()
    }
}
EOF
echo "✅ Tableau de bord ajouté"
