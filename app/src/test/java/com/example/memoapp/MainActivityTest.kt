package com.example.memoapp

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** ひな形の動作確認用。Robolectric で PC 上で画面を起動できることを確かめる */
@RunWith(RobolectricTestRunner::class)
class MainActivityTest {
    @get:Rule
    val composeRule = createAndroidComposeRule<MainActivity>()

    @Test
    fun 起動するとアプリ名が表示される() {
        composeRule.onNodeWithText("MemoApp").assertIsDisplayed()
    }
}
