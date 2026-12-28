// 排順序那張的清單。用 UITableView 不用 SwiftUI 的 List：List 裡 moveDisabled 的列前面不能放東西，
// 時段標題又不能拖，結果往下拖一律彈回原位（2026-12-28，雲端 45 次中 45 次）。UITableView 沒有這個限制。
import SwiftUI
import UIKit

struct OrderList: UIViewRepresentable {
    let rows: [OrderRow]
    /// 能不能拖。不能拖的沒有把手，但別的站還是可以放到它前面
    let canMove: (OrderRow) -> Bool
    /// from、to 的算法跟 List 的 onMove 一樣（to 是拿走之前的位置）。放不下回 false，列會自己回原位
    let onMove: (Int, Int) -> Bool
    let content: (OrderRow) -> AnyView

    func makeCoordinator() -> OrderListCoordinator {
        return OrderListCoordinator(self)
    }

    func makeUIView(context: Context) -> UITableView {
        let table: UITableView = UITableView(frame: .zero, style: .plain)
        table.register(UITableViewCell.self, forCellReuseIdentifier: OrderListCoordinator.cellId)
        table.dataSource = context.coordinator
        table.delegate = context.coordinator
        table.backgroundColor = .clear
        table.separatorStyle = .none
        // 編輯模式常開，把手一直在
        table.isEditing = true
        return table
    }

    func updateUIView(_ table: UITableView, context: Context) {
        context.coordinator.update(self, table)
    }
}

@MainActor
final class OrderListCoordinator: NSObject, UITableViewDataSource, UITableViewDelegate {
    static let cellId: String = "order"
    private var list: OrderList
    /// 表格現在的樣子。拖完的那一刻比 list.rows 早一步
    private var shown: [OrderRow]

    init(_ list: OrderList) {
        self.list = list
        self.shown = list.rows
    }

    func update(_ next: OrderList, _ table: UITableView) {
        list = next
        if shown == next.rows {
            // 順序一樣，標題的字可能變了（「下午」變「下午・空著」）
            table.reconfigureRows(at: table.indexPathsForVisibleRows ?? [])
        } else {
            shown = next.rows
            table.reloadData()
        }
    }

    func tableView(_ table: UITableView, numberOfRowsInSection section: Int) -> Int {
        return shown.count
    }

    func tableView(_ table: UITableView, cellForRowAt at: IndexPath) -> UITableViewCell {
        let cell: UITableViewCell = table.dequeueReusableCell(withIdentifier: Self.cellId, for: at)
        let row: OrderRow = shown[at.row]
        let view: AnyView = list.content(row)
        let isHead: Bool = PARTS.contains { (part: Part) -> Bool in row == .head(part) }
        cell.selectionStyle = .none
        cell.contentConfiguration = UIHostingConfiguration {
            view
        }
        .margins(.all, 0)
        .minSize(height: 0)
        // 站的白底卡片畫在整格後面，連把手那一塊；標題沒有底。上下各縮 4，兩張中間隔 8
        var back: UIBackgroundConfiguration = UIBackgroundConfiguration.clear()
        if !isHead {
            back.backgroundColor = UIColor(C.surface)
            back.cornerRadius = T.Radius.md
            back.backgroundInsets = NSDirectionalEdgeInsets(
                top: T.Space.s1, leading: 0, bottom: T.Space.s1, trailing: 0)
        }
        cell.backgroundConfiguration = back
        return cell
    }

    func tableView(_ table: UITableView, canMoveRowAt at: IndexPath) -> Bool {
        return list.canMove(shown[at.row])
    }

    func tableView(_ table: UITableView, moveRowAt from: IndexPath, to: IndexPath) {
        let row: OrderRow = shown.remove(at: from.row)
        shown.insert(row, at: to.row)
        if from == to { return }
        // 等表格收完這一下，再讓畫面跟著更新
        DispatchQueue.main.async { [weak self, weak table] in
            guard let self, let table else { return }
            if self.list.onMove(from.row, to.row > from.row ? to.row + 1 : to.row) { return }
            self.shown = self.list.rows
            table.moveRow(at: to, to: from)
        }
    }

    /// 第一列是「上午」，沒有東西能放在它前面
    func tableView(
        _ table: UITableView, targetIndexPathForMoveFromRowAt from: IndexPath, toProposedIndexPath to: IndexPath
    ) -> IndexPath {
        return to.row == 0 ? IndexPath(row: 1, section: 0) : to
    }

    // 只有把手，左邊不要刪除的圓圈，也不縮排
    func tableView(_ table: UITableView, editingStyleForRowAt at: IndexPath) -> UITableViewCell.EditingStyle {
        return .none
    }

    func tableView(_ table: UITableView, shouldIndentWhileEditingRowAt at: IndexPath) -> Bool {
        return false
    }
}
