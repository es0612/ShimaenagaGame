//
//  ZukanRules.swift
//  ShimaenagaGameCore
//

/// 段の値と 1 日の上限（設計書 2026-11-28 §3.2）。
public enum ZukanRules {
    /// その日に出せる新しいしぐさの数。初日 2・2 日目から 1。
    public static func dailyLimit(isFirstDay: Bool) -> Int {
        isFirstDay ? 2 : 1
    }

    /// その日 `unlockIndexToday` 番目（0 始まり）のしぐさに必要な、その日のなかよし。
    /// 初日は 6（木の実 2 個・1 分以内）から、以降は 60 ずつ（木の実 20 個・1 個約 2.5 秒で約 1 分）。
    /// `unlockIndexToday` が上限と同じときの値は「またあしたね」を出す値として使う。
    public static func threshold(unlockIndexToday: Int, isFirstDay: Bool) -> Int {
        let start = isFirstDay ? 6 : 60
        return start + unlockIndexToday * 60
    }
}
