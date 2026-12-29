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
72wp82QJER9Ks6Tps17fGCNtjBSxbsOKbZRyz3cEYKgyMFBPbNX9Z0250jVhbRXG55lHKnGQe1Eo
qL02Hz88dd/0Mm2tZrm8FvApklJwAO9T6kkttcrDKjRSx9faph9p0DVI5QVMi/MD61Y1i9XWZI5F
TYwHzMe5rNu7TWxdPm1guoiajLbzrP5zSPtx85zxXQXfiCxvtIs7JpCpcjzhjA4/+vXCyKUcqeop
uO/aq5Va3XuTOd53tZdjVvbVILlprVs26t8pBq3e65HdPpzzReY9ufnZv4xnpUurpp0fhyz+xzFr
huZFz+eaq6Tp0RaG4vo3+yZ5I/iqlpCz6EKLlKyW5p6/qNtr2xbODygnViBWCt3NDC9q8h8sHgVd
vTaWmq3C2TkW/BUGsy/likmzCGx3J71EGlLY0lC0OZvUl01o4r6KW7UmLOc1bu4hqV1cSWaMyLyP
aqMlyZ4YodoGDjIrtvD9jHY24ZVJZ+W3VnUqKl7xjOpCEffdl+Jymk2rX8nlXDOsSDsO9bthpsVo
M/ff+8a3VgiXOyNFzzgDFL5af3RXFUxEp6LY8ivjHU0WiM+itDy0/uijy0/uisLnLzGfRWh5af3R
V/R9Hm1a7W3tYgWPU44A9TQncad3ZGJbwyXEyRQoXkY4AA616Po3h2w8M2zah4jeJ5tuY7fr+nrV
0JpfgywyBDc6sfx2H+lcRrOoz6veNcXjbmPQdgPQVpdQ33Nrxpb6sXxR4pu9ddUbEVqh+SJOBj3r
ns1o+Wn90UeWn90VDlfcxlNyd2Z9FaHlp/dFHlp/dFK5NzPorQ8tP7oo8tP7oouFzPorQ8tP7oo8
tP7oouFzPorQ8tP7oo8tP7oouFzPorQ8tP7oo8tP7oouFzPorQ8tP7oo8tP7o/Ki4XM+itDy0/uj
8qPLT+6PyouFzPorQ8tP7o/Kjy0/uj8qLhcz6K0PLT+6Pyo8tP7o/Ki4XM+itDy0/uj8qPLT+6Py
ouFzPorQ8tP7o/Kjy0/uj8qLhcz6K0PLT+6Pyo8tP7o/Ki4XM+itDy0/uj8qPLT+6PyouFzPorQ8
tP7o/Kjy0/uj8qLhcz6K0PLT+6Pyo8tP7o/Ki4XM+itDy0/uj8qPLT+6PyouFzPorQ8tP7o/Kjy0
/uj8qLhcz6K0BEpOAgJ+lbekeGpb0GWfZa2q8mWXgfhTWuxUbydkcooLEBQST2FdFpPhS8u4hcXb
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
EOF
echo "✅ Tableau de bord ajouté"
