//
//  ActivityView.swift
//  ShimaenagaPetGame
//
//  iOS の共有シート（UIActivityViewController）を SwiftUI から出すための薄い包み。
//  遊びの記録（playlog.jsonl）を、保護者が AirDrop やファイル保存で書き出すのに使う。
//

import SwiftUI
import UIKit

struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
