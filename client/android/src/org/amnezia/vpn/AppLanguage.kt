package org.amnezia.vpn

import android.content.Context
import android.content.res.Configuration
import android.view.ContextThemeWrapper
import java.util.Locale
import org.amnezia.vpn.util.Prefs

private const val PREFS_APP_LANGUAGE = "APP_LANGUAGE"

object AppLanguage {
    var tag: String = Prefs.load<String>(PREFS_APP_LANGUAGE)

    fun save(newTag: String) {
        tag = newTag
        Prefs.save(PREFS_APP_LANGUAGE, newTag)
    }
}

fun Context.localized(): Context {
    if (AppLanguage.tag.isEmpty()) return this
    val configuration = Configuration().apply { setLocale(Locale.forLanguageTag(AppLanguage.tag)) }
    return ContextThemeWrapper(this, theme).apply { applyOverrideConfiguration(configuration) }
}
