//
//  ZukanRules.swift
//  ShimaenagaGameCore
//

/// 段の値と 1 日の上限（1 日の上限は設計書 2026-11-28 §3.2 のまま。段は設計書 2026-12-13 §3 で変えた）。
public enum ZukanRules {
    /// その日に出せる新しいしぐさの数。初日 2・2 日目から 1。
    public static func dailyLimit(isFirstDay: Bool) -> Int {
        isFirstDay ? 2 : 1
    }

    /// その日 `unlockIndexToday` 番目（0 始まり）の食べ物に必要な進み（設計書 2026-12-13 §3）。
    /// 進みは、前の食べ物が出てから（まだ出ていなければ、届かなかった日から続けて）貯めたなかよし。
    /// 初日は 1 つ目が 6（木の実 2 個）、2 つ目が 60。2 日目以降は 20（あげる 7 回）。
    /// `unlockIndexToday` が上限と同じときの値は「またあしたね」を出す値として使う（初日 60・以降 20）。
    public static func threshold(unlockIndexToday: Int, isFirstDay: Bool) -> Int {
        guard isFirstDay else { return 20 }
        return unlockIndexToday == 0 ? 6 : 60
    }
}
