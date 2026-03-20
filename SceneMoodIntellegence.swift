import UIKit
import CoreImage


struct SceneMood {
    let moodName: String
    let emoji: String
    let kidsSummary: String
    let kidsExplanation: String
    let dominantColors: [String]
    let backgroundTint: UIColor
}

enum ColourTemperature: String {
    case warm
    case cool
    case dark
    case neutral
    case vivid
}


class SceneMoodIntelligence {


    static func analyzeScene(
        pixelBuffer: CVPixelBuffer,
        displayTransform: CGAffineTransform,
        viewSize: CGSize
    ) -> SceneMood {

        let sampledColors = sampleGrid(
            pixelBuffer: pixelBuffer,
            displayTransform: displayTransform,
            viewSize: viewSize
        )

        let classifications = sampledColors.map { classifyTemperature($0) }

        var counts: [ColourTemperature: Int] = [
            .warm: 0, .cool: 0, .dark: 0, .neutral: 0, .vivid: 0
        ]
        for temp in classifications { counts[temp, default: 0] += 1 }

        let sorted = counts.sorted { $0.value > $1.value }
        let dominant  = sorted[0].key
        let secondary = sorted.count > 1 ? sorted[1].key : dominant

        let dominantColorNames = dominantColorNameSamples(from: sampledColors)

        return mood(dominant: dominant, secondary: secondary, colorNames: dominantColorNames)
    }

    private static func sampleGrid(
        pixelBuffer: CVPixelBuffer,
        displayTransform: CGAffineTransform,
        viewSize: CGSize
    ) -> [UIColor] {
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
            .transformed(by: displayTransform)

        let context = CIContext()
        var colors: [UIColor] = []

        let margin = 0.1
        let steps = 5
        for row in 0..<steps {
            for col in 0..<steps {
                let normX = margin + (Double(col) / Double(steps - 1)) * (1.0 - 2 * margin)
                let normY = margin + (Double(row) / Double(steps - 1)) * (1.0 - 2 * margin)

                let x = normX * ciImage.extent.width  + ciImage.extent.minX
                let y = normY * ciImage.extent.height + ciImage.extent.minY

                let sampleSize: CGFloat = 20
                let cropRect = CGRect(
                    x: max(ciImage.extent.minX, CGFloat(x) - sampleSize / 2),
                    y: max(ciImage.extent.minY, CGFloat(y) - sampleSize / 2),
                    width: sampleSize, height: sampleSize
                )
                let cropped = ciImage.cropped(to: cropRect)

                let extentVector = CIVector(
                    x: cropped.extent.origin.x,
                    y: cropped.extent.origin.y,
                    z: cropped.extent.size.width,
                    w: cropped.extent.size.height
                )

                guard let filter = CIFilter(
                    name: "CIAreaAverage",
                    parameters: [kCIInputImageKey: cropped, kCIInputExtentKey: extentVector]
                ), let output = filter.outputImage else { continue }

                var bitmap = [UInt8](repeating: 0, count: 4)
                context.render(
                    output,
                    toBitmap: &bitmap,
                    rowBytes: 4,
                    bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                    format: .RGBA8,
                    colorSpace: CGColorSpaceCreateDeviceRGB()
                )

                let color = UIColor(
                    red:   CGFloat(bitmap[0]) / 255,
                    green: CGFloat(bitmap[1]) / 255,
                    blue:  CGFloat(bitmap[2]) / 255,
                    alpha: 1
                )
                colors.append(color)
            }
        }
        return colors
    }


    private static func classifyTemperature(_ color: UIColor) -> ColourTemperature {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0
        color.getHue(&h, saturation: &s, brightness: &b, alpha: nil)

        if b < 0.20 { return .dark }

        if s < 0.18 { return .neutral }

        if s > 0.72 && b > 0.45 { return .vivid }

        if h < 0.19 || h > 0.92 { return .warm }

        if h < 0.25 { return .warm }

        if h >= 0.45 && h <= 0.80 { return .cool }

        return .neutral
    }

    private static func dominantColorNameSamples(from colors: [UIColor]) -> [String] {

        let keyIndices = [0, 4, 12, 20, 24].filter { $0 < colors.count }
        var names: [String] = []
        for i in keyIndices {
            let name = ColorIntelligence.analyze(color: colors[i]).colorName
            if !names.contains(name) { names.append(name) }
        }
        return Array(names.prefix(4))
    }


    static func fallbackMood() -> SceneMood {
        SceneMood(
            moodName: "Interesting Mix",
            emoji: "✨",
            kidsSummary: "This place has lots of different feelings!",
            kidsExplanation: "This space has many different colours mixed together, each bringing its own feeling. Look around — can you spot the warmest colour and the coolest colour?",
            dominantColors: [],
            backgroundTint: UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1)
        )
    }

    private static func mood(
        dominant: ColourTemperature,
        secondary: ColourTemperature,
        colorNames: [String]
    ) -> SceneMood {

        switch (dominant, secondary) {

        case (.warm, .warm), (.warm, .vivid):
            return SceneMood(
                moodName: "Warm and Exciting",
                emoji: "🔥",
                kidsSummary: "This place feels full of energy!",
                kidsExplanation: "Warm colours like red, orange and yellow make people feel excited and full of energy. This is why playgrounds and toy shops use these colours — they make you want to move and play!",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.95, green: 0.45, blue: 0.1, alpha: 1)
            )

        case (.warm, .cool), (.cool, .warm):
            return SceneMood(
                moodName: "Lively and Interesting",
                emoji: "⚡",
                kidsSummary: "This place feels exciting and alive!",
                kidsExplanation: "When warm and cool colours mix together, they create a feeling of excitement — like something interesting is about to happen. Your brain loves the contrast!",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.7, green: 0.3, blue: 0.7, alpha: 1)
            )


        case (.warm, .neutral), (.neutral, .warm):
            return SceneMood(
                moodName: "Cosy and Safe",
                emoji: "🤗",
                kidsSummary: "This place feels like a warm hug!",
                kidsExplanation: "Warm colours mixed with natural browns and beiges make a space feel safe and cosy — like home. This is why living rooms and bedrooms often use these colours.",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.85, green: 0.55, blue: 0.2, alpha: 1)
            )

        case (.warm, .dark), (.dark, .warm):
            return SceneMood(
                moodName: "Cosy and Mysterious",
                emoji: "🕯️",
                kidsSummary: "This place feels like a cosy adventure!",
                kidsExplanation: "Warm colours in a dark space feel like candlelight or a campfire — cosy but mysterious. It's exciting and safe at the same time!",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.6, green: 0.25, blue: 0.05, alpha: 1)
            )

        case (.cool, .cool):
            return SceneMood(
                moodName: "Calm and Peaceful",
                emoji: "🌊",
                kidsSummary: "This place feels really calm and relaxing!",
                kidsExplanation: "Blue and cool colours slow your heart down and make you feel peaceful — like floating in water. Schools use blue in quiet areas because it helps kids concentrate and feel calm.",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.2, green: 0.5, blue: 0.85, alpha: 1)
            )

        case (.cool, .neutral), (.neutral, .cool):
            return SceneMood(
                moodName: "Focused and Clear",
                emoji: "🔬",
                kidsSummary: "This place feels clear and ready to think!",
                kidsExplanation: "Cool blues and greys together make a space feel clean and focused — like a laboratory or a library. It's easier to concentrate here because there's nothing too distracting.",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.3, green: 0.55, blue: 0.7, alpha: 1)
            )

        case (.cool, .dark), (.dark, .cool):
            return SceneMood(
                moodName: "Quiet and Mysterious",
                emoji: "🌙",
                kidsSummary: "This place feels like a calm night sky!",
                kidsExplanation: "Dark cool colours feel like nighttime — quiet, still, and a little mysterious. This is why movie theatres and planetariums are dark blue inside — it feels like you've left the everyday world.",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.08, green: 0.15, blue: 0.45, alpha: 1)
            )

        case (.vivid, .vivid):
            return SceneMood(
                moodName: "Fun and Playful",
                emoji: "🎉",
                kidsSummary: "This place feels like a party!",
                kidsExplanation: "Lots of bright vivid colours together feel exciting and playful — like a birthday party or a fun fair! They make your brain feel happy and energised.",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.9, green: 0.2, blue: 0.6, alpha: 1)
            )

        case (.vivid, .cool), (.cool, .vivid):
            return SceneMood(
                moodName: "Creative and Inspired",
                emoji: "🎨",
                kidsSummary: "This place feels great for making things!",
                kidsExplanation: "Bright colours with cool tones make a space feel creative and imaginative — like an art studio. They're stimulating enough to inspire you but cool enough to keep you focused.",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.3, green: 0.4, blue: 0.9, alpha: 1)
            )

        case (.vivid, .neutral), (.neutral, .vivid):
            return SceneMood(
                moodName: "Fresh and Cheerful",
                emoji: "🌈",
                kidsSummary: "This place feels happy and welcoming!",
                kidsExplanation: "A pop of bright colour against a calm neutral background makes a space feel cheerful and friendly — like a smile! This is why many classrooms and children's hospitals use this combination.",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.5, green: 0.75, blue: 0.3, alpha: 1)
            )

        case (.neutral, .neutral):
            return SceneMood(
                moodName: "Grounded and Natural",
                emoji: "🌿",
                kidsSummary: "This place feels calm and natural!",
                kidsExplanation: "Earthy browns, beiges and greys feel grounded and natural — like being outdoors in a forest or on a sandy beach. These colours make you feel steady and relaxed.",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.55, green: 0.45, blue: 0.3, alpha: 1)
            )

        case (.dark, .dark):
            return SceneMood(
                moodName: "Mysterious and Quiet",
                emoji: "🌑",
                kidsSummary: "This place feels very quiet and still.",
                kidsExplanation: "Dark spaces feel mysterious and private — like a secret den or the night sky. Darkness makes us feel aware and curious about what's around us.",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.15, green: 0.15, blue: 0.2, alpha: 1)
            )

        case (.neutral, .dark), (.dark, .neutral):
            return SceneMood(
                moodName: "Serious and Calm",
                emoji: "🗿",
                kidsSummary: "This place feels quiet and grown-up.",
                kidsExplanation: "Dark neutrals feel serious and calm — like a library or a museum after closing time. These colours tell your brain to slow down and pay careful attention.",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.3, green: 0.28, blue: 0.25, alpha: 1)
            )

        case (.vivid, .dark), (.dark, .vivid):
            return SceneMood(
                moodName: "Bold and Dramatic",
                emoji: "🎭",
                kidsSummary: "This place feels bold and dramatic!",
                kidsExplanation: "Bright colours against dark backgrounds are very dramatic — like a spotlight on a stage. Theatres and cinemas use this combination to make things feel exciting and important.",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.55, green: 0.1, blue: 0.55, alpha: 1)
            )

        default:
            return SceneMood(
                moodName: "Interesting Mix",
                emoji: "✨",
                kidsSummary: "This place has lots of different feelings!",
                kidsExplanation: "This space has many different colours mixed together, each bringing its own feeling. Look around — can you spot the warmest colour and the coolest colour?",
                dominantColors: colorNames,
                backgroundTint: UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1)
            )
        }
    }
}
