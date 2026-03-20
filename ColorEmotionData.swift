import SwiftUI
import UIKit

struct ColorEmotionData: Identifiable, Equatable {
    let id = UUID()
    let colorName: String
    let emotion: String
    let description: String
    let emoji: String
    let uiColor: UIColor
    let kidsDescription: String
    
    static func == (lhs: ColorEmotionData, rhs: ColorEmotionData) -> Bool {
        return lhs.colorName == rhs.colorName && lhs.emotion == rhs.emotion
    }
}
