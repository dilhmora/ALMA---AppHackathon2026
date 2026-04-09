//
//  SplashView.swift
//  ALMA
//

import SwiftUI

// MARK: - Heart Shape
struct HeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var path = Path()

        path.move(to: CGPoint(x: w * 0.5, y: h * 0.9))
        path.addCurve(
            to: CGPoint(x: w * 0.5, y: h * 0.25),
            control1: CGPoint(x: w * (-0.1), y: h * 0.55),
            control2: CGPoint(x: w * 0.15, y: h * (-0.15))
        )
        path.addCurve(
            to: CGPoint(x: w * 0.5, y: h * 0.9),
            control1: CGPoint(x: w * 0.85, y: h * (-0.15)),
            control2: CGPoint(x: w * 1.1, y: h * 0.55)
        )
        return path
    }
}

// MARK: - Dandelion Stem
struct DandelionStem: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()

        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: rect.midX + 25, y: rect.maxY),
            control: CGPoint(x: rect.midX - 10, y: rect.midY)
        )
        return path
    }
}

// MARK: - Seed Model
struct DandelionSeed: Identifiable {
    let id = UUID()
    let angle: Double
    let radius: CGFloat
    let heartSize: CGFloat

    let driftX: CGFloat
    let driftY: CGFloat
    let peelDelay: Double
    let rotationSpeed: Double
}

// MARK: - Splash View
struct SplashView: View {

    @State private var phaseStemDraw = false
    @State private var phaseCoreGlow = false
    @State private var phaseSeedsExpand = false
    @State private var phaseFlight = false
    @State private var phaseSeedsFadeOut = false

    @State private var phaseStemDisappear = false
    @State private var showBrand = false
    @State private var showTagline = false

    @State private var contentOpacity: Double = 1
    @State private var whiteOverlayOpacity: Double = 0

    private let titleLetters = Array("ALMA").map(String.init)

    // MARK: - Organic distribution
    private let seeds: [DandelionSeed] = {
        var arr = [DandelionSeed]()

        let rings = [
            (count: 12, radius: 25.0),
            (count: 24, radius: 45.0),
            (count: 36, radius: 60.0),
            (count: 45, radius: 85.0)
        ]

        for ring in rings {
            for i in 0..<ring.count {
                let fraction = Double(i) / Double(ring.count)
                let angle = fraction * 2.0 * .pi + Double.random(in: -0.2...0.2)
                let radius = CGFloat(ring.radius) + CGFloat.random(in: -8...8)
                let size = CGFloat.random(in: 5...10)

                let dX = CGFloat.random(in: 250...750)
                let dY = CGFloat.random(in: -300...100)

                let windDirection = (cos(angle) + 1.0) / 2.0
                let peelDelay = (windDirection * 1.5) + Double.random(in: 0...0.2)

                let rotationSpeed = Double.random(in: 180...540)

                arr.append(
                    DandelionSeed(
                        angle: angle,
                        radius: radius,
                        heartSize: size,
                        driftX: dX,
                        driftY: dY,
                        peelDelay: peelDelay,
                        rotationSpeed: rotationSpeed
                    )
                )
            }
        }

        return arr
    }()

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.2, green: 0.6, blue: 0.9),
                    Color(red: 0.1, green: 0.4, blue: 0.8),
                    Color(red: 0.05, green: 0.3, blue: 0.7)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ZStack {
                flowerView
                    .offset(y: -28)

                brandView
            }
            .opacity(contentOpacity)

            Color.white
                .ignoresSafeArea()
                .opacity(whiteOverlayOpacity)
        }
        .onAppear {
            runEntrance()
        }
    }

    // MARK: - Flower
    private var flowerView: some View {
        ZStack {
            DandelionStem()
                .trim(from: 0, to: phaseStemDraw ? 1 : 0)
                .stroke(.white, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .frame(width: 60, height: 160)
                .offset(y: 80)
                .opacity(phaseStemDisappear ? 0 : 1)
                .scaleEffect(phaseStemDisappear ? 0.96 : 1.0, anchor: .top)
                .blur(radius: phaseStemDisappear ? 2 : 0)
                .animation(.easeOut(duration: 1.2), value: phaseStemDraw)
                .animation(.easeInOut(duration: 0.45), value: phaseStemDisappear)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white, .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 10
                    )
                )
                .frame(width: 20, height: 20)
                .scaleEffect(phaseCoreGlow ? 1 : 0)
                .opacity(phaseStemDisappear ? 0 : 1)
                .blur(radius: phaseStemDisappear ? 4 : 0)
                .animation(
                    .spring(response: 0.8, dampingFraction: 0.6).delay(0.2),
                    value: phaseCoreGlow
                )
                .animation(.easeInOut(duration: 0.35), value: phaseStemDisappear)

            ForEach(seeds) { seed in
                ZStack {
                    Capsule()
                        .fill(.white)
                        .frame(width: phaseSeedsExpand ? seed.radius : 0, height: 1.0)
                        .offset(x: phaseSeedsExpand ? seed.radius / 2 : 0)
                        .opacity(phaseFlight ? 0 : (phaseSeedsExpand ? 0.4 : 0))
                        .animation(
                            phaseFlight
                            ? .easeOut(duration: 0.1).delay(seed.peelDelay)
                            : .easeOut(duration: 0.8).delay(Double.random(in: 0...0.2)),
                            value: phaseFlight
                        )
                        .animation(
                            .easeOut(duration: 0.8).delay(Double.random(in: 0...0.2)),
                            value: phaseSeedsExpand
                        )

                    HeartShape()
                        .fill(.white)
                        .frame(width: seed.heartSize, height: seed.heartSize)
                        .rotationEffect(.degrees(90))
                        .offset(x: phaseSeedsExpand ? seed.radius : 0)
                        .animation(
                            .easeOut(duration: 0.8).delay(Double.random(in: 0...0.2)),
                            value: phaseSeedsExpand
                        )
                }
                .frame(width: 0, height: 0, alignment: .center)
                .rotationEffect(.radians(seed.angle))
                .offset(
                    x: phaseFlight ? seed.driftX : 0,
                    y: phaseFlight ? seed.driftY : 0
                )
                .rotationEffect(.degrees(phaseFlight ? seed.rotationSpeed : 0))
                .scaleEffect(phaseSeedsExpand ? 1.0 : 0.0)
                .opacity(phaseSeedsFadeOut ? 0 : (phaseSeedsExpand ? 1 : 0))
                .animation(
                    .timingCurve(0.4, 0.0, 0.2, 1.0, duration: 4.0).delay(seed.peelDelay),
                    value: phaseFlight
                )
                .animation(
                    .easeOut(duration: 1.35).delay(seed.peelDelay + 2.0),
                    value: phaseSeedsFadeOut
                )
            }
        }
        .frame(width: 220, height: 220)
    }

    // MARK: - Brand
    private var brandView: some View {
        VStack(spacing: 16) {
            HStack(spacing: 2) {
                ForEach(Array(titleLetters.enumerated()), id: \.offset) { index, letter in
                    SplashAnimatedLetter(
                        character: letter,
                        index: index,
                        trigger: showBrand
                    )
                }
            }
            .padding(.horizontal, 4)

            VStack(spacing: 12) {
                Capsule()
                    .fill(.white.opacity(0.38))
                    .frame(width: 76, height: 1.5)

                Text("EL REFUGIO DE TUS RECUERDOS")
                    .font(.system(size: 11, weight: .semibold, design: .default))
                    .foregroundStyle(.white.opacity(0.82))
                    .kerning(4.5)
            }
            .opacity(showTagline ? 1 : 0)
            .offset(y: showTagline ? 0 : 12)
            .blur(radius: showTagline ? 0 : 6)
            .animation(.easeOut(duration: 0.6), value: showTagline)
        }
        .offset(y: showBrand ? 18 : 120)
        .opacity(showBrand ? 1 : 0)
        .scaleEffect(showBrand ? 1.0 : 0.92)
        .blur(radius: showBrand ? 0 : 10)
        .animation(
            .spring(response: 0.95, dampingFraction: 0.84, blendDuration: 0.18),
            value: showBrand
        )
    }

    // MARK: - Timeline
    private func runEntrance() {
        phaseStemDraw = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            phaseCoreGlow = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            phaseSeedsExpand = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.05) {
            phaseFlight = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.45) {
            phaseStemDisappear = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.62) {
            showBrand = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 3.05) {
            phaseSeedsFadeOut = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 3.35) {
            showTagline = true
        }

        withAnimation(.easeIn(duration: 0.75).delay(5.7)) {
            contentOpacity = 0
        }

        withAnimation(.easeIn(duration: 0.55).delay(6.05)) {
            whiteOverlayOpacity = 1.0
        }
    }
}

// MARK: - Animated Letter
struct SplashAnimatedLetter: View {
    let character: String
    let index: Int
    let trigger: Bool

    @State private var offset: CGFloat = 26
    @State private var opacity: Double = 0
    @State private var scale: CGFloat = 0.92
    @State private var blur: CGFloat = 8

    var body: some View {
        Text(character)
            .font(.system(size: 48, weight: .black, design: .default))
            .kerning(10)
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.14), radius: 10, x: 0, y: 4)
            .offset(y: offset)
            .opacity(opacity)
            .scaleEffect(scale)
            .blur(radius: blur)
            .onChange(of: trigger) { _, newValue in
                guard newValue else { return }

                let delay = Double(index) * 0.07
                withAnimation(.spring(response: 0.55, dampingFraction: 0.78).delay(delay)) {
                    offset = 0
                    opacity = 1
                    scale = 1.0
                    blur = 0
                }
            }
    }
}

#Preview {
    SplashView()
}
