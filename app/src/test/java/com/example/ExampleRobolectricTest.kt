package com.example

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.speech.RecognizerIntent
import androidx.test.core.app.ApplicationProvider
import com.example.ai.AiVoiceSearchRepository
import com.example.player.MusicPreferences
import com.example.player.MusicTrack
import com.example.player.RepeatModeOption
import com.example.player.TrendingPreset
import com.example.player.VoiceSearchHelper
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class ExampleRobolectricTest {

    @Test
    fun `app identity, permissions and media playback service are configured`() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        assertEquals("Ava Music", context.getString(R.string.app_name))

        val appInfo = context.packageManager.getApplicationInfo(
            context.packageName,
            PackageManager.GET_META_DATA
        )
        assertEquals(AvaMusicApplication::class.java.name, appInfo.className)

        val pkgInfo = context.packageManager.getPackageInfo(
            context.packageName,
            PackageManager.GET_PERMISSIONS
        )
        val perms = pkgInfo.requestedPermissions?.toSet().orEmpty()
        assertTrue(perms.contains(Manifest.permission.INTERNET))
        assertFalse(perms.contains(Manifest.permission.ACCESS_FINE_LOCATION))
        assertFalse(perms.contains(Manifest.permission.ACCESS_COARSE_LOCATION))
        assertFalse(perms.contains(Manifest.permission.FOREGROUND_SERVICE_LOCATION))

        val sessionIntent = Intent("androidx.media3.session.MediaSessionService").apply {
            `package` = context.packageName
        }
        val services = context.packageManager.queryIntentServices(sessionIntent, 0)
        assertTrue(services.isNotEmpty())
    }

    @Test
    fun `music preferences persist favorites including iranian insta trend tracks`() = runTest {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val prefs = MusicPreferences(context)

        val onlineTrack = MusicTrack(
            id = "ir_musicsweb_101",
            title = "شبای تهران",
            artist = "علیرضا طلیسچی",
            album = "موزیک وب",
            durationMs = 0L,
            mediaUri = "https://dl.musicsweb.ir/music/test-320.mp3",
            artworkUri = "",
            isOnline = true,
            isRemix = true,
            isInstaTrend = true,
            isFullTrack = true,
            sourceLabel = ""
        )

        val added = prefs.toggleFavorite(onlineTrack.id, onlineTrack)
        assertTrue(added)
        prefs.setRepeatMode(RepeatModeOption.ONE)
        prefs.setShuffleEnabled(true)

        val loaded = prefs.prefsFlow.first()
        assertTrue(loaded.favoriteIds.contains("ir_musicsweb_101"))
        assertEquals(1, loaded.favoriteOnlineTracks.size)
        assertEquals("شبای تهران", loaded.favoriteOnlineTracks.first().title)
        assertEquals(RepeatModeOption.ONE, loaded.repeatMode)
        assertTrue(loaded.shuffleEnabled)

        val removed = prefs.toggleFavorite(onlineTrack.id, onlineTrack)
        assertFalse(removed)
        val reloaded = prefs.prefsFlow.first()
        assertTrue(reloaded.favoriteOnlineTracks.isEmpty())
    }

    @Test
    fun `google drive sqlite database writes and restores profile, favorites and settings`() = runTest {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val manager = com.example.drive.GoogleDriveDatabaseManager(context)
        manager.deleteLocalDatabaseFile()

        val onlineTrack = MusicTrack(
            id = "ir_remix_77",
            title = "ریلز ترند",
            artist = "دی جی آوا",
            album = "",
            durationMs = 0L,
            mediaUri = "https://dl.example.com/reel-320.mp3",
            artworkUri = "",
            isOnline = true,
            isRemix = true,
            isInstaTrend = true,
            isFullTrack = true,
            sourceLabel = ""
        )
        val snapshot = com.example.drive.DriveDbSnapshot(
            uid = "uid_123",
            username = "Ali1",
            email = "ali@example.com",
            favoriteIds = setOf("ir_remix_77", "local_1"),
            favoriteOnlineTracks = listOf(onlineTrack),
            shuffleEnabled = true,
            repeatMode = RepeatModeOption.ALL,
            lastTrackId = "ir_remix_77",
            updatedAtEpochMs = 1700000000000L
        )

        val dbFile = manager.writeSnapshotToSqlite(snapshot)
        assertTrue(dbFile.exists())
        assertTrue(dbFile.length() > 0L)

        val restored = manager.readSnapshotFromSqlite()
        assertEquals("uid_123", restored?.uid)
        assertEquals("Ali1", restored?.username)
        assertEquals("ali@example.com", restored?.email)
        assertEquals(setOf("ir_remix_77", "local_1"), restored?.favoriteIds)
        assertEquals(1, restored?.favoriteOnlineTracks?.size)
        assertEquals("ریلز ترند", restored?.favoriteOnlineTracks?.first()?.title)
        assertTrue(restored?.shuffleEnabled == true)
        assertEquals(RepeatModeOption.ALL, restored?.repeatMode)
        assertEquals("ir_remix_77", restored?.lastTrackId)
    }

    @Test
    fun `username validator enforces maximum 4 characters`() {
        assertEquals(null, com.example.auth.UserAccountRepository.validateUsername("A"))
        assertEquals(null, com.example.auth.UserAccountRepository.validateUsername("Ali1"))
        assertEquals(null, com.example.auth.UserAccountRepository.validateUsername("ava_"))
        assertTrue(com.example.auth.UserAccountRepository.validateUsername("") != null)
        assertTrue(com.example.auth.UserAccountRepository.validateUsername("12345") != null)
        assertTrue(com.example.auth.UserAccountRepository.validateUsername("ab c") != null)
    }

    @Test
    fun `guest mode preference toggles and clears cleanly`() = runTest {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val prefs = MusicPreferences(context)
        prefs.setGuestMode(true)
        assertTrue(prefs.prefsFlow.first().isGuestMode)
        prefs.clearUserSessionData()
        assertFalse(prefs.prefsFlow.first().isGuestMode)
    }

    @Test
    fun `theme mode preference persists across day night system changes and session clear`() = runTest {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val prefs = MusicPreferences(context)

        prefs.setThemeMode(com.example.player.AppThemeMode.LIGHT)
        assertEquals(com.example.player.AppThemeMode.LIGHT, prefs.prefsFlow.first().themeMode)

        prefs.setThemeMode(com.example.player.AppThemeMode.SYSTEM)
        assertEquals(com.example.player.AppThemeMode.SYSTEM, prefs.prefsFlow.first().themeMode)

        prefs.clearUserSessionData()
        assertEquals(com.example.player.AppThemeMode.SYSTEM, prefs.prefsFlow.first().themeMode)

        prefs.setThemeMode(com.example.player.AppThemeMode.DARK)
        assertEquals(com.example.player.AppThemeMode.DARK, prefs.prefsFlow.first().themeMode)

        prefs.setThemeMode(com.example.player.AppThemeMode.LIGHT)
        assertEquals(com.example.player.AppThemeMode.LIGHT, prefs.prefsFlow.first().themeMode)
    }

    @Test
    fun `voice search helper builds speech intent and normalizes persian queries`() {
        val intent = VoiceSearchHelper.buildSpeechIntent("نام آهنگ را بگویید")
        assertEquals(RecognizerIntent.ACTION_RECOGNIZE_SPEECH, intent.action)
        assertEquals("fa-IR", intent.getStringExtra(RecognizerIntent.EXTRA_LANGUAGE))
        assertEquals("نام آهنگ را بگویید", intent.getStringExtra(RecognizerIntent.EXTRA_PROMPT))

        assertEquals("شادمهر عقیلی", VoiceSearchHelper.normalizeSpokenSongQuery("پخش کن شادمهر عقیلي؟"))
        assertEquals("محسن یگانه", VoiceSearchHelper.normalizeSpokenSongQuery("محسن یگانه رو پخش کن"))
        assertEquals("آهنگ جدید", VoiceSearchHelper.normalizeSpokenSongQuery("آهنگ جدید"))

        val resultIntent = Intent().putStringArrayListExtra(
            RecognizerIntent.EXTRA_RESULTS,
            arrayListOf("   ", "جستجو کن ریمیکس شاد!")
        )
        assertEquals("ریمیکس شاد", VoiceSearchHelper.extractBestQuery(resultIntent))
        assertNull(VoiceSearchHelper.extractBestQuery(null))
    }

    @Test
    fun `ai voice search repository parses structured gemini json response cleanly`() {
        val rawJson = """
            {
              "heardText": "یه ریمیکس شاد برای ماشین از شادمهر بذار",
              "searchQuery": "شادمهر عقیلی",
              "matchedTrackIds": ["local_12", "local_45"],
              "suggestedMoodPreset": "CLUB_REMIX",
              "aiNote": "ریمیکس‌های شاد شادمهر عقیلی برای شما جستجو شد."
            }
        """.trimIndent()

        val parsed = AiVoiceSearchRepository.parseStructuredResponse(rawJson)
        assertEquals("یه ریمیکس شاد برای ماشین از شادمهر بذار", parsed.heardText)
        assertEquals("شادمهر عقیلی", parsed.searchQuery)
        assertEquals(listOf("local_12", "local_45"), parsed.matchedTrackIds)
        assertEquals(TrendingPreset.CLUB_REMIX, parsed.suggestedMoodPreset)
        assertEquals("ریمیکس‌های شاد شادمهر عقیلی برای شما جستجو شد.", parsed.aiNote)
    }

    @Test
    fun `android auto manifest metadata, media library service filters and browse tree are configured`() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val appInfo = context.packageManager.getApplicationInfo(
            context.packageName,
            PackageManager.GET_META_DATA
        )
        val carDescRes = appInfo.metaData?.getInt("com.google.android.gms.car.application") ?: 0
        assertEquals(R.xml.automotive_app_desc, carDescRes)

        listOf(
            "androidx.media3.session.MediaLibraryService",
            "androidx.media3.session.MediaSessionService",
            "android.media.browse.MediaBrowserService"
        ).forEach { action ->
            val intent = Intent(action).apply { `package` = context.packageName }
            val resolved = context.packageManager.queryIntentServices(intent, 0)
            assertTrue("Service action missing in manifest: $action", resolved.isNotEmpty())
        }

        val root = com.example.player.AutoMediaLibraryTree.buildRootItem()
        assertEquals(com.example.player.AutoMediaLibraryTree.ROOT_ID, root.mediaId)
        assertEquals(true, root.mediaMetadata.isBrowsable)
        assertEquals(false, root.mediaMetadata.isPlayable)

        val categories = com.example.player.AutoMediaLibraryTree.buildCategoryItems()
        assertEquals(3, categories.size)
        assertTrue(categories.all { it.mediaMetadata.isBrowsable == true && it.mediaMetadata.isPlayable == false })

        val sampleTrack = MusicTrack(
            id = "ms_42",
            title = "جاده شمال",
            artist = "بهنام بانی",
            album = "آلبوم تست",
            durationMs = 210_000L,
            mediaUri = "content://media/external/audio/media/42",
            artworkUri = "",
            isFavorite = true
        )
        val playable = com.example.player.AutoMediaLibraryTree.toPlayableMediaItem(sampleTrack)
        assertEquals("ms_42", playable.mediaId)
        assertEquals(false, playable.mediaMetadata.isBrowsable)
        assertEquals(true, playable.mediaMetadata.isPlayable)
        assertEquals("جاده شمال", playable.mediaMetadata.title?.toString())
        assertEquals("بهنام بانی", playable.mediaMetadata.artist?.toString())

        val filtered = com.example.player.AutoMediaLibraryTree.filterTracks(listOf(sampleTrack), "بهنام")
        assertEquals(1, filtered.size)
        assertEquals(listOf("ms_42"), com.example.player.AutoMediaLibraryTree.paginate(listOf("ms_42", "ms_99"), 0, 1))
    }

    @Test
    @androidx.annotation.OptIn(androidx.media3.common.util.UnstableApi::class)
    fun `playback service suppresses absent car connection provider query and restores background executor`() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        assertFalse(com.example.player.MusicPlaybackService.hasCarConnectionProvider(context))

        val originalExecutor = androidx.media3.common.util.BackgroundExecutor.get()
        val controller = org.robolectric.Robolectric.buildService(com.example.player.MusicPlaybackService::class.java)
        controller.create()
        try {
            assertTrue(androidx.media3.common.util.BackgroundExecutor.get() === originalExecutor)
            val service = controller.get()
            val logs = org.robolectric.shadows.ShadowLog.getLogsForTag("ActivityThread")
            assertTrue(logs.none { it.msg.contains("androidx.car.app.connection") })
            val observerRunnable = object : Runnable {
                override fun run() = Unit
            }
            assertFalse(com.example.player.MusicPlaybackService.isCarConnectionObserverTask(observerRunnable))
            service.onTaskRemoved(null)
        } finally {
            controller.destroy()
        }

        val providerInfo = android.content.pm.ProviderInfo().apply {
            authority = com.example.player.MusicPlaybackService.CAR_CONNECTION_AUTHORITY
            packageName = "com.google.android.projection.gearhead"
            name = "com.google.android.projection.gearhead.CarConnectionProvider"
        }
        org.robolectric.Shadows.shadowOf(context.packageManager).addOrUpdateProvider(providerInfo)
        assertTrue(com.example.player.MusicPlaybackService.hasCarConnectionProvider(context))
    }

    @Test
    fun `google session helper detects sha1 mismatch and formats cancellation diagnostics`() {
        val expectedSha1 = "711537411f7ce2dd0750814c33c4bf703ecfcb32"
        val mismatchSha1 = "aabbccddeeff00112233445566778899aabbccdd"

        assertEquals(
            "71:15:37:41:1F:7C:E2:DD:07:50:81:4C:33:C4:BF:70:3E:CF:CB:32",
            com.example.auth.GoogleSessionHelper.formatSha1WithColons(expectedSha1)
        )
        assertTrue(com.example.auth.GoogleSessionHelper.isExpectedDebugSha1(expectedSha1))
        assertFalse(com.example.auth.GoogleSessionHelper.isExpectedDebugSha1(mismatchSha1))

        val mismatchMessage = com.example.auth.GoogleSessionHelper.buildCancellationErrorMessage(
            rawErrorMessage = "Activity is cancelled by the user.",
            runtimeSha1Hex = mismatchSha1
        )
        assertTrue(mismatchMessage.contains("SHA-1"))
        assertTrue(mismatchMessage.contains("AA:BB:CC:DD"))

        val validSha1GmsDetail = com.example.auth.GoogleSessionHelper.buildCancellationErrorMessage(
            rawErrorMessage = "16: Cannot find a matching credential",
            runtimeSha1Hex = expectedSha1
        )
        assertTrue(validSha1GmsDetail.contains("16: Cannot find a matching credential"))
        assertTrue(validSha1GmsDetail.contains("روش جایگزین"))

        val validSha1GenericCancel = com.example.auth.GoogleSessionHelper.buildCancellationErrorMessage(
            rawErrorMessage = "Activity is cancelled by the user.",
            runtimeSha1Hex = expectedSha1
        )
        assertTrue(validSha1GenericCancel.contains("روش جایگزین"))
    }

    @Test
    fun `downloaded tracks persist in preferences and load into offline library`() = runTest {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val prefs = MusicPreferences(context)
        val downloadsDir = java.io.File(context.filesDir, "downloads").apply { mkdirs() }
        val localAudioFile = java.io.File(downloadsDir, "test_offline_track.mp3").apply {
            writeBytes(ByteArray(128) { 1 })
        }

        try {
            val offlineTrack = MusicTrack(
                id = "ytm_offline_1",
                title = "تقدیر",
                artist = "شادمهر عقیلی",
                album = "آلبوم",
                durationMs = 215_000L,
                mediaUri = android.net.Uri.fromFile(localAudioFile).toString(),
                artworkUri = "",
                isOnline = false,
                isDownloaded = true,
                sourceLabel = "دانلود شده",
                youtubeVideoId = "offline_1"
            )
            prefs.addDownloadedTrack(offlineTrack)

            val stored = prefs.prefsFlow.first()
            assertTrue(stored.downloadedTracks.any { it.id == "ytm_offline_1" })

            val repo = com.example.player.MusicLibraryRepository(context, prefs)
            val loadedTracks = repo.loadAllTracks(
                favoriteIds = emptySet(),
                importedUris = emptySet(),
                downloadedTracks = stored.downloadedTracks
            )
            val found = loadedTracks.firstOrNull { it.id == "ytm_offline_1" }
            assertEquals("تقدیر", found?.title)
            assertTrue(found?.isDownloaded == true)
            assertFalse(found?.isOnline == true)

            prefs.removeDownloadedTrack("ytm_offline_1")
            val afterRemove = prefs.prefsFlow.first()
            assertFalse(afterRemove.downloadedTracks.any { it.id == "ytm_offline_1" })
        } finally {
            localAudioFile.delete()
        }
    }
}
