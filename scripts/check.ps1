# Android lint・ktlint・単体テストをまとめて実行する（AGENTS.md「コマンド」）
# 使い方: powershell -ExecutionPolicy Bypass -File scripts\check.ps1 [追加の Gradle 引数]
#
# - Robolectric（SDK 36）は Java 21 が必要。JAVA_HOME が 21 未満なら Android Studio 同梱の JBR を使う
# - ANDROID_HOME が未設定なら既定の SDK の場所を使う
$ErrorActionPreference = "Stop"

$jbr = "C:\Program Files\Android\Android Studio\jbr"
$javaOk = $false
if ($env:JAVA_HOME -and (Test-Path "$env:JAVA_HOME\release")) {
    $javaOk = (Get-Content "$env:JAVA_HOME\release" -Raw) -match 'JAVA_VERSION="(2[1-9]|[3-9]\d)'
}
if (-not $javaOk) {
    if (-not (Test-Path "$jbr\bin\java.exe")) { throw "Java 21 が見つかりません。Android Studio をインストールするか JAVA_HOME に Java 21 を設定してください" }
    $env:JAVA_HOME = $jbr
}
if (-not $env:ANDROID_HOME) { $env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk" }

Set-Location (Split-Path $PSScriptRoot -Parent)
& .\gradlew.bat check @args
exit $LASTEXITCODE
