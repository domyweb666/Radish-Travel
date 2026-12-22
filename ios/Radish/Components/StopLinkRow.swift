// 一站頁的「你貼的連結」那一列（it.link），點了用瀏覽器打開。
// 這趟裡的站才有，放在 StopHintRows 下面，自己一塊。沒貼連結的站什麼都不畫。
import SwiftUI

struct StopLinkRow: View {
    let it: Stop

    var body: some View {
        if let link = it.link, let host = bookHost(link) {
            DomySection {
                OutLinkRow("你貼的連結", link: link, host: host, identifier: "stop-link")
            }
        }
    }
}
