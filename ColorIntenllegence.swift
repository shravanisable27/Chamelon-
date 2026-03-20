import SwiftUI
import UIKit

class ColorIntelligence {
    
    static let knownColors: [ColorEmotionData] = [
        

        ColorEmotionData(
            colorName: "Red",
            emotion: "Exciting!",
            description: "Red is the color of fire and love.",
            emoji: "🍎",
            uiColor: UIColor(red: 220/255, green: 20/255, blue: 60/255, alpha: 1),
            kidsDescription: "Red like a crunchy apple! "
        ),
        ColorEmotionData(
            colorName: "Dark Red",
            emotion: "Brave!",
            description: "Dark red is bold and powerful.",
            emoji: "🍒",
            uiColor: UIColor(red: 139/255, green: 0/255, blue: 0/255, alpha: 1),
            kidsDescription: "Dark red like sweet cherries! "
        ),

        ColorEmotionData(
            colorName: "Pink",
            emotion: "Joyful!",
            description: "Pink is the color of flowers and fun!",
            emoji: "🌸",
            uiColor: UIColor(red: 1.0, green: 0.41, blue: 0.71, alpha: 1),
            kidsDescription: "Pink like a pretty blossom! "
        ),
        ColorEmotionData(
            colorName: "Light Pink",
            emotion: "Gentle!",
            description: "Soft and cuddly, like a piglet.",
            emoji: "🐷",
            uiColor: UIColor(red: 1.0, green: 0.71, blue: 0.76, alpha: 1),
            kidsDescription: "Light pink like a cute piggy! "
        ),

        ColorEmotionData(
            colorName: "Orange",
            emotion: "Playful!",
            description: "Orange is happy and full of energy!",
            emoji: "🎃",
            uiColor: UIColor(red: 1.0, green: 0.55, blue: 0.0, alpha: 1),
            kidsDescription: "Orange like a glowing pumpkin! "
        ),
        ColorEmotionData(
            colorName: "Peach",
            emotion: "Warm!",
            description: "Soft and warm like a hug.",
            emoji: "🍑",
            uiColor: UIColor(red: 1.0, green: 0.85, blue: 0.73, alpha: 1),
            kidsDescription: "Peach like a fuzzy peach! "
        ),

        ColorEmotionData(
            colorName: "Yellow",
            emotion: "Happy!",
            description: "Yellow is the color of sunshine and smiles!",
            emoji: "🌻",
            uiColor: UIColor(red: 1.0, green: 0.92, blue: 0.0, alpha: 1),
            kidsDescription: "Yellow like a big sunflower! "
        ),
        ColorEmotionData(
            colorName: "Gold",
            emotion: "Shiny!",
            description: "Gold means you are a winner!",
            emoji: "🏆",
            uiColor: UIColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 1),
            kidsDescription: "Gold like a winner's trophy! "
        ),
        ColorEmotionData(
            colorName: "Cream",
            emotion: "Cozy!",
            description: "Cream is soft and gentle.",
            emoji: "🥛",
            uiColor: UIColor(red: 1.0, green: 0.99, blue: 0.82, alpha: 1),
            kidsDescription: "Cream like a glass of warm milk! "
        ),

        ColorEmotionData(
            colorName: "Green",
            emotion: "Fresh!",
            description: "Green is the color of trees and nature!",
            emoji: "🌿",
            uiColor: UIColor(red: 0.13, green: 0.55, blue: 0.13, alpha: 1),
            kidsDescription: "Green like fresh leaves! "
        ),
        ColorEmotionData(
            colorName: "Bright Green",
            emotion: "Lively!",
            description: "Bright and full of life, like a frog!",
            emoji: "🐸",
            uiColor: UIColor(red: 0.2, green: 0.8, blue: 0.2, alpha: 1),
            kidsDescription: "Bright green like a happy frog! "
        ),
        ColorEmotionData(
            colorName: "Mint",
            emotion: "Cool!",
            description: "Mint is fresh and breezy.",
            emoji: "🌱",
            uiColor: UIColor(red: 0.74, green: 0.99, blue: 0.79, alpha: 1),
            kidsDescription: "Mint like a tiny sprout! "
        ),
        ColorEmotionData(
            colorName: "Olive",
            emotion: "Earthy!",
            description: "Olive is calm and natural.",
            emoji: "🫒",
            uiColor: UIColor(red: 0.5, green: 0.5, blue: 0.0, alpha: 1),
            kidsDescription: "Olive green like a little olive! "
        ),

        ColorEmotionData(
            colorName: "Blue",
            emotion: "Calm!",
            description: "Blue is the color of the sky and ocean!",
            emoji: "🫐",
            uiColor: UIColor(red: 0.27, green: 0.51, blue: 0.71, alpha: 1),
            kidsDescription: "Blue like juicy blueberries! "
        ),
        ColorEmotionData(
            colorName: "Sky Blue",
            emotion: "Free!",
            description: "Light blue like the sky on a sunny day!",
            emoji: "☁️",
            uiColor: UIColor(red: 0.53, green: 0.81, blue: 0.92, alpha: 1),
            kidsDescription: "Sky blue like fluffy clouds! "
        ),
        ColorEmotionData(
            colorName: "Dark Blue",
            emotion: "Peaceful!",
            description: "Dark blue like the deep ocean.",
            emoji: "🐋",
            uiColor: UIColor(red: 0.0, green: 0.0, blue: 0.55, alpha: 1),
            kidsDescription: "Dark blue like a big whale! "
        ),
        ColorEmotionData(
            colorName: "Teal",
            emotion: "Unique!",
            description: "Teal is blue and green mixed together!",
            emoji: "🦚",
            uiColor: UIColor(red: 0.0, green: 0.5, blue: 0.5, alpha: 1),
            kidsDescription: "Teal like a peacock feather! "
        ),

        ColorEmotionData(
            colorName: "Purple",
            emotion: "Magical!",
            description: "Purple is the color of magic and royalty!",
            emoji: "🍇",
            uiColor: UIColor(red: 0.5, green: 0.0, blue: 0.5, alpha: 1),
            kidsDescription: "Purple like a bunch of grapes! "
        ),
        ColorEmotionData(
            colorName: "Lavender",
            emotion: "Dreamy!",
            description: "Lavender is soft and dreamy.",
            emoji: "🦋",
            uiColor: UIColor(red: 0.9, green: 0.9, blue: 0.98, alpha: 1),
            kidsDescription: "Lavender like a pretty butterfly! "
        ),
        ColorEmotionData(
            colorName: "Violet",
            emotion: "Curious!",
            description: "Violet is deep and wonderful.",
            emoji: "🔮",
            uiColor: UIColor(red: 0.56, green: 0.27, blue: 0.52, alpha: 1),
            kidsDescription: "Violet like a magic crystal ball! "
        ),

        ColorEmotionData(
            colorName: "Brown",
            emotion: "Cozy!",
            description: "Brown is warm and yummy!",
            emoji: "🍫",
            uiColor: UIColor(red: 0.55, green: 0.27, blue: 0.07, alpha: 1),
            kidsDescription: "Brown like yummy chocolate! "
        ),
        ColorEmotionData(
            colorName: "Grey",
            emotion: "Wise!",
            description: "Grey is calm and collected.",
            emoji: "🐘",
            uiColor: UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1),
            kidsDescription: "Grey like a big elephant! "
        ),
        ColorEmotionData(
            colorName: "White",
            emotion: "Pure!",
            description: "White is fresh like new snow!",
            emoji: "❄️",
            uiColor: UIColor.white,
            kidsDescription: "White like sparkling snow!"
        ),
        ColorEmotionData(
            colorName: "Black",
            emotion: "Bold!",
            description: "Black is strong and mysterious.",
            emoji: "🐼",
            uiColor: UIColor.black,
            kidsDescription: "Black like a cute panda! "
        )
    ]
    
    static func analyze(color: UIColor) -> ColorEmotionData {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0
        color.getHue(&h, saturation: &s, brightness: &b, alpha: nil)
        
        var closestMatch: ColorEmotionData? = nil
        var shortestDistance: CGFloat = CGFloat.greatestFiniteMagnitude
        
        for data in knownColors {
            var targetH: CGFloat = 0, targetS: CGFloat = 0, targetB: CGFloat = 0
            data.uiColor.getHue(&targetH, saturation: &targetS, brightness: &targetB, alpha: nil)
            
            let hueDiff = abs(h - targetH)
            let circularHueDiff = min(hueDiff, 1.0 - hueDiff)
            
            let distance: CGFloat
            if s < 0.15 || targetS < 0.15 {
                distance = abs(b - targetB) + (circularHueDiff * 0.5) + abs(s - targetS)
            } else {
                distance = (circularHueDiff * 5.0) + (abs(s - targetS) * 2.0) + (abs(b - targetB) * 0.1)
            }
            
            if distance < shortestDistance {
                shortestDistance = distance
                closestMatch = data
            }
        }
        
        return closestMatch ?? knownColors[0]
    }
}
