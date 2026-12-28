// 畫面換了字、焦點沒有跟著動的時候，讓 VoiceOver 念一聲（2026-12-29，第二輪客群卡點）。沒開 VoiceOver 不會有動作。
import SwiftUI

/// 用高優先：按完按鈕焦點會跳走，一般優先的會被蓋掉（跟提示條 Scaffold.swift 的念法一樣）
@MainActor
func sayAloud(_ text: String) {
    if text.isEmpty { return }
    var words: AttributedString = AttributedString(text)
    words.accessibilitySpeechAnnouncementPriority = .high
    AccessibilityNotification.Announcement(words).post()
}
