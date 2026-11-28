//
//  BirdView.swift
//  ShimaenagaPetGame
//
//  コードで描いたシマエナガ（右向き）。試作 spike/touch-toy の描き方を参考に書き直したもの。
//

import SwiftUI

/// 顔の表情。
struct BirdFace: Equatable {
    var eyesClosed = false
    var blush = false
    var mouthOpen = false
}

struct BirdView: View {
    var face = BirdFace()
    /// 羽の角度（羽づくろいなどで動かす）
    var wingAngle: Double = -28

    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width
            let dark = Color(red: 0.20, green: 0.17, blue: 0.16)
            ZStack {
                // しっぽ
                Capsule()
                    .fill(dark)
                    .frame(width: s * 0.5, height: s * 0.09)
                    .rotationEffect(.degrees(-22))
                    .offset(x: -s * 0.52, y: s * 0.12)
                // あし
                ForEach([-0.1, 0.1], id: \.self) { dx in
                    Capsule()
                        .fill(dark)
                        .frame(width: s * 0.03, height: s * 0.12)
                        .offset(x: s * dx, y: s * 0.46)
                }
                // からだ
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.white, .white, Color(red: 0.90, green: 0.93, blue: 0.97)],
                            center: UnitPoint(x: 0.45, y: 0.38),
                            startRadius: 0, endRadius: s * 0.55
                        )
                    )
                    .frame(width: s * 0.92, height: s * 0.92)
                    .shadow(color: Color(red: 0.5, green: 0.62, blue: 0.78).opacity(0.35), radius: s * 0.04, y: s * 0.02)
                // はね
                Ellipse()
                    .fill(
                        LinearGradient(colors: [dark, Color(red: 0.42, green: 0.30, blue: 0.24)], startPoint: .top, endPoint: .bottom)
                    )
                    .frame(width: s * 0.34, height: s * 0.2)
                    .rotationEffect(.degrees(wingAngle), anchor: .trailing)
                    .offset(x: -s * 0.3, y: s * 0.08)
                // ほっぺ
                ForEach([-0.06, 0.34], id: \.self) { dx in
                    Circle()
                        .fill(Color(red: 1.0, green: 0.62, blue: 0.68))
                        .frame(width: s * 0.13)
                        .blur(radius: s * 0.02)
                        .opacity(face.blush ? 0.85 : 0)
                        .offset(x: s * dx, y: -s * 0.02)
                }
                // め
                ForEach([0.0, 0.28], id: \.self) { dx in
                    eye(size: s, dark: dark)
                        .offset(x: s * dx, y: -s * 0.12)
                }
                // くちばし
                Ellipse()
                    .fill(dark)
                    .frame(width: s * 0.06, height: face.mouthOpen ? s * 0.09 : s * 0.045)
                    .offset(x: s * 0.14, y: -s * 0.04)
            }
            .frame(width: s, height: s)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    @ViewBuilder
    private func eye(size s: CGFloat, dark: Color) -> some View {
        if face.eyesClosed {
            Capsule()
                .fill(dark)
                .frame(width: s * 0.09, height: s * 0.022)
        } else {
            ZStack {
                Circle().fill(dark).frame(width: s * 0.075)
                Circle().fill(.white).frame(width: s * 0.024).offset(x: s * 0.012, y: -s * 0.014)
            }
        }
    }
}

struct BerryView: View {
    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width
            ZStack {
                Circle().fill(Color(red: 0.86, green: 0.16, blue: 0.24))
                Circle().fill(.white.opacity(0.7)).frame(width: s * 0.25).offset(x: -s * 0.16, y: -s * 0.18)
                Capsule().fill(Color(red: 0.30, green: 0.55, blue: 0.28))
                    .frame(width: s * 0.1, height: s * 0.3)
                    .offset(y: -s * 0.55)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// ふわっと上がって消える小さな絵（ハート・音符・きらきら・雪・💤）。
struct FloatingSymbolView: View {
    let systemName: String
    let color: Color
    var size: CGFloat = 26
    var rise: CGFloat = 70
    var duration: Double = 1.2

    @State private var risen = false

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size))
            .foregroundStyle(color)
            .offset(y: risen ? -rise : 0)
            .opacity(risen ? 0 : 1)
            .scaleEffect(risen ? 1.3 : 0.6)
            .onAppear {
                withAnimation(.easeOut(duration: duration)) { risen = true }
            }
    }
}

#Preview {
    BirdView(face: BirdFace(blush: true))
        .frame(width: 200)
}
