plugins {
    // ルートに check を作り、ルートの .kts も ktlint で検査するため（docs/adr/T002_ktlint.md）
    base
    alias(libs.plugins.android.application) apply false
    alias(libs.plugins.kotlin.compose) apply false
    alias(libs.plugins.ktlint)
}

ktlint {
    version.set(libs.versions.ktlint)
}
