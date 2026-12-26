// UI 測試的場景：備份檔。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
//   backup  手機裡一趟，暫存資料夾另外放好一份備份檔（兩趟、一張照片）。
//           按「用備份檔換回來」直接讀那一份，不開系統的選檔畫面（BackupRows.swift 的 choose）
#if DEBUG
    import Foundation

    extension UITestScenes {
        private static let backupScene: String = "backup"

        /// 場景放好的那個備份檔。不是這個場景就是 nil
        static var backupURL: URL? {
            let args: [String] = ProcessInfo.processInfo.arguments
            guard let i = args.firstIndex(of: "-uitest-scene"), i + 1 < args.count, args[i + 1] == backupScene else {
                return nil
            }
            return backupFile
        }

        private static var backupFile: URL {
            return FileManager.default.temporaryDirectory.appendingPathComponent("uitest-backup.json")
        }

        static func sceneBackup(_ name: String) -> AppState? {
            guard name == backupScene else { return nil }
            // 上一條測試換過的話，留的那一份還在
            BackupIO.dropKept()
            // 檔裡兩個城市各一趟：放一邊的是首爾，現在這趟是東京
            var other: AppState = seoulPlan()
            shelveCurrent(&other)
            var trip: Trip = tokyoTripOf(20, 4)
            trip.name = "備份檔裡的那趟"
            let photo: String = "uitestbackup.jpg"
            trip.cover = photo
            other.trip = trip
            do {
                var data: Data = try backupHead(other, made: todayISO())
                let bytes: [UInt8] = [0xFF, 0xD8, 0xFF, 0xD9]
                data.append(backupPhotoPart(photo, Data(bytes), first: true))
                data.append(BACKUP_TAIL)
                try data.write(to: backupFile, options: .atomic)
            } catch {
                NSLog("%@", "[uitest-scene] 備份檔寫不進去：\(error)")
            }
            return tokyoPlan()
        }
    }
#endif
