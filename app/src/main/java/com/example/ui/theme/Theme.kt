package com.example.ui.theme

import android.os.Build
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.material3.dynamicLightColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp

private val AvaDarkColorScheme = darkColorScheme(
    primary = AppleMusicRedDark,
    onPrimary = Color.White,
    primaryContainer = AppleMusicRedContainerDark,
    onPrimaryContainer = AppleMusicOnRedContainerDark,
    secondary = AppleMusicCoralDark,
    onSecondary = Color.White,
    secondaryContainer = AppleMusicCoralContainerDark,
    onSecondaryContainer = AppleMusicOnCoralContainerDark,
    tertiary = IosBlueDark,
    onTertiary = Color.White,
    tertiaryContainer = IosBlueContainerDark,
    onTertiaryContainer = IosBlueOnContainerDark,
    background = IosDarkBg,
    onBackground = TextPrimaryDark,
    surface = IosDarkSurface,
    onSurface = TextPrimaryDark,
    surfaceVariant = IosDarkSurfaceMid,
    onSurfaceVariant = TextSecondaryDark,
    surfaceContainerLowest = IosDarkBg,
    surfaceContainerLow = IosDarkSurfaceLow,
    surfaceContainer = IosDarkSurfaceMid,
    surfaceContainerHigh = IosDarkSurfaceHigh,
    surfaceContainerHighest = IosDarkSurfaceHighest,
    inverseSurface = MiniGlassDarkSurface,
    inverseOnSurface = MiniGlassDarkOnSurface,
    inversePrimary = AppleMusicRedDark,
    outline = IosDarkOutline,
    outlineVariant = IosDarkOutlineVariant
)

private val AvaLightColorScheme = lightColorScheme(
    primary = AppleMusicRedLight,
    onPrimary = Color.White,
    primaryContainer = AppleMusicRedContainerLight,
    onPrimaryContainer = AppleMusicOnRedContainerLight,
    secondary = AppleMusicCoralLight,
    onSecondary = Color.White,
    secondaryContainer = AppleMusicCoralContainerLight,
    onSecondaryContainer = AppleMusicOnCoralContainerLight,
    tertiary = IosBlueLight,
    onTertiary = Color.White,
    tertiaryContainer = IosBlueContainerLight,
    onTertiaryContainer = IosBlueOnContainerLight,
    background = IosLightBg,
    onBackground = TextPrimaryLight,
    surface = IosLightGroupedBg,
    onSurface = TextPrimaryLight,
    surfaceVariant = IosLightSurfaceMid,
    onSurfaceVariant = TextSecondaryLight,
    surfaceContainerLowest = IosLightBg,
    surfaceContainerLow = IosLightSurfaceLow,
    surfaceContainer = IosLightSurfaceMid,
    surfaceContainerHigh = IosLightSurfaceHigh,
    surfaceContainerHighest = IosLightSurfaceHighest,
    inverseSurface = MiniGlassLightSurface,
    inverseOnSurface = MiniGlassLightOnSurface,
    inversePrimary = AppleMusicRedLight,
    outline = IosLightOutline,
    outlineVariant = IosLightOutlineVariant
)

val AvaShapes = Shapes(
    small = RoundedCornerShape(10.dp),
    medium = RoundedCornerShape(14.dp),
    large = RoundedCornerShape(18.dp),
    extraLarge = RoundedCornerShape(24.dp)
)

@Composable
fun AvaPlayerTheme(
    darkTheme: Boolean = false,
    dynamicColor: Boolean = false,
    content: @Composable () -> Unit
) {
    val colorScheme = when {
        dynamicColor && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
            val context = LocalContext.current
            if (darkTheme) dynamicDarkColorScheme(context) else dynamicLightColorScheme(context)
        }
        darkTheme -> AvaDarkColorScheme
        else -> AvaLightColorScheme
    }

    MaterialTheme(
        colorScheme = colorScheme,
        typography = Typography,
        shapes = AvaShapes,
        content = content
    )
}
