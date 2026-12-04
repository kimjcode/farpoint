import FarpointCore
import Foundation

/// All user-facing text in one place, ready for localization (T9).
enum Strings {
    static func status(_ status: Presentation.Status) -> String {
        switch status {
        case let .nextBreak(minutes): "下次休息：還有 \(minutes) 分鐘"
        case .due: "該看看遠方了（點一下眼睛）"
        case .resting: "正在看遠方…"
        case let .paused(until): "已暫停，\(time.string(from: until)) 恢復"
        }
    }

    static let restNow = "立即休息"
    static let pause = "暫停"
    static let pauseOneHour = "1 小時"
    static let pauseUntilTomorrow = "到明天"
    static let resume = "恢復"
    static let iconStyle = "圖示樣式"
    static let quit = "結束 Farpoint"

    private static let time: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()
}
