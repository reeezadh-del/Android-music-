package com.example.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.DarkMode
import androidx.compose.material.icons.rounded.LightMode
import androidx.compose.material.icons.rounded.Public
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.example.R
import com.example.player.MusicTrack
import com.example.ui.components.AvaSearchField
import com.example.ui.components.EditorialPageHeader
import com.example.ui.components.EditorialSectionHeader
import com.example.ui.components.TrackRowItem

@Composable
fun SearchScreen(
    query: String,
    localTracks: List<MusicTrack>,
    onlineTracks: List<MusicTrack>,
    youtubeTracks: List<MusicTrack>,
    currentTrackId: String?,
    isPlaying: Boolean,
    useDarkTheme: Boolean,
    onToggleTheme: () -> Unit,
    onQueryChange: (String) -> Unit,
    onSearchOnline: (String) -> Unit,
    onVoiceSearchClick: () -> Unit,
    onPlayTrack: (MusicTrack) -> Unit,
    onToggleFavorite: (MusicTrack) -> Unit,
    modifier: Modifier = Modifier
) {
    val focusManager = LocalFocusManager.current
    val trimmed = query.trim()

    val matchedLocal = remember(trimmed, localTracks) {
        if (trimmed.isBlank()) {
            localTracks.take(12)
        } else {
            localTracks.filter {
                it.title.contains(trimmed, ignoreCase = true) ||
                    it.artist.contains(trimmed, ignoreCase = true)
            }
        }
    }

    val matchedOnline = remember(trimmed, onlineTracks, youtubeTracks) {
        val combined = (youtubeTracks + onlineTracks).distinctBy { it.id }
        if (trimmed.isBlank()) {
            combined.take(8)
        } else {
            combined.filter {
                it.title.contains(trimmed, ignoreCase = true) ||
                    it.artist.contains(trimmed, ignoreCase = true)
            }
        }
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .padding(horizontal = 16.dp)
            .testTag("search_screen"),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        EditorialPageHeader(
            title = stringResource(R.string.tab_search),
            modifier = Modifier.padding(top = 10.dp),
            leadingAction = {
                IconButton(
                    onClick = onToggleTheme,
                    modifier = Modifier.size(48.dp)
                ) {
                    Box(
                        modifier = Modifier
                            .size(36.dp)
                            .clip(CircleShape)
                            .background(MaterialTheme.colorScheme.surfaceContainerHigh),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = if (useDarkTheme) Icons.Rounded.LightMode else Icons.Rounded.DarkMode,
                            contentDescription = stringResource(
                                if (useDarkTheme) R.string.theme_toggle_to_light else R.string.theme_toggle_to_dark
                            ),
                            tint = MaterialTheme.colorScheme.onBackground,
                            modifier = Modifier.size(18.dp)
                        )
                    }
                }
            }
        )

        AvaSearchField(
            value = query,
            onValueChange = onQueryChange,
            placeholderText = stringResource(R.string.search_all_hint),
            voiceContentDescription = stringResource(R.string.voice_search_cd),
            onVoiceSearchClick = {
                focusManager.clearFocus()
                onVoiceSearchClick()
            },
            onSubmitSearch = {
                focusManager.clearFocus()
                if (trimmed.isNotBlank()) onSearchOnline(trimmed)
            },
            keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
            keyboardActions = KeyboardActions(
                onSearch = {
                    focusManager.clearFocus()
                    if (trimmed.isNotBlank()) onSearchOnline(trimmed)
                }
            ),
            inputTestTag = "global_search_input",
            voiceTestTag = "voice_search_global_button"
        )

        if (trimmed.isNotBlank()) {
            Surface(
                onClick = {
                    focusManager.clearFocus()
                    onSearchOnline(trimmed)
                },
                shape = RoundedCornerShape(14.dp),
                color = MaterialTheme.colorScheme.surfaceContainerHigh,
                contentColor = MaterialTheme.colorScheme.tertiary,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(48.dp)
                    .testTag("search_online_shortcut_button")
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(horizontal = 14.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.Center
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Public,
                        contentDescription = null,
                        modifier = Modifier.size(18.dp)
                    )
                    Spacer(modifier = Modifier.width(8.dp))
                    Text(
                        text = "${stringResource(R.string.search_online_action)}: «$trimmed»",
                        style = MaterialTheme.typography.labelLarge,
                        fontWeight = FontWeight.SemiBold
                    )
                }
            }
        }

        if (matchedLocal.isEmpty() && matchedOnline.isEmpty()) {
            Box(
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth(),
                contentAlignment = Alignment.Center
            ) {
                Column(
                    modifier = Modifier.padding(horizontal = 24.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Text(
                        text = if (trimmed.isBlank()) "جستجوی موسیقی" else "نتیجه‌ای پیدا نشد",
                        style = MaterialTheme.typography.titleLarge,
                        fontWeight = FontWeight.Bold,
                        color = MaterialTheme.colorScheme.onBackground,
                        textAlign = TextAlign.Center
                    )
                    Text(
                        text = if (trimmed.isBlank()) {
                            "نام آهنگ، خواننده یا ریمیکس را بنویسید یا از جستجوی صوتی استفاده کنید."
                        } else {
                            "عبارت دیگری امتحان کنید یا دکمه جستجوی آنلاین را بزنید."
                        },
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        textAlign = TextAlign.Center
                    )
                }
            }
        } else {
            LazyColumn(
                modifier = Modifier.weight(1f),
                contentPadding = PaddingValues(bottom = 24.dp),
                verticalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                if (matchedLocal.isNotEmpty()) {
                    item(key = "search_local_header") {
                        EditorialSectionHeader(title = stringResource(R.string.tab_library))
                    }
                    items(matchedLocal, key = { "search_loc_${it.id}" }) { track ->
                        TrackRowItem(
                            track = track,
                            isCurrent = currentTrackId == track.id,
                            isPlaying = isPlaying,
                            onClick = { onPlayTrack(track) },
                            onToggleFavorite = { onToggleFavorite(track) },
                            onRemoveImported = null
                        )
                    }
                }

                if (matchedOnline.isNotEmpty()) {
                    item(key = "search_online_header") {
                        EditorialSectionHeader(title = stringResource(R.string.tab_online))
                    }
                    items(matchedOnline, key = { "search_on_${it.id}" }) { track ->
                        TrackRowItem(
                            track = track,
                            isCurrent = currentTrackId == track.id,
                            isPlaying = isPlaying,
                            onClick = { onPlayTrack(track) },
                            onToggleFavorite = { onToggleFavorite(track) },
                            onRemoveImported = null
                        )
                    }
                }
            }
        }
    }
}
