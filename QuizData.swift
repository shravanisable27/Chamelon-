import Foundation

struct QuizItem {
    let emoji: String
    let name: String
}

struct QuizQuestion {
    let colorName: String
    let question: String
    let correct: QuizItem
    let wrongA: QuizItem
    let wrongB: QuizItem
}

final class QuizSessionTracker {
    @MainActor static let shared = QuizSessionTracker()
    private var usedIndices: [String: Set<Int>] = [:]

    private init() {}

    func nextIndex(for colorName: String, poolSize: Int) -> Int {
        var used = usedIndices[colorName] ?? []
        if used.count >= poolSize { used = [] }
        let remaining = Array(0..<poolSize).filter { !used.contains($0) }
        let chosen = remaining.randomElement() ?? 0
        used.insert(chosen)
        usedIndices[colorName] = used
        return chosen
    }

    func reset() {
        usedIndices = [:]
    }
}

struct QuizData {

    private static let wrongPool: [QuizItem] = [
        QuizItem(emoji: "🍎", name: "Red Apple"),
        QuizItem(emoji: "🧇", name: "Waffle"),
        QuizItem(emoji: "🫖", name: "Teapot"),
        QuizItem(emoji: "🪨", name: "Rock"),
        QuizItem(emoji: "🖤", name: "Black Heart"),
        QuizItem(emoji: "🤍", name: "White Heart"),
        QuizItem(emoji: "🟥", name: "Red Square"),         
        QuizItem(emoji: "🟦", name: "Blue Square"),
        QuizItem(emoji: "🟩", name: "Green Square"),
        QuizItem(emoji: "🟨", name: "Yellow Square"),
        QuizItem(emoji: "🟫", name: "Brown Square"),
        QuizItem(emoji: "🟧", name: "Orange Square"),
        QuizItem(emoji: "🟪", name: "Purple Square"),
    ]


    static let correctAnswers: [String: [QuizItem]] = [

        "Red": [
            QuizItem(emoji: "🍅", name: "Tomato"),
            QuizItem(emoji: "🚒", name: "Fire Truck"),
            QuizItem(emoji: "🌹", name: "Rose"),
            QuizItem(emoji: "🍓", name: "Strawberry"),
            QuizItem(emoji: "🎈", name: "Red Balloon"),
        ],
        "Dark Red": [
            QuizItem(emoji: "🍒", name: "Cherry"),
            QuizItem(emoji: "🍷", name: "Wine"),
        ],

        "Pink": [
            QuizItem(emoji: "🌸", name: "Blossom"),
            QuizItem(emoji: "🩰", name: "Ballet Shoe"),
            QuizItem(emoji: "🐷", name: "Pig"),
            QuizItem(emoji: "🍬", name: "Candy"),
            QuizItem(emoji: "🌷", name: "Tulip"),
        ],
        "Light Pink": [
            QuizItem(emoji: "🩷", name: "Pink Heart"),
            QuizItem(emoji: "🌺", name: "Hibiscus"),
            QuizItem(emoji: "🍡", name: "Mochi"),
        ],

        "Orange": [
            QuizItem(emoji: "🎃", name: "Pumpkin"),
            QuizItem(emoji: "🦊", name: "Fox"),
            QuizItem(emoji: "🍊", name: "Tangerine"),
            QuizItem(emoji: "🥕", name: "Carrot"),
            QuizItem(emoji: "🏀", name: "Basketball"),
        ],
        "Peach": [
            QuizItem(emoji: "🍑", name: "Peach"),
            QuizItem(emoji: "🌅", name: "Sunset"),
            QuizItem(emoji: "🧡", name: "Orange Heart"),
        ],


        "Yellow": [
            QuizItem(emoji: "☀️", name: "Sun"),
            QuizItem(emoji: "🌻", name: "Sunflower"),
            QuizItem(emoji: "🍋", name: "Lemon"),
            QuizItem(emoji: "🐝", name: "Bee"),
            QuizItem(emoji: "🌽", name: "Corn"),
            QuizItem(emoji: "🍌", name: "Banana"),
        ],
        "Gold": [
            QuizItem(emoji: "🏆", name: "Trophy"),
            QuizItem(emoji: "👑", name: "Crown"),
            QuizItem(emoji: "🥇", name: "Gold Medal"),
            QuizItem(emoji: "⭐️", name: "Star"),
        ],
        "Cream": [
            QuizItem(emoji: "🥛", name: "Milk"),
            QuizItem(emoji: "🧁", name: "Cupcake"),
            QuizItem(emoji: "🍦", name: "Vanilla Ice Cream"),
        ],


        "Green": [
            QuizItem(emoji: "🌿", name: "Leaf"),
            QuizItem(emoji: "🥦", name: "Broccoli"),
            QuizItem(emoji: "🌳", name: "Tree"),
            QuizItem(emoji: "🐢", name: "Turtle"),
            QuizItem(emoji: "🥒", name: "Cucumber"),
        ],
        "Bright Green": [
            QuizItem(emoji: "🐸", name: "Frog"),
            QuizItem(emoji: "🥝", name: "Kiwi"),
            QuizItem(emoji: "🦜", name: "Parrot"),
            QuizItem(emoji: "🍏", name: "Green Apple"),
        ],
        "Mint": [
            QuizItem(emoji: "🌱", name: "Sprout"),
            QuizItem(emoji: "🍵", name: "Green Tea"),
        ],
        "Olive": [
            QuizItem(emoji: "🫒", name: "Olive"),
            QuizItem(emoji: "🌾", name: "Wheat"),
            QuizItem(emoji: "🦎", name: "Lizard"),
        ],


        "Blue": [
            QuizItem(emoji: "🌊", name: "Wave"),
            QuizItem(emoji: "🐬", name: "Dolphin"),
            QuizItem(emoji: "💧", name: "Water Drop"),
            QuizItem(emoji: "🫐", name: "Blueberry"),
            QuizItem(emoji: "🧢", name: "Blue Cap"),
        ],
        "Sky Blue": [
            QuizItem(emoji: "☁️", name: "Cloud"),
            QuizItem(emoji: "🪁", name: "Kite"),
            QuizItem(emoji: "✈️", name: "Airplane"),
            QuizItem(emoji: "🐦", name: "Bird"),
        ],
        "Dark Blue": [
            QuizItem(emoji: "🐋", name: "Whale"),
            QuizItem(emoji: "🌙", name: "Night Sky"),
            QuizItem(emoji: "💙", name: "Blue Heart"),
        ],

        "Teal": [
            QuizItem(emoji: "🦚", name: "Peacock"),
            QuizItem(emoji: "🧊", name: "Ice Block"),
            QuizItem(emoji: "🩵", name: "Light Blue Heart"),
        ],

        "Purple": [
            QuizItem(emoji: "🍇", name: "Grapes"),
            QuizItem(emoji: "🔮", name: "Crystal Ball"),
            QuizItem(emoji: "🦄", name: "Unicorn"),
        ],
        "Lavender": [
            QuizItem(emoji: "🪻", name: "Lavender Flower"),
            QuizItem(emoji: "💜", name: "Purple Heart"),
            QuizItem(emoji: "🫆", name: "Soft Bead"),
        ],
        "Violet": [
            QuizItem(emoji: "🎆", name: "Firework"),
            QuizItem(emoji: "🟣", name: "Purple Circle"),
        ],

        "Brown": [
            QuizItem(emoji: "🍫", name: "Chocolate"),
            QuizItem(emoji: "🐻", name: "Bear"),
            QuizItem(emoji: "🧱", name: "Brick"),
            QuizItem(emoji: "🌰", name: "Chestnut"),
            QuizItem(emoji: "☕️", name: "Hot Cocoa"),
            QuizItem(emoji: "🪵", name: "Wood Log"),
        ],
        "Grey": [
            QuizItem(emoji: "🐘", name: "Elephant"),
            QuizItem(emoji: "🐺", name: "Wolf"),
            QuizItem(emoji: "🪨", name: "Rock"),
            QuizItem(emoji: "🌫️", name: "Fog"),
        ],
        "White": [
            QuizItem(emoji: "❄️", name: "Snowflake"),
            QuizItem(emoji: "🐑", name: "Sheep"),
            QuizItem(emoji: "🥛", name: "Milk Glass"),
            QuizItem(emoji: "🐇", name: "White Bunny"),
            QuizItem(emoji: "🕊️", name: "Dove"),
        ],
        "Black": [
            QuizItem(emoji: "🦇", name: "Bat"),
            QuizItem(emoji: "🌑", name: "New Moon"),
            QuizItem(emoji: "🐧", name: "Penguin"),
            QuizItem(emoji: "🖤", name: "Black Heart"),
        ],
    ]

    @MainActor static func question(for colorName: String) -> QuizQuestion? {
        guard let correctPool = correctAnswers[colorName], !correctPool.isEmpty else {
            return nil
        }

        let correctIndex = QuizSessionTracker.shared.nextIndex(for: colorName, poolSize: correctPool.count)
        let correct = correctPool[correctIndex]

        let allCorrectEmojis = Set(correctAnswers.values.flatMap { $0.map(\.emoji) })

        let wrongs = wrongPool
            .filter { item in
                !allCorrectEmojis.contains(item.emoji) && item.emoji != correct.emoji
            }
            .shuffled()

        guard wrongs.count >= 2 else { return nil }

        return QuizQuestion(
            colorName: colorName,
            question: "What else is \(colorName)?",
            correct: correct,
            wrongA: wrongs[0],
            wrongB: wrongs[1]
        )
    }
}
