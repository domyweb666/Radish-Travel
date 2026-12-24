// 場景圖的座標（mobile/ 沒有對應的 TS）。資料在 Resources/scene-art.json，腳本產生的，不要手改：
// 改圖改 .uiux/13-介面重新規劃-2026-12-23/場景圖/ 的 scenes.py、其他國家/scenes_*.py，再跑同資料夾的 export_app.py。
// 這裡只把文字解成形狀，不碰 SwiftUI，Linux 也測得到；上色和畫在 app 的 Components/SceneArt.swift。
// 一張圖存成一個字串，用到才解：七百多張一次解完，開畫面會頓。
// 格式：色塊由下往上疊，用 ; 隔開，每塊是「顏色 畫法數字」。畫法 r 方、o 橢圓、g 圈（最後是粗細）、
// p 填滿的路徑、s 描粗線的路徑（先寫粗細）。路徑只有大寫 M L H V Q C Z，每個指令只帶一組數字。
import Foundation

/// 場景的顏色代號，跟 scenes.py 的 INK 同名。色碼在 app 的 SceneArt.swift
enum SceneInk: String, CaseIterable, Sendable {
    case sky, night, yellow, orange, brick, green, leaf, cream, brown, roof, pink, purple
}

/// 100×100 格子裡的一點
struct ScenePoint: Hashable, Sendable {
    let x: Double
    let y: Double
}

enum SceneStep: Hashable, Sendable {
    case move(ScenePoint)
    case line(ScenePoint)
    case quad(to: ScenePoint, control: ScenePoint)
    case curve(to: ScenePoint, control1: ScenePoint, control2: ScenePoint)
    case close
}

enum SceneShape: Hashable, Sendable {
    case rect(x: Double, y: Double, w: Double, h: Double)
    case oval(cx: Double, cy: Double, rx: Double, ry: Double)
    /// 圈，中間是空的
    case ring(cx: Double, cy: Double, rx: Double, ry: Double, width: Double)
    case fill([SceneStep])
    /// 粗線，兩頭和轉角都是圓的
    case stroke([SceneStep], width: Double)
}

/// 一塊色塊
struct ScenePiece: Hashable, Sendable {
    let ink: SceneInk
    let shape: SceneShape
}

struct SceneDrawing: Hashable, Sendable {
    /// 給讀螢幕軟體念的
    let label: String
    /// 由下往上疊
    let pieces: [ScenePiece]
}

/// 解不開就丟這個，不把畫到一半的圖交出去
struct SceneArtError: Error, CustomStringConvertible {
    let description: String
}

struct SceneBook: Sendable {
    /// 檔裡的樣子。scenes 一列三格：代號、說明、色塊
    private struct File: Codable {
        var inks: [String: String]
        var scenes: [[String]]
    }

    private struct Row: Sendable {
        let label: String
        let art: String
    }

    /// 圖的代號，照檔裡的順序
    let ids: [String]
    /// 顏色代號 → 六碼色碼。只給測試對 app 的顏色用
    let inks: [String: String]
    private let rows: [String: Row]

    static let empty: SceneBook = SceneBook(ids: [], inks: [:], rows: [:])
    /// 跟著 app 打包的那一份。讀不到當空的：圖是裝飾，沒有就退回種類圖示。有沒有包進去由單元測試擋
    static let bundled: SceneBook = sceneFile("scene-art").flatMap { (data: Data) -> SceneBook? in SceneBook(data) } ?? empty

    private init(ids: [String], inks: [String: String], rows: [String: Row]) {
        self.ids = ids
        self.inks = inks
        self.rows = rows
    }

    init?(_ data: Data) {
        guard let file = try? JSONDecoder().decode(File.self, from: data) else { return nil }
        var ids: [String] = []
        var rows: [String: Row] = [:]
        for cells in file.scenes {
            guard cells.count == 3 else { return nil }
            ids.append(cells[0])
            rows[cells[0]] = Row(label: cells[1], art: cells[2])
        }
        self.init(ids: ids, inks: file.inks, rows: rows)
    }

    /// 解一張圖。沒有這張是 nil，解不開丟錯
    func drawing(_ id: String) throws -> SceneDrawing? {
        guard let row = rows[id] else { return nil }
        return SceneDrawing(label: row.label, pieces: try scenePieces(row.art))
    }
}

/// 這張場景圖的形狀。沒有這張、解不開都是 nil
func sceneDrawing(_ id: String) -> SceneDrawing? {
    do {
        return try SceneBook.bundled.drawing(id)
    } catch {
        return nil
    }
}

/// 打包在 app 裡的 JSON
func sceneFile(_ name: String) -> Data? {
    #if SWIFT_PACKAGE
        let bundle: Bundle = Bundle.module
    #else
        let bundle: Bundle = Bundle.main
    #endif
    guard let url = bundle.url(forResource: name, withExtension: "json") else { return nil }
    return try? Data(contentsOf: url)
}

func scenePieces(_ art: String) throws -> [ScenePiece] {
    return try art.split(separator: ";").map { (part: Substring) throws -> ScenePiece in
        guard let gap = part.firstIndex(of: " ") else { throw SceneArtError(description: "沒有寫顏色：\(part)") }
        let name: String = String(part[..<gap])
        guard let ink = SceneInk(rawValue: name) else { throw SceneArtError(description: "不認得的顏色 \(name)") }
        var scan: SceneScanner = SceneScanner(String(part[part.index(after: gap)...]))
        return ScenePiece(ink: ink, shape: try scan.shape())
    }
}

/// 一塊色塊的文字，從左讀到右
private struct SceneScanner {
    private let bytes: [UInt8]
    private var i: Int = 0

    init(_ text: String) {
        bytes = Array(text.utf8)
    }

    private var atEnd: Bool {
        return i >= bytes.count
    }

    private func wrong(_ what: String) -> SceneArtError {
        return SceneArtError(description: "\(what)，第 \(i) 個字：\(String(decoding: bytes, as: UTF8.self))")
    }

    private mutating func letter() throws -> UInt8 {
        guard !atEnd else { throw wrong("少了指令") }
        let c: UInt8 = bytes[i]
        i += 1
        return c
    }

    /// 前面可以有空白、可以有負號，小數可有可無。匯出的數字最多兩位小數，用整數除才不會有誤差
    private mutating func number() throws -> Double {
        while !atEnd && bytes[i] == UInt8(ascii: " ") {
            i += 1
        }
        var minus: Bool = false
        if !atEnd && bytes[i] == UInt8(ascii: "-") {
            minus = true
            i += 1
        }
        var whole: Double = 0
        var scale: Double = 1
        var digits: Int = 0
        var dot: Bool = false
        while !atEnd {
            let c: UInt8 = bytes[i]
            if c == UInt8(ascii: ".") && !dot {
                dot = true
            } else if c >= UInt8(ascii: "0") && c <= UInt8(ascii: "9") {
                whole = whole * 10 + Double(c - UInt8(ascii: "0"))
                digits += 1
                if dot { scale *= 10 }
            } else {
                break
            }
            i += 1
        }
        guard digits > 0 else { throw wrong("這裡要是數字") }
        let value: Double = whole / scale
        return minus ? -value : value
    }

    private mutating func point() throws -> ScenePoint {
        let x: Double = try number()
        let y: Double = try number()
        return ScenePoint(x: x, y: y)
    }

    mutating func shape() throws -> SceneShape {
        let kind: UInt8 = try letter()
        let out: SceneShape
        switch kind {
        case UInt8(ascii: "r"):
            let at: ScenePoint = try point()
            let size: ScenePoint = try point()
            out = .rect(x: at.x, y: at.y, w: size.x, h: size.y)
        case UInt8(ascii: "o"):
            let at: ScenePoint = try point()
            let size: ScenePoint = try point()
            out = .oval(cx: at.x, cy: at.y, rx: size.x, ry: size.y)
        case UInt8(ascii: "g"):
            let at: ScenePoint = try point()
            let size: ScenePoint = try point()
            let width: Double = try number()
            out = .ring(cx: at.x, cy: at.y, rx: size.x, ry: size.y, width: width)
        case UInt8(ascii: "p"):
            out = .fill(try steps())
        case UInt8(ascii: "s"):
            let width: Double = try number()
            out = .stroke(try steps(), width: width)
        default:
            throw wrong("不認得的畫法")
        }
        guard atEnd else { throw wrong("後面多了東西") }
        return out
    }

    private mutating func steps() throws -> [SceneStep] {
        var out: [SceneStep] = []
        var here: ScenePoint = ScenePoint(x: 0, y: 0)
        var start: ScenePoint = here
        while !atEnd {
            let command: UInt8 = try letter()
            if out.isEmpty && command != UInt8(ascii: "M") { throw wrong("路徑要從 M 開始") }
            switch command {
            case UInt8(ascii: "M"):
                here = try point()
                start = here
                out.append(.move(here))
            case UInt8(ascii: "L"):
                here = try point()
                out.append(.line(here))
            case UInt8(ascii: "H"):
                here = ScenePoint(x: try number(), y: here.y)
                out.append(.line(here))
            case UInt8(ascii: "V"):
                here = ScenePoint(x: here.x, y: try number())
                out.append(.line(here))
            case UInt8(ascii: "Q"):
                let control: ScenePoint = try point()
                here = try point()
                out.append(.quad(to: here, control: control))
            case UInt8(ascii: "C"):
                let control1: ScenePoint = try point()
                let control2: ScenePoint = try point()
                here = try point()
                out.append(.curve(to: here, control1: control1, control2: control2))
            case UInt8(ascii: "Z"):
                here = start
                out.append(.close)
            default:
                throw wrong("不支援的路徑指令")
            }
        }
        guard out.count > 1 else { throw wrong("路徑是空的") }
        return out
    }
}
