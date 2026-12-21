import AppKit
import Darwin
import UniformTypeIdentifiers

// MARK: - 全局常量

let pidPath = NSHomeDirectory() + "/.quit-smoking-timer/instance.pid"
let iconsDir = NSHomeDirectory() + "/.quit-smoking-timer/icons/"
let storeURL = URL(fileURLWithPath: NSHomeDirectory() + "/.quit-smoking-timer/items.json")
let defaultCategories = ["习惯养成", "生日", "纪念日", "倒数日", "其他"]

// 内置绘制图标的哨兵名（SF Symbols 没有禁烟符号，用代码画一个系统风格模板图标）
let kNoSmoking = "__builtin_no_smoking__"

// 每个类别的配套图标（SF Symbols + 内置图标），已验证 macOS 15 可用
let categoryIcons: [String: [String]] = [
    "习惯养成": [kNoSmoking, "flame.fill", "dumbbell.fill", "figure.walk", "drop.fill",
                "book.fill", "moon.stars.fill", "pill.fill", "leaf.fill", "checkmark.circle.fill",
                "bolt.fill", "bed.double.fill", "cup.and.saucer.fill", "fork.knife",
                "bicycle", "sun.max.fill", "snowflake", "umbrella.fill", "pawprint.fill",
                "trophy.fill", "medal.fill", "flag.fill", "target", "heart.fill"],
    "生日": ["birthday.cake.fill", "gift.fill", "party.popper.fill", "balloon.fill",
             "sparkles", "star.fill", "heart.fill", "trophy.fill", "gift.circle.fill",
             "heart.circle.fill", "star.circle.fill", "camera.fill", "photo", "calendar"],
    "纪念日": ["heart.fill", "heart.circle.fill", "ring.circle", "sparkles", "star.fill",
              "gift.fill", "figure.2.arms.open", "balloon.fill", "heart.circle.fill",
              "birthday.cake.fill", "camera.fill", "photo", "house.fill", "map.pin.fill"],
    "倒数日": ["calendar", "clock.fill", "alarm.fill", "timer", "hourglass",
              "flag.fill", "target", "bell.fill", "hourglass.circle.fill",
              "calendar.circle.fill", "chevron.right.circle.fill", "stopwatch.fill"],
    "其他": ["star.fill", "sparkles", "photo", "house.fill", "airplane", "car.fill",
             "graduationcap.fill", "music.note", "camera.fill", "gamecontroller.fill",
             "pawprint.fill", "cup.and.saucer.fill", "bed.double.fill", "book.fill"]
]

// 图标中文名（用于鼠标悬停提示）
let iconLabels: [String: String] = [
    kNoSmoking: "禁烟", "flame.fill": "火焰", "dumbbell.fill": "健身",
    "figure.walk": "步行", "drop.fill": "水滴", "book.fill": "读书",
    "moon.stars.fill": "睡眠", "pill.fill": "服药", "leaf.fill": "自然",
    "checkmark.circle.fill": "打卡", "bolt.fill": "能量", "bed.double.fill": "早起",
    "cup.and.saucer.fill": "喝茶", "fork.knife": "饮食", "bicycle": "骑行",
    "sun.max.fill": "晴天", "snowflake": "寒冷", "umbrella.fill": "雨伞",
    "pawprint.fill": "宠物", "trophy.fill": "奖杯", "medal.fill": "奖牌",
    "flag.fill": "旗帜", "target": "目标", "heart.fill": "爱心",
    "birthday.cake.fill": "生日蛋糕", "gift.fill": "礼物", "party.popper.fill": "礼花",
    "balloon.fill": "气球", "sparkles": "闪光", "star.fill": "星星",
    "gift.circle.fill": "礼物圈", "heart.circle.fill": "爱心圈", "star.circle.fill": "星星圈",
    "ring.circle": "戒指", "figure.2.arms.open": "拥抱", "map.pin.fill": "地点",
    "calendar": "日历", "clock.fill": "时钟", "alarm.fill": "闹钟", "timer": "计时器",
    "hourglass": "沙漏", "bell.fill": "铃铛", "hourglass.circle.fill": "沙漏圈",
    "calendar.circle.fill": "日历圈", "chevron.right.circle.fill": "前进", "stopwatch.fill": "秒表",
    "photo": "照片", "house.fill": "房子", "airplane": "飞机", "car.fill": "汽车",
    "graduationcap.fill": "毕业", "music.note": "音乐", "camera.fill": "相机",
    "gamecontroller.fill": "游戏"
]

func iconLabel(_ name: String) -> String { iconLabels[name] ?? name }

// 代码绘制禁烟图标：禁止圆环 + 斜杠 + 香烟，系统模板风格
func builtinNoSmokingImage(template: Bool) -> NSImage {
    // 按 30pt 原始比例整体缩放到 18pt（与菜单栏系统图标/文字高度一致）
    let s: CGFloat = 18
    let k = s / 30
    func p(_ v: CGFloat) -> CGFloat { v * k }
    let img = NSImage(size: NSSize(width: s, height: s))
    img.lockFocus()
    let c = NSColor.black
    c.setStroke(); c.setFill()
    // 禁止外环
    let ring = NSBezierPath(ovalIn: NSRect(x: p(2.5), y: p(2.5), width: p(25), height: p(25)))
    ring.lineWidth = p(2.4)
    ring.stroke()
    // 斜杠（左下 → 右上）
    let slash = NSBezierPath()
    slash.move(to: NSPoint(x: p(6.5), y: p(6.5)))
    slash.line(to: NSPoint(x: p(23.5), y: p(23.5)))
    slash.lineWidth = p(2.8)
    slash.lineCapStyle = .round
    slash.stroke()
    // 中间香烟（烟身 + 滤嘴），斜杠会盖在其上，形成禁烟标志
    let body = NSBezierPath(roundedRect: NSRect(x: p(11), y: p(13.4), width: p(9), height: p(3.2)),
                            xRadius: p(0.8), yRadius: p(0.8))
    body.fill()
    let filter = NSBezierPath(roundedRect: NSRect(x: p(19.5), y: p(13.4), width: p(3.5), height: p(3.2)),
                              xRadius: p(0.6), yRadius: p(0.6))
    filter.fill()
    img.unlockFocus()
    img.isTemplate = template
    return img
}

// 按图标名取图（内置或系统符号）
func iconImage(_ name: String, template: Bool) -> NSImage? {
    if name == kNoSmoking { return builtinNoSmokingImage(template: template) }
    let img = NSImage(systemSymbolName: name, accessibilityDescription: nil)
    if template { img?.isTemplate = true }
    return img
}

func pad(_ n: Int) -> String { String(format: "%02d", n) }

// MARK: - 单实例

func isAnotherInstanceRunning() -> Bool {
    guard let s = try? String(contentsOfFile: pidPath, encoding: .utf8),
          let pid = Int32(s.trimmingCharacters(in: .whitespacesAndNewlines)),
          pid > 0 else { return false }
    return kill(pid, 0) == 0
}
func writePidFile() { try? "\(getpid())".write(toFile: pidPath, atomically: true, encoding: .utf8) }
func removePidFile() { try? FileManager.default.removeItem(atPath: pidPath) }
if isAnotherInstanceRunning() { exit(0) }
writePidFile()

// MARK: - 数据模型

enum TrackMode: String, Codable { case elapsed, countdown }
enum IconKind: String, Codable { case symbol, emoji, image }
enum CalendarType: String, Codable { case solar, lunar }
enum RepeatCycle: String, Codable { case none, yearly, monthly, weekly, daily }
// 提醒方式：签到提醒（需点"未完成"才断签）/ 仅提醒（只弹提示）
enum RemindType: String, Codable { case checkIn, notice }

// 默认签到时间 09:00，存于 Swift 2001 基准日
func defaultCheckInTime() -> Date {
    var c = DateComponents(); c.year = 2001; c.month = 1; c.day = 1; c.hour = 9; c.minute = 0; c.second = 0
    return Calendar(identifier: .gregorian).date(from: c) ?? Date(timeIntervalSinceReferenceDate: 9 * 3600)
}

struct TrackItem: Codable, Identifiable {
    var id: UUID
    var title: String
    var icon: String
    var iconKind: IconKind
    var category: String
    var date: Date
    var mode: TrackMode
    var showClock: Bool
    var calendarType: CalendarType
    var repeatCycle: RepeatCycle
    var showTitle: Bool
    var notes: String
    var checkInEnabled: Bool     // 复用为"是否提醒"
    var checkInTime: Date        // 提醒时间，只取时分，存于 2001-01-01 基准日
    var lastCheckIn: Date?       // 最近一次签到时间点
    var remindType: RemindType   // 签到提醒 / 仅提醒
    var habitResetDate: Date?    // 最近一次"未完成"日期，习惯养成据此从 1 重新计数

    init(id: UUID = UUID(), title: String, icon: String, iconKind: IconKind,
         category: String, date: Date, mode: TrackMode, showClock: Bool,
         calendarType: CalendarType = .solar, repeatCycle: RepeatCycle = .none,
         showTitle: Bool = false, notes: String = "",
         checkInEnabled: Bool = false, checkInTime: Date? = nil, lastCheckIn: Date? = nil,
         remindType: RemindType = .checkIn, habitResetDate: Date? = nil) {
        self.id = id; self.title = title; self.icon = icon; self.iconKind = iconKind
        self.category = category; self.date = date; self.mode = mode; self.showClock = showClock
        self.calendarType = calendarType; self.repeatCycle = repeatCycle
        self.showTitle = showTitle; self.notes = notes
        self.checkInEnabled = checkInEnabled
        self.checkInTime = checkInTime ?? defaultCheckInTime()
        self.lastCheckIn = lastCheckIn
        self.remindType = remindType
        self.habitResetDate = habitResetDate
    }

    enum CodingKeys: String, CodingKey {
        case id, title, icon, iconKind, category, date, mode, showClock, emoji, calendarType, repeatCycle, showTitle, notes,
             checkInEnabled, checkInTime, lastCheckIn, remindType, habitResetDate
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        category = try c.decode(String.self, forKey: .category)
        date = try c.decode(Date.self, forKey: .date)
        mode = try c.decode(TrackMode.self, forKey: .mode)
        showClock = try c.decode(Bool.self, forKey: .showClock)
        calendarType = try c.decodeIfPresent(CalendarType.self, forKey: .calendarType) ?? .solar
        repeatCycle = try c.decodeIfPresent(RepeatCycle.self, forKey: .repeatCycle) ?? .none
        showTitle = try c.decodeIfPresent(Bool.self, forKey: .showTitle) ?? false
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        checkInEnabled = try c.decodeIfPresent(Bool.self, forKey: .checkInEnabled) ?? false
        checkInTime = try c.decodeIfPresent(Date.self, forKey: .checkInTime) ?? defaultCheckInTime()
        lastCheckIn = try c.decodeIfPresent(Date.self, forKey: .lastCheckIn)
        remindType = try c.decodeIfPresent(RemindType.self, forKey: .remindType) ?? .checkIn
        habitResetDate = try c.decodeIfPresent(Date.self, forKey: .habitResetDate)
        if let k = try c.decodeIfPresent(IconKind.self, forKey: .iconKind),
           let ic = try c.decodeIfPresent(String.self, forKey: .icon) {
            iconKind = k; icon = ic
        } else if let old = try c.decodeIfPresent(String.self, forKey: .emoji) {
            iconKind = .emoji; icon = old
        } else {
            iconKind = .symbol; icon = "star.fill"
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(icon, forKey: .icon)
        try c.encode(iconKind, forKey: .iconKind)
        try c.encode(category, forKey: .category)
        try c.encode(date, forKey: .date)
        try c.encode(mode, forKey: .mode)
        try c.encode(showClock, forKey: .showClock)
        try c.encode(calendarType, forKey: .calendarType)
        try c.encode(repeatCycle, forKey: .repeatCycle)
        try c.encode(showTitle, forKey: .showTitle)
        try c.encode(notes, forKey: .notes)
        try c.encode(checkInEnabled, forKey: .checkInEnabled)
        try c.encode(checkInTime, forKey: .checkInTime)
        if let li = lastCheckIn { try c.encode(li, forKey: .lastCheckIn) }
        try c.encode(remindType, forKey: .remindType)
        if let hr = habitResetDate { try c.encode(hr, forKey: .habitResetDate) }
    }
}

// MARK: - 周期计算

let tzShanghai = TimeZone(secondsFromGMT: 8 * 3600)!

struct DateCalc {
    var solarCal: Calendar = {
        var c = Calendar(identifier: .gregorian); c.timeZone = tzShanghai; return c
    }()
    var chineseCal: Calendar = {
        var c = Calendar(identifier: .chinese); c.timeZone = tzShanghai; return c
    }()

    // 下一次发生日（严格 > now）；cycle=none 直接返回基准日
    func next(base: Date, calType: CalendarType, cycle: RepeatCycle, after now: Date) -> Date? {
        switch cycle {
        case .none:
            return base > now ? base : nil
        case .daily:
            var d = solarCal.startOfDay(for: base)
            if d <= now { d = solarCal.startOfDay(for: now) }
            while d <= now { guard let nd = solarCal.date(byAdding: .day, value: 1, to: d) else { return nil }; d = nd }
            return d
        case .weekly:
            var d = solarCal.startOfDay(for: base)
            while d <= now { guard let nd = solarCal.date(byAdding: .day, value: 7, to: d) else { return nil }; d = nd }
            return d
        case .monthly:
            let day = solarCal.component(.day, from: base)
            var y = solarCal.component(.year, from: now)
            var m = solarCal.component(.month, from: now)
            for _ in 0..<4 {
                if let d = makeSolar(year: y, month: m, day: day), d > now { return d }
                m += 1; if m > 12 { m = 1; y += 1 }
            }
            return nil
        case .yearly:
            if calType == .solar {
                let month = solarCal.component(.month, from: base)
                let day = solarCal.component(.day, from: base)
                var y = solarCal.component(.year, from: now)
                for _ in 0..<4 {
                    if let d = makeSolar(year: y, month: month, day: day), d > now { return d }
                    y += 1
                }
            } else {
                let lc = chineseCal.dateComponents([.month, .day], from: base)
                let lm = lc.month!, ld = lc.day!
                var y = chineseCal.component(.year, from: now)
                for _ in 0..<5 {
                    if let d = makeLunar(year: y, month: lm, day: ld), d > now { return d }
                    y += 1
                }
            }
            return nil
        }
    }

    // 最后一次发生日（<= now），用于"已过N天"
    func last(base: Date, calType: CalendarType, cycle: RepeatCycle, before now: Date) -> Date? {
        switch cycle {
        case .none:
            return base <= now ? base : nil
        case .daily:
            return solarCal.startOfDay(for: now)
        case .weekly:
            let wd = solarCal.component(.weekday, from: base)
            let todayStart = solarCal.startOfDay(for: now)
            return solarCal.date(byAdding: .day, value: -((7 + (solarCal.component(.weekday, from: now) - wd + 7) % 7) % 7), to: todayStart) ?? todayStart
        case .monthly:
            let day = solarCal.component(.day, from: base)
            var y = solarCal.component(.year, from: now)
            var m = solarCal.component(.month, from: now)
            for _ in 0..<4 {
                if let d = makeSolar(year: y, month: m, day: day), d <= now { return d }
                m -= 1; if m < 1 { m = 12; y -= 1 }
            }
            return nil
        case .yearly:
            if calType == .solar {
                let month = solarCal.component(.month, from: base)
                let day = solarCal.component(.day, from: base)
                var y = solarCal.component(.year, from: now)
                for _ in 0..<4 {
                    if let d = makeSolar(year: y, month: month, day: day), d <= now { return d }
                    y -= 1
                }
            } else {
                let lc = chineseCal.dateComponents([.month, .day], from: base)
                let lm = lc.month!, ld = lc.day!
                var y = chineseCal.component(.year, from: now)
                for _ in 0..<5 {
                    if let d = makeLunar(year: y, month: lm, day: ld), d <= now { return d }
                    y -= 1
                }
            }
            return nil
        }
    }

    func makeSolar(year: Int, month: Int, day: Int) -> Date? {
        var dc = DateComponents(); dc.year = year; dc.month = month; dc.day = day
        return solarCal.date(from: dc)
    }

    func makeLunar(year: Int, month: Int, day: Int) -> Date? {
        var dc = DateComponents(); dc.year = year; dc.month = month; dc.day = day
        guard let d = chineseCal.date(from: dc) else {
            // 闰月不存在时，退回普通月
            if month < 0 {
                var d2 = DateComponents(); d2.year = year; d2.month = -month; d2.day = day
                return chineseCal.date(from: d2)
            }
            return nil
        }
        return d
    }

    // 农历日期文字（如 七月初七）
    func lunarText(_ date: Date) -> String {
        let c = chineseCal.dateComponents([.month, .day], from: date)
        let m = c.month!, d = c.day!
        let isLeap = m < 0
        let absM = abs(m)
        let cnNums = ["零","一","二","三","四","五","六","七","八","九","十"]
        func cn(_ n: Int) -> String {
            if n <= 10 { return cnNums[n] }
            if n < 20 { return "十" + cnNums[n - 10] }
            return cnNums[n / 10] + "十" + (n % 10 == 0 ? "" : cnNums[n % 10])
        }
        return "\(isLeap ? "闰" : "")\(cn(absM))月\(cn(d))日"
    }

    func solarText(_ date: Date) -> String {
        let c = solarCal.dateComponents([.year, .month, .day], from: date)
        return "\(c.year!)年\(c.month!)月\(c.day!)日"
    }

    // 短农历（日历格子用）：初一~初十、十一~二十、廿一~三十；初一显示月份
    func shortLunar(_ date: Date) -> String {
        let c = chineseCal.dateComponents([.month, .day], from: date)
        let m = abs(c.month!), d = c.day!
        let nums = ["零","一","二","三","四","五","六","七","八","九","十"]
        func cn(_ n: Int) -> String {
            if n <= 10 { return nums[n] }
            if n < 20 { return "十" + (n == 10 ? "" : nums[n - 10]) }
            if n == 20 { return "二十" }
            return "廿" + nums[n - 20]
        }
        if d == 1 { return (c.month! < 0 ? "闰" : "") + cn(m) + "月" }
        return d <= 10 ? "初" + nums[d] : cn(d)
    }

    // 中文数字转整数（支持 零~九、十、十一、二十、廿三、三十 及阿拉伯数字）
    func numberFromCN(_ s0: String) -> Int? {
        let s = s0.trimmingCharacters(in: .whitespaces)
        if s.isEmpty { return nil }
        if let n = Int(s) { return n }
        // 农历月份别名：正月=1、冬月=11、腊月=12
        if s == "正" || s == "正月" { return 1 }
        if s == "冬" || s == "冬月" { return 11 }
        if s == "腊" || s == "腊月" || s == "臘" { return 12 }
        let map: [Character: Int] = ["零":0, "〇":0, "一":1, "二":2, "两":2, "三":3, "四":4,
                                     "五":5, "六":6, "七":7, "八":8, "九":9]
        let chars = Array(s)
        if chars.count == 1 {
            if chars[0] == "十" { return 10 }
            if chars[0] == "廿" { return 20 }
            if chars[0] == "卅" { return 30 }
            return map[chars[0]]
        }
        if chars[0] == "廿" { return 20 + (map.get(chars[1]) ?? 0) }
        if chars[0] == "卅" { return 30 + (map.get(chars[1]) ?? 0) }
        if let tIdx = chars.firstIndex(of: "十") {
            let before = Array(chars[..<tIdx])
            let after = Array(chars[chars.index(after: tIdx)...])
            let tens = before.isEmpty ? 1 : (map.get(before.last!) ?? 1)
            let ones = after.isEmpty ? 0 : (map.get(after.last!) ?? 0)
            return tens * 10 + ones
        }
        return nil
    }

    // 解析农历文字："七月初七"、"2027年八月初八"、"闰六月初一"
    // 返回 (公历年(可选), 农历月[闰月为负], 农历日)
    func parseLunar(_ raw: String) -> (year: Int?, month: Int, day: Int)? {
        var s = raw.trimmingCharacters(in: .whitespaces)
        guard !s.isEmpty else { return nil }
        var year: Int? = nil
        if let yr = s.range(of: "年") {
            year = numberFromCN(String(s[..<yr.lowerBound]))
            s = String(s[yr.upperBound...])
        }
        // 系统农历 Calendar 不支持闰月读写，闰月按普通月处理
        s = s.replacingOccurrences(of: "闰", with: "").replacingOccurrences(of: "閏", with: "")
        var month = 0
        if let mr = s.range(of: "月") {
            month = numberFromCN(String(s[..<mr.lowerBound])) ?? 0
            s = String(s[mr.upperBound...])
        }
        let dStr = s.replacingOccurrences(of: "初", with: "")
                     .replacingOccurrences(of: "日", with: "")
                     .trimmingCharacters(in: .whitespaces)
        let day = numberFromCN(dStr) ?? 0
        guard month >= 1, month <= 12, day >= 1, day <= 30 else { return nil }
        return (year, month, day)
    }

    // 公历年 -> 农历纪元年（取该年6月为代表，必落在同一农历年内）
    func lunarEpochYear(solarYear: Int) -> Int {
        if let d = makeSolar(year: solarYear, month: 6, day: 15) {
            return chineseCal.component(.year, from: d)
        }
        return chineseCal.component(.year, from: Date())
    }

    // 农历文字 -> 公历 Date（年份省略则用当前农历年）
    func solarDate(fromLunarText raw: String) -> Date? {
        guard let (y, m, d) = parseLunar(raw) else { return nil }
        let epoch = y.map { lunarEpochYear(solarYear: $0) }
            ?? chineseCal.component(.year, from: Date())
        return makeLunar(year: epoch, month: m, day: d)
    }
}

extension Dictionary {
    func get(_ key: Key) -> Value? { self[key] }
}

let dateCalc = DateCalc()

extension TrackItem {
    struct Parts { var days: Int; var h: Int; var m: Int; var s: Int; var future: Bool; var target: Date }

    func parts(now: Date = Date()) -> Parts {
        // 习惯养成点过"未完成"：以重置日为起点，当天算第 1 天
        var effectiveBase = date
        var resetOffset = 0
        if category == "习惯养成", let reset = habitResetDate {
            effectiveBase = reset
            resetOffset = 1
        }
        // 按周期算出用于计时的目标日
        var target: Date = effectiveBase
        var future = false
        if mode == .countdown {
            if let n = dateCalc.next(base: date, calType: calendarType, cycle: repeatCycle, after: now) {
                target = n; future = true
            } else if repeatCycle == .none {
                target = date; future = false   // 已过期的一次性事件，显示"已过"
            } else {
                target = date; future = false
            }
        } else {
            if let l = dateCalc.last(base: date, calType: calendarType, cycle: repeatCycle, before: now) {
                target = l; future = false
            } else {
                target = date; future = date > now
            }
        }
        let t = target.timeIntervalSince(now)
        let total = max(0, Int(abs(t)))
        return Parts(days: total / 86400 + resetOffset, h: (total % 86400) / 3600,
                     m: (total % 3600) / 60, s: total % 60, future: future, target: target)
    }

    func prefix(_ p: Parts) -> String { p.future ? "还有 " : "已过 " }

    func dayCount(_ p: Parts) -> Int {
        if p.future && (p.h > 0 || p.m > 0 || p.s > 0) { return p.days + 1 }
        return p.days
    }

    func fullText(now: Date = Date()) -> String {
        let p = parts(now: now)
        let head = prefix(p)
        if showClock { return "\(head)\(p.days)天 \(pad(p.h)):\(pad(p.m)):\(pad(p.s))" }
        return "\(head)\(dayCount(p))天"
    }

    func barText(now: Date = Date()) -> String {
        let p = parts(now: now)
        let head: String
        if mode == .countdown { head = prefix(p).trimmingCharacters(in: .whitespaces) }
        else { head = "" }
        let body: String
        if showClock { body = "\(p.days)天 \(pad(p.h)):\(pad(p.m)):\(pad(p.s))" }
        else { body = "\(dayCount(p))天" }
        let time = head.isEmpty ? body : head + body
        return showTitle ? "\(title) \(time)" : time
    }

    // 目标日期的可读描述
    func targetDesc(now: Date = Date()) -> String {
        let p = parts(now: now)
        let cal = calendarType == .lunar
            ? dateCalc.lunarText(p.target)
            : dateCalc.solarText(p.target)
        return "\(cal) · \(repeatLabel)"
    }

    var repeatLabel: String {
        switch repeatCycle {
        case .none: return "不重复"
        case .yearly: return "每年"
        case .monthly: return "每月"
        case .weekly: return "每周"
        case .daily: return "每天"
        }
    }

    func image(template: Bool) -> NSImage? {
        switch iconKind {
        case .symbol: return iconImage(icon, template: template)
        case .image:
            guard let src = NSImage(contentsOfFile: iconsDir + icon) else { return nil }
            // 统一缩放到菜单栏系统图标尺寸，保证比例协调；保留原色不设 template
            let side: CGFloat = 18
            let fitted = NSImage(size: NSSize(width: side, height: side))
            fitted.lockFocus()
            src.draw(in: NSRect(x: 0, y: 0, width: side, height: side),
                     from: NSRect(origin: .zero, size: src.size),
                     operation: .sourceOver, fraction: 1.0)
            fitted.unlockFocus()
            return fitted
        case .emoji: return nil
        }
    }

    var emojiPrefix: String { iconKind == .emoji ? icon + " " : "" }
}

struct Settings: Codable {
    var autoRotate: Bool
    var rotateInterval: Int
    init(autoRotate: Bool = false, rotateInterval: Int = 5) {
        self.autoRotate = autoRotate; self.rotateInterval = rotateInterval
    }
}

// MARK: - 存储

class Store {
    static let shared = Store()
    var items: [TrackItem] = []
    var mainID: UUID?
    var settings = Settings()

    init() { load() }

    struct Box: Codable { var items: [TrackItem]; var mainID: UUID?; var settings: Settings? }

    func load() {
        if let data = try? Data(contentsOf: storeURL),
           let box = try? JSONDecoder().decode(Box.self, from: data) {
            items = box.items; mainID = box.mainID
            if let s = box.settings { settings = s }
        }
        if items.isEmpty {
            let quit = TrackItem(title: "戒烟", icon: "🚭", iconKind: .emoji,
                                 category: "习惯养成", date: defaultQuitDate(),
                                 mode: .elapsed, showClock: false)
            items = [quit]; mainID = quit.id; save()
        }
        if mainID == nil || !items.contains(where: { $0.id == mainID }) { mainID = items.first?.id }
    }

    func defaultQuitDate() -> Date {
        var dc = DateComponents(); dc.year = 2026; dc.month = 11; dc.day = 8
        return dateCalc.solarCal.date(from: dc) ?? Date()
    }

    func save() {
        let box = Box(items: items, mainID: mainID, settings: settings)
        guard let data = try? JSONEncoder().encode(box) else { return }
        try? data.write(to: storeURL)
    }

    var mainItem: TrackItem? { items.first { $0.id == mainID } ?? items.first }
}

// MARK: - AppDelegate

class AppDelegate: NSObject, NSApplicationDelegate {
    var bar: StatusBarController!
    var manageWC: ManageWindowController?
    var aboutWC: AboutWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        bar = StatusBarController()
        if CommandLine.arguments.contains("--manage") { openManage() }
    }

    func openManage() {
        if manageWC == nil { manageWC = ManageWindowController() }
        NSApp.activate(ignoringOtherApps: true)
        manageWC?.showWindow(nil)
        manageWC?.reloadAll()
    }

    func openAbout() {
        if aboutWC == nil { aboutWC = AboutWindowController() }
        NSApp.activate(ignoringOtherApps: true)
        aboutWC?.showWindow(nil)
    }
}

// MARK: - 关于窗口

final class AboutWindowController: NSWindowController {
    convenience init() {
        let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 440, height: 400),
                           styleMask: [.titled, .closable, .miniaturizable],
                           backing: .buffered, defer: false)
        win.title = "关于 别忘了"
        win.center()
        win.isRestorable = false
        self.init(window: win)
        buildUI()
    }

    private func makeLabel(_ text: String, _ frame: NSRect, _ size: CGFloat = 12,
                           _ weight: NSFont.Weight = .regular,
                           _ color: NSColor = .labelColor,
                           align: NSTextAlignment = .left) -> NSTextField {
        let l = NSTextField(labelWithString: text)
        l.frame = frame
        l.font = NSFont.systemFont(ofSize: size, weight: weight)
        l.textColor = color
        l.alignment = align
        l.lineBreakMode = .byWordWrapping
        return l
    }

    private func buildUI() {
        guard let root = window?.contentView else { return }

        // 应用图标
        let icon = NSImageView(frame: NSRect(x: 198, y: 310, width: 44, height: 44))
        icon.image = NSImage(systemSymbolName: "bell.badge.fill", accessibilityDescription: "别忘了")
        icon.contentTintColor = .controlAccentColor
        root.addSubview(icon)

        root.addSubview(makeLabel("别忘了", NSRect(x: 0, y: 280, width: 440, height: 32),
                                  24, .semibold, .labelColor, align: .center))
        root.addSubview(makeLabel("菜单栏里的事件倒计时 / 正计时小助手", NSRect(x: 0, y: 258, width: 440, height: 20),
                                  11, .regular, .secondaryLabelColor, align: .center))

        let line = NSBox(frame: NSRect(x: 40, y: 246, width: 360, height: 1))
        line.boxType = .separator
        root.addSubview(line)

        // 信息行
        let rightAlign: NSTextAlignment = .right
        root.addSubview(makeLabel("版本", NSRect(x: 90, y: 214, width: 80, height: 20), 12, .medium, .secondaryLabelColor, align: rightAlign))
        root.addSubview(makeLabel("1.0.0（2026.12.15）", NSRect(x: 180, y: 214, width: 200, height: 20)))
        root.addSubview(makeLabel("作者", NSRect(x: 90, y: 188, width: 80, height: 20), 12, .medium, .secondaryLabelColor, align: rightAlign))
        root.addSubview(makeLabel("大白菜（才哥）", NSRect(x: 180, y: 188, width: 200, height: 20), 13, .semibold))
        root.addSubview(makeLabel("QQ", NSRect(x: 90, y: 162, width: 80, height: 20), 12, .medium, .secondaryLabelColor, align: rightAlign))
        root.addSubview(makeLabel("810106817", NSRect(x: 180, y: 162, width: 200, height: 20), 13, .semibold))

        let desc = makeLabel("一款 macOS 菜单栏小工具，帮你记录戒烟时长、生日、纪念日与习惯养成的每分每秒。\n支持农历 / 阳历、每年 / 每月 / 每周 / 每天重复、自定义图标与自动轮换。\n所有数据仅保存在本机，不联网、不上传。",
                             NSRect(x: 40, y: 88, width: 360, height: 56),
                             11, .regular, .secondaryLabelColor, align: .center)
        desc.maximumNumberOfLines = 0
        root.addSubview(desc)

        root.addSubview(makeLabel("© 2026 大白菜（才哥） · 保留所有权利", NSRect(x: 0, y: 64, width: 440, height: 16),
                                  10, .regular, .tertiaryLabelColor, align: .center))

        let ok = NSButton(title: "好", target: self, action: #selector(closeWindow))
        ok.frame = NSRect(x: 180, y: 24, width: 80, height: 28)
        ok.bezelStyle = .rounded
        ok.keyEquivalent = "\r"
        root.addSubview(ok)
    }

    @objc private func closeWindow() { window?.close() }
}

// MARK: - 菜单栏

// MARK: - 签到 & 临近提醒

enum NoticeKind { case checkIn, notice, dayAlert }

extension TrackItem {
    // 即将到来的目标日（日历天起点，含今天）
    func upcomingTargetDay(_ now: Date = Date()) -> Date? {
        let cal = dateCalc.solarCal
        let today = cal.startOfDay(for: now)
        switch repeatCycle {
        case .none:
            return cal.startOfDay(for: date)
        case .daily:
            return today
        case .weekly:
            let wd = cal.component(.weekday, from: date)
            let todayWd = cal.component(.weekday, from: now)
            return cal.date(byAdding: .day, value: (7 + wd - todayWd) % 7, to: today)
        case .monthly:
            let day = min(cal.component(.day, from: date), 28)
            var y = cal.component(.year, from: now), m = cal.component(.month, from: now)
            for _ in 0..<3 {
                if let d = dateCalc.makeSolar(year: y, month: m, day: day), cal.startOfDay(for: d) >= today {
                    return cal.startOfDay(for: d)
                }
                m += 1; if m > 12 { m = 1; y += 1 }
            }
            return nil
        case .yearly:
            if calendarType == .lunar {
                let lc = dateCalc.chineseCal.dateComponents([.month, .day], from: date)
                let y = dateCalc.chineseCal.component(.year, from: now)
                for k in 0..<3 {
                    if let d = dateCalc.makeLunar(year: y + k, month: lc.month!, day: lc.day!),
                       cal.startOfDay(for: d) >= today { return cal.startOfDay(for: d) }
                }
            } else {
                let month = cal.component(.month, from: date), day = cal.component(.day, from: date)
                let y = cal.component(.year, from: now)
                for k in 0..<3 {
                    if let d = dateCalc.makeSolar(year: y + k, month: month, day: day),
                       cal.startOfDay(for: d) >= today { return cal.startOfDay(for: d) }
                }
            }
            return nil
        }
    }

    // 距离目标日还有几个日历天（仅倒计时有意义）
    func daysUntil(_ now: Date = Date()) -> Int? {
        guard mode == .countdown, let day = upcomingTargetDay(now) else { return nil }
        let cal = dateCalc.solarCal
        return cal.dateComponents([.day], from: cal.startOfDay(for: now), to: day).day
    }

    // 当前周期的起点（判断本周期是否已签到）
    func periodStart(now: Date = Date()) -> Date {
        let cal = dateCalc.solarCal
        switch repeatCycle {
        case .daily, .none:
            return cal.startOfDay(for: now)
        case .weekly:
            let c = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)
            return cal.date(from: c) ?? cal.startOfDay(for: now)
        case .monthly:
            let c = cal.dateComponents([.year, .month], from: now)
            return cal.date(from: c) ?? cal.startOfDay(for: now)
        case .yearly:
            let c = cal.dateComponents([.year], from: now)
            return cal.date(from: c) ?? cal.startOfDay(for: now)
        }
    }

    // 是否已到今天设置的签到时间点
    func checkInReached(now: Date = Date()) -> Bool {
        let cal = dateCalc.solarCal
        let t = cal.component(.hour, from: checkInTime) * 60 + cal.component(.minute, from: checkInTime)
        let n = cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)
        return n >= t
    }

    // 临近天数对应的提醒颜色
    func urgencyColor(now: Date = Date()) -> NSColor? {
        guard let d = daysUntil(now) else { return nil }
        switch d {
        case 0:      return .systemRed
        case 1, 2:   return .systemOrange
        case 3:      return .systemBlue
        default:     return nil
        }
    }
}

// 小巧精致的提醒/签到弹窗
final class NoticeWindowController: NSWindowController {
    var onConfirm: (() -> Void)?      // 签到完成 / OK
    var onFailure: (() -> Void)?      // 未完成（仅签到提醒，习惯养成断签重置）
    var onSnooze: ((TimeInterval) -> Void)?  // 稍后提醒，参数为延迟秒数

    private var item: TrackItem!
    private var kind: NoticeKind = .notice

    convenience init(item: TrackItem, kind: NoticeKind) {
        let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 340, height: 226),
                           styleMask: [.titled, .closable], backing: .buffered, defer: false)
        self.init(window: win)
        self.item = item
        self.kind = kind
        switch kind {
        case .checkIn:  win.title = "签到提醒 · \(item.title)"
        case .notice:   win.title = "提醒 · \(item.title)"
        case .dayAlert: win.title = "今天就是「\(item.title)」"
        }
        win.center()
        win.isRestorable = false
        buildUI()
    }

    private func buildUI() {
        guard let root = window?.contentView else { return }
        root.wantsLayer = true

        let icon = NSImageView(frame: NSRect(x: 148, y: 150, width: 44, height: 44))
        icon.image = item.image(template: false) ?? NSImage(systemSymbolName: "bell.fill", accessibilityDescription: nil)
        icon.contentTintColor = .controlAccentColor
        root.addSubview(icon)

        let heading: String
        switch kind {
        case .checkIn:  heading = "该签到啦 · \(item.title)"
        case .notice:   heading = "时间到 · \(item.title)"
        case .dayAlert: heading = "今天就是「\(item.title)」！"
        }
        let title = NSTextField(labelWithString: heading)
        title.frame = NSRect(x: 16, y: 120, width: 308, height: 24)
        title.font = NSFont.systemFont(ofSize: 16, weight: .semibold)
        title.alignment = .center
        root.addSubview(title)

        let trimmed = item.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let body = NSTextField(labelWithString: trimmed.isEmpty
            ? (kind == .checkIn ? "坚持就是胜利，今天也来打个卡吧 ✨" : item.targetDesc())
            : trimmed)
        body.frame = NSRect(x: 24, y: 62, width: 292, height: 52)
        body.font = NSFont.systemFont(ofSize: 12)
        body.textColor = .secondaryLabelColor
        body.alignment = .center
        body.maximumNumberOfLines = 3
        body.lineBreakMode = .byWordWrapping
        root.addSubview(body)

        // 稍后提醒按钮（所有类型都有），点开选延迟
        let snooze = NSButton(title: "稍后提醒", target: self, action: #selector(snoozeTapped))
        snooze.bezelStyle = .rounded
        snooze.frame = NSRect(x: 14, y: 16, width: 96, height: 28)
        root.addSubview(snooze)

        if kind == .checkIn {
            // 签到提醒：未完成 / 稍后提醒 / 签到 ✓
            let fail = NSButton(title: "未完成", target: self, action: #selector(failureTapped))
            fail.bezelStyle = .rounded
            fail.frame = NSRect(x: 122, y: 16, width: 86, height: 28)
            root.addSubview(fail)

            let confirm = NSButton(title: "签到 ✓", target: self, action: #selector(confirmTapped))
            confirm.bezelStyle = .rounded
            confirm.frame = NSRect(x: 220, y: 16, width: 106, height: 28)
            confirm.keyEquivalent = "\r"
            confirm.keyEquivalentModifierMask = []
            root.addSubview(confirm)
        } else {
            // 仅提醒 / 当天提醒：稍后提醒 / OK
            let confirm = NSButton(title: "OK", target: self, action: #selector(confirmTapped))
            confirm.bezelStyle = .rounded
            confirm.frame = NSRect(x: 230, y: 16, width: 96, height: 28)
            confirm.keyEquivalent = "\r"
            root.addSubview(confirm)
        }
    }

    @objc private func confirmTapped() { onConfirm?(); window?.close() }
    @objc private func failureTapped() { onFailure?(); window?.close() }

    @objc private func snoozeTapped() {
        let menu = NSMenu()
        let presets: [(String, TimeInterval)] = [
            ("10 分钟后", 10 * 60), ("1 小时后", 3600), ("3 小时后", 3 * 3600)
        ]
        for (name, delay) in presets {
            let mi = NSMenuItem(title: name, action: #selector(presetSnooze(_:)), keyEquivalent: "")
            mi.target = self
            mi.representedObject = delay
            menu.addItem(mi)
        }
        menu.addItem(NSMenuItem.separator())
        let custom = NSMenuItem(title: "自定义…", action: #selector(customSnooze), keyEquivalent: "")
        custom.target = self
        menu.addItem(custom)
        // 从按钮底部弹出
        if let btn = window?.contentView?.subviews.compactMap({ $0 as? NSButton }).first(where: { $0.title == "稍后提醒" }) {
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: btn.bounds.height + 4), in: btn)
        }
    }

    @objc private func presetSnooze(_ sender: NSMenuItem) {
        guard let delay = sender.representedObject as? TimeInterval else { return }
        onSnooze?(delay)
        window?.close()
    }

    @objc private func customSnooze() {
        let alert = NSAlert()
        alert.messageText = "自定义稍后提醒"
        alert.informativeText = "请输入多少分钟后再次提醒："
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 80, height: 24))
        field.stringValue = "30"
        alert.accessoryView = field
        alert.addButton(withTitle: "确定")
        alert.addButton(withTitle: "取消")
        if alert.runModal() == .alertFirstButtonReturn {
            let minutes = max(1, field.integerValue)
            onSnooze?(TimeInterval(minutes * 60))
            window?.close()
        }
    }
}

class StatusBarController: NSObject, NSMenuDelegate {
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    var menu: NSMenu!
    var timer: Timer?
    var rotateIndex = 0
    var lastRotate = Date()
    var currentDisplayID: UUID?
    var noticeWindows: [NoticeWindowController] = []
    var checkinPrompted: [UUID: Date] = [:]   // 记录本周期是否已弹过签到窗
    var dayAlerted: [UUID: Date] = [:]        // 记录今天是否已弹过当天提醒
    var snoozeTimers: [UUID: Timer] = [:]     // 稍后提醒的一次性定时器
    var lastColorKey: String = ""

    override init() {
        super.init()
        statusItem.button?.toolTip = "别忘了 · 点击查看 / 管理事件"
        let m = NSMenu(); m.delegate = self
        statusItem.menu = m; menu = m
        tick()
        let t = Timer(timeInterval: 1.0, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        RunLoop.current.add(t, forMode: .common); timer = t
    }

    func displayItem() -> TrackItem? {
        let items = Store.shared.items
        guard !items.isEmpty else { return nil }
        if Store.shared.settings.autoRotate && items.count > 1 {
            if Date().timeIntervalSince(lastRotate) >= Double(Store.shared.settings.rotateInterval) {
                rotateIndex = (rotateIndex + 1) % items.count
                lastRotate = Date()
            }
            return items[rotateIndex % items.count]
        }
        return Store.shared.mainItem
    }

    @objc func tick() {
        let now = Date()
        checkTimedNotices(now: now)
        guard let item = displayItem() else {
            statusItem.button?.image = nil
            statusItem.button?.attributedTitle = NSAttributedString(string: "⏱ 别忘了")
            lastColorKey = ""
            return
        }
        currentDisplayID = item.id
        let img = item.image(template: true)
        statusItem.button?.image = img
        // 临近日期变色：倒数第三天蓝、第二天橙、当天红
        var btnTitle: NSAttributedString
        if let color = item.urgencyColor(now: now) {
            let text = item.emojiPrefix + item.barText(now: now)
            btnTitle = NSAttributedString(string: text, attributes: [
                .foregroundColor: color,
                .font: NSFont.menuBarFont(ofSize: 0)
            ])
        } else {
            btnTitle = NSAttributedString(string: item.emojiPrefix + item.barText(now: now),
                                          attributes: [.font: NSFont.menuBarFont(ofSize: 0)])
        }
        let key = btnTitle.string + (item.urgencyColor(now: now)?.description ?? "")
        if key != lastColorKey {
            statusItem.button?.attributedTitle = btnTitle
            lastColorKey = key
        }
        (NSApp.delegate as? AppDelegate)?.manageWC?.refreshTableIfVisible()
    }

    // 定时检查：所有类别的到点提醒 + 当天事件提醒弹窗
    func checkTimedNotices(now: Date) {
        for ev in Store.shared.items {
            // 是否提醒：所有类别到点弹窗，按周期去重（签到提醒 / 仅提醒）
            if ev.checkInEnabled && ev.checkInReached(now: now) {
                let period = ev.periodStart(now: now)
                let alreadyPrompted = checkinPrompted[ev.id].map { $0 >= period } ?? false
                let snoozing = snoozeTimers[ev.id] != nil
                if !alreadyPrompted && !snoozing {
                    checkinPrompted[ev.id] = period
                    showNotice(for: ev, kind: ev.remindType == .checkIn ? .checkIn : .notice)
                }
            }
            // 当天提醒：倒计时类事件目标日为今天，每天弹一次并带出备注
            if ev.mode == .countdown, let d = ev.daysUntil(now), d == 0 {
                let today = dateCalc.solarCal.startOfDay(for: now)
                if dayAlerted[ev.id].map({ $0 < today }) ?? true {
                    dayAlerted[ev.id] = today
                    showNotice(for: ev, kind: .dayAlert)
                }
            }
        }
    }

    func showNotice(for ev: TrackItem, kind: NoticeKind) {
        let wc = NoticeWindowController(item: ev, kind: kind)
        let id = ev.id
        wc.onSnooze = { [weak self, weak wc] delay in
            self?.noticeWindows.removeAll { $0 === wc }
            // 稍后提醒：到点重新弹同类窗口；清空本周期去重记录以便再弹
            self?.snoozeTimers[id]?.invalidate()
            let t = Timer(timeInterval: delay, target: self!, selector: #selector(self!.fireSnooze(_:)),
                          userInfo: ["id": id, "kind": kind], repeats: false)
            RunLoop.current.add(t, forMode: .common)
            self?.snoozeTimers[id] = t
        }
        wc.onFailure = { [weak self, weak wc] in
            // 未完成：习惯养成断签，重置计数基准为今天（当天算第 1 天），并记本周期已处理
            if let idx = Store.shared.items.firstIndex(where: { $0.id == id }) {
                Store.shared.items[idx].habitResetDate = Date()
                Store.shared.save()
                self?.syncBarSafe()
            }
            self?.checkinPrompted[id] = ev.periodStart()
            self?.noticeWindows.removeAll { $0 === wc }
        }
        wc.onConfirm = { [weak self, weak wc] in
            if kind == .checkIn,
               let idx = Store.shared.items.firstIndex(where: { $0.id == id }) {
                Store.shared.items[idx].lastCheckIn = Date()
                Store.shared.save()
                self?.syncBarSafe()
            }
            self?.noticeWindows.removeAll { $0 === wc }
        }
        noticeWindows.append(wc)
        NSApp.activate(ignoringOtherApps: true)
        wc.showWindow(nil)
    }

    @objc func fireSnooze(_ timer: Timer) {
        guard let info = timer.userInfo as? [String: Any],
              let id = info["id"] as? UUID, let kind = info["kind"] as? NoticeKind,
              let ev = Store.shared.items.first(where: { $0.id == id }) else { return }
        snoozeTimers.removeValue(forKey: id)
        showNotice(for: ev, kind: kind)
    }

    func syncBarSafe() { tick() }

    func menuWillOpen(_ menu: NSMenu) {
        menu.removeAllItems()
        if let main = Store.shared.mainItem {
            let head = NSMenuItem(title: "\(main.emojiPrefix)\(main.title)   \(main.fullText())",
                                  action: nil, keyEquivalent: "")
            head.isEnabled = false
            head.image = main.image(template: true)
            menu.addItem(head)
            let sub = NSMenuItem(title: "\(main.targetDesc())", action: nil, keyEquivalent: "")
            sub.isEnabled = false
            menu.addItem(sub)
            if !main.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let noteItem = NSMenuItem(title: "📝 \(main.notes)", action: nil, keyEquivalent: "")
                noteItem.isEnabled = false
                menu.addItem(noteItem)
            }
            if Store.shared.settings.autoRotate {
                let note = NSMenuItem(title: "🔄 自动轮换中 · 点某事件可固定显示", action: nil, keyEquivalent: "")
                note.isEnabled = false
                menu.addItem(note)
            }
            menu.addItem(NSMenuItem.separator())
        }
        let now = Date()
        for (idx, ev) in Store.shared.items.enumerated() {
            let mark = ev.id == currentDisplayID ? "● " : "   "
            let text = "\(mark)\(ev.emojiPrefix)\(ev.title)   \(ev.fullText(now: now))"
            let mi = NSMenuItem(title: text, action: #selector(selectMain(_:)), keyEquivalent: "")
            if let color = ev.urgencyColor(now: now) {
                mi.attributedTitle = NSAttributedString(string: text, attributes: [
                    .foregroundColor: color,
                    .font: NSFont.menuFont(ofSize: 14)
                ])
            }
            mi.image = ev.image(template: true)
            mi.tag = idx; mi.target = self
            menu.addItem(mi)
        }
        menu.addItem(NSMenuItem.separator())
        let manage = NSMenuItem(title: "管理事件…", action: #selector(openManage), keyEquivalent: "m")
        manage.target = self; menu.addItem(manage)
        let copy = NSMenuItem(title: "复制所有状态", action: #selector(copyAll), keyEquivalent: "c")
        copy.target = self; menu.addItem(copy)
        menu.addItem(NSMenuItem.separator())
        let about = NSMenuItem(title: "关于 别忘了…", action: #selector(openAbout), keyEquivalent: "")
        about.target = self; menu.addItem(about)
        let quit = NSMenuItem(title: "退出", action: #selector(quitApp), keyEquivalent: "q")
        quit.target = self; menu.addItem(quit)
    }

    @objc func selectMain(_ sender: NSMenuItem) {
        let idx = sender.tag
        guard Store.shared.items.indices.contains(idx) else { return }
        Store.shared.mainID = Store.shared.items[idx].id
        Store.shared.settings.autoRotate = false
        Store.shared.save()
        tick()
    }

    @objc func openManage() { (NSApp.delegate as? AppDelegate)?.openManage() }

    @objc func openAbout() { (NSApp.delegate as? AppDelegate)?.openAbout() }

    @objc func copyAll() {
        let lines = Store.shared.items.map { ev in
            var s = "\(ev.emojiPrefix)\(ev.title)：\(ev.fullText())（\(ev.targetDesc())）"
            if !ev.notes.isEmpty { s += "\n   📝 \(ev.notes)" }
            return s
        }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(lines.joined(separator: "\n"), forType: .string)
    }

    @objc func quitApp() { removePidFile(); NSApp.terminate(nil) }
}

// MARK: - 带图标的表格行

class IconTableCell: NSTableCellView {
    let iconView = NSImageView(frame: NSRect(x: 4, y: 7, width: 20, height: 20))
    let titleField = NSTextField(labelWithString: "")
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        addSubview(iconView)
        titleField.translatesAutoresizingMaskIntoConstraints = false
        titleField.lineBreakMode = .byTruncatingTail
        addSubview(titleField)
        NSLayoutConstraint.activate([
            titleField.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 30),
            titleField.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            titleField.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
}

// MARK: - 弹出日历（阳历网格 + 农历标注）

// 自绘日期格：绕开 NSButton 富文本标题被截断成「…」的问题
final class CalendarDayCell: NSView {
    let primary = NSTextField(labelWithString: "")
    let secondary = NSTextField(labelWithString: "")
    var day: Int = 0
    var onClick: ((Int) -> Void)?
    private var hover = false
    private var selected = false
    private var isToday = false
    private var isWeekend = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 8
        layer?.backgroundColor = NSColor.clear.cgColor
        layer?.borderWidth = 0
        layer?.borderColor = NSColor.clear.cgColor

        primary.frame = NSRect(x: 1, y: 16, width: frameRect.width - 2, height: 16)
        primary.alignment = .center
        primary.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        primary.textColor = .labelColor
        primary.isSelectable = false

        secondary.frame = NSRect(x: 1, y: 2, width: frameRect.width - 2, height: 13)
        secondary.alignment = .center
        secondary.font = NSFont.systemFont(ofSize: 9)
        secondary.textColor = .secondaryLabelColor
        secondary.isSelectable = false

        addSubview(primary)
        addSubview(secondary)
        addGestureRecognizer(NSClickGestureRecognizer(target: self, action: #selector(clicked)))
    }

    required init?(coder: NSCoder) { fatalError() }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for area in trackingAreas where area.owner === self { removeTrackingArea(area) }
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeInActiveApp], owner: self, userInfo: nil))
    }

    override func mouseEntered(with event: NSEvent) { hover = true; refreshStyle() }
    override func mouseExited(with event: NSEvent) { hover = false; refreshStyle() }

    @objc private func clicked() { if day > 0 { onClick?(day) } }

    func config(day: Int, primaryText: String, secondaryText: String, today: Bool, selected: Bool, weekend: Bool) {
        self.day = day
        self.selected = selected
        self.isToday = today
        self.isWeekend = weekend
        primary.stringValue = primaryText
        secondary.stringValue = secondaryText
        refreshStyle()
    }

    private func refreshStyle() {
        guard day > 0 else {
            layer?.backgroundColor = NSColor.clear.cgColor
            layer?.borderWidth = 0
            primary.stringValue = ""
            secondary.stringValue = ""
            return
        }
        if selected {
            // 选中：实心强调色圆角背景 + 白字
            layer?.backgroundColor = NSColor.controlAccentColor.cgColor
            layer?.borderWidth = 0
            primary.textColor = .white
            secondary.textColor = NSColor.white.withAlphaComponent(0.85)
        } else {
            layer?.backgroundColor = hover
                ? NSColor.controlAccentColor.withAlphaComponent(0.12).cgColor
                : NSColor.clear.cgColor
            // 今日：红色描边 + 红色数字
            if isToday {
                layer?.borderWidth = 1.5
                layer?.borderColor = NSColor.systemRed.cgColor
            } else {
                layer?.borderWidth = 0
            }
            let red = isToday || isWeekend
            primary.textColor = red ? .systemRed : .labelColor
            secondary.textColor = isToday ? .systemRed : .secondaryLabelColor
        }
    }
}

// 自绘可点击文字（替代标题会被压成「…」的 NSButton）
final class CalendarTextButton: NSView {
    let label: NSTextField
    var onClick: (() -> Void)?
    init(_ text: String, frame: NSRect, size: CGFloat = 12, bold: Bool = false) {
        label = NSTextField(labelWithString: text)
        label.frame = NSRect(x: 0, y: 0, width: frame.width, height: frame.height)
        label.alignment = .center
        label.font = NSFont.systemFont(ofSize: size, weight: bold ? .semibold : .regular)
        label.textColor = .controlTextColor
        super.init(frame: frame)
        addSubview(label)
        addGestureRecognizer(NSClickGestureRecognizer(target: self, action: #selector(clicked)))
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc private func clicked() { onClick?() }
}

final class CalendarPicker: NSViewController {
    var onSelect: ((Date) -> Void)?
    var lunarMode: Bool = false
    var shownYear: Int = 2026
    var shownMonth: Int = 1
    var selectedDate: Date?
    var dayCells: [CalendarDayCell] = []
    var titleLabel: NSTextField!
    var modeSeg: NSSegmentedControl!
    var gridHost: NSView!

    convenience init(date: Date, lunarMode: Bool) {
        self.init(nibName: nil, bundle: nil)
        self.lunarMode = lunarMode
        self.selectedDate = date
        self.shownYear = dateCalc.solarCal.component(.year, from: date)
        self.shownMonth = dateCalc.solarCal.component(.month, from: date)
    }

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 360, height: 300))
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        let prev = CalendarTextButton("‹", frame: NSRect(x: 10, y: 270, width: 28, height: 26), size: 22, bold: true)
        prev.onClick = { [weak self] in self?.shiftMonth(-1) }
        let next = CalendarTextButton("›", frame: NSRect(x: 40, y: 270, width: 28, height: 26), size: 22, bold: true)
        next.onClick = { [weak self] in self?.shiftMonth(1) }
        view.addSubview(prev); view.addSubview(next)

        titleLabel = NSTextField(labelWithString: "")
        titleLabel.frame = NSRect(x: 76, y: 273, width: 130, height: 22)
        titleLabel.font = NSFont.systemFont(ofSize: 14, weight: .semibold)
        titleLabel.alignment = .center
        view.addSubview(titleLabel)

        let today = CalendarTextButton("今天", frame: NSRect(x: 212, y: 272, width: 46, height: 24), size: 12)
        today.onClick = { [weak self] in self?.gotoToday() }
        view.addSubview(today)

        modeSeg = NSSegmentedControl(labels: ["阳历", "农历"], trackingMode: .selectOne, target: self, action: #selector(modeChanged(_:)))
        modeSeg.frame = NSRect(x: 264, y: 272, width: 86, height: 24)
        modeSeg.selectedSegment = lunarMode ? 1 : 0
        modeSeg.font = NSFont.systemFont(ofSize: 11)
        view.addSubview(modeSeg)

        let weeks = ["日", "一", "二", "三", "四", "五", "六"]
        let cellW: CGFloat = 50
        for (i, wk) in weeks.enumerated() {
            let l = NSTextField(labelWithString: wk)
            l.frame = NSRect(x: 5 + CGFloat(i) * cellW, y: 250, width: cellW, height: 18)
            l.alignment = .center
            l.font = NSFont.systemFont(ofSize: 11, weight: .medium)
            l.textColor = (i == 0 || i == 6) ? .systemRed : .secondaryLabelColor
            view.addSubview(l)
        }

        gridHost = NSView(frame: NSRect(x: 5, y: 6, width: cellW * 7, height: 216))
        view.addSubview(gridHost)
        renderGrid()
    }

    func renderGrid() {
        for c in dayCells { c.removeFromSuperview() }
        dayCells.removeAll()
        titleLabel.stringValue = "\(shownYear)年 \(shownMonth)月"

        guard let first = dateCalc.solarCal.date(from: DateComponents(year: shownYear, month: shownMonth, day: 1)) else { return }
        let weekday = dateCalc.solarCal.component(.weekday, from: first)
        let daysInMonth = dateCalc.solarCal.range(of: .day, in: .month, for: first)!.count
        let cellW: CGFloat = 50, cellH: CGFloat = 36
        let todayComp = dateCalc.solarCal.dateComponents([.year, .month, .day], from: Date())
        let selComp = selectedDate.map { dateCalc.solarCal.dateComponents([.year, .month, .day], from: $0) }

        for i in 0..<42 {
            let col = i % 7, row = i / 7
            let cell = CalendarDayCell(frame: NSRect(x: CGFloat(col) * cellW + 2,
                                                     y: gridHost.bounds.height - CGFloat(row + 1) * cellH + 2,
                                                     width: cellW - 4, height: cellH - 4))
            let dayIndex = i - (weekday - 1) + 1
            if dayIndex >= 1 && dayIndex <= daysInMonth {
                let d = dateCalc.solarCal.date(from: DateComponents(year: shownYear, month: shownMonth, day: dayIndex))!
                let lunar = dateCalc.shortLunar(d)
                let p = lunarMode ? lunar : "\(dayIndex)"
                let s = lunarMode ? "\(dayIndex)" : lunar
                let isToday = todayComp.year == shownYear && todayComp.month == shownMonth && todayComp.day == dayIndex
                let isSel = selComp?.year == shownYear && selComp?.month == shownMonth && selComp?.day == dayIndex
                cell.config(day: dayIndex, primaryText: p, secondaryText: s,
                            today: isToday, selected: isSel, weekend: col == 0 || col == 6)
                cell.onClick = { [weak self] day in self?.pick(day: day) }
            } else {
                cell.config(day: 0, primaryText: "", secondaryText: "",
                            today: false, selected: false, weekend: col == 0 || col == 6)
            }
            dayCells.append(cell)
            gridHost.addSubview(cell)
        }
    }

    func pick(day: Int) {
        guard let d = dateCalc.solarCal.date(from: DateComponents(year: shownYear, month: shownMonth, day: day)) else { return }
        selectedDate = d
        renderGrid()
        onSelect?(d)
        dismiss(nil)
    }

    @objc func prevMonth() { shiftMonth(-1) }
    @objc func nextMonth() { shiftMonth(1) }
    func shiftMonth(_ delta: Int) {
        var y = shownYear, m = shownMonth + delta
        if m < 1 { m = 12; y -= 1 }
        if m > 12 { m = 1; y += 1 }
        shownYear = y; shownMonth = m
        renderGrid()
    }
    @objc func gotoToday() {
        let now = Date()
        shownYear = dateCalc.solarCal.component(.year, from: now)
        shownMonth = dateCalc.solarCal.component(.month, from: now)
        renderGrid()
    }
    @objc func modeChanged(_ seg: NSSegmentedControl) {
        lunarMode = seg.selectedSegment == 1
        renderGrid()
    }
}

// MARK: - 管理窗口

class ManageWindowController: NSWindowController, NSTableViewDataSource, NSTableViewDelegate, NSWindowDelegate, NSTextFieldDelegate {
    let tableView = NSTableView()
    var nameField: NSTextField!
    var categoryPopup: NSPopUpButton!
    var dateFieldLabel: NSTextField!   // 日期区标题，随周期变化
    var dateButton: NSButton!          // 日历选择（不重复/每年/每月）
    var weekdayPopup: NSPopUpButton!   // 星期选择（每周）
    var dailyTimePicker: NSDatePicker! // 时间选择（每天）
    var calendarPopover: NSPopover!
    var datePicker: NSDatePicker!      // 保留隐藏，用于兼容旧逻辑
    var lunarField: NSTextField!
    var lunarYearPopup: NSPopUpButton!
    var modePopup: NSPopUpButton!
    var cyclePopup: NSPopUpButton!
    var calPopup: NSPopUpButton!
    var dateInfoLabel: NSTextField!
    var notesField: NSTextField!
    var titleCheck: NSButton!
    var clockCheck: NSButton!
    var primaryCheck: NSButton!
    var checkInCheck: NSButton!
    var checkInTimePicker: NSDatePicker!
    var remindTypePopup: NSPopUpButton!
    var checkInHint: NSTextField!
    var rotateCheck: NSButton!
    var intervalPopup: NSPopUpButton!
    var iconButtons: [NSButton] = []
    var currentIconNames: [String] = []
    var iconPreview: NSImageView!
    var iconInfoLabel: NSTextField!
    var selectedIndex: Int = 0
    var updatingForm = false
    var customCategory: String? = nil
    // 草稿机制：表单修改先进草稿，点"确认提交"才写入 Store 生效
    var draft: TrackItem?
    var hasUncommitted = false
    var confirmBtn: NSButton!
    var discardBtn: NSButton!
    var statusLabel: NSTextField!

    convenience init() {
        let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 720, height: 800),
                           styleMask: [.titled, .closable, .miniaturizable],
                           backing: .buffered, defer: false)
        win.title = "别忘了 · 管理"
        win.center()
        self.init(window: win)
        win.delegate = self
        buildUI()
    }

    func makeLabel(_ text: String, _ frame: NSRect) -> NSTextField {
        let l = NSTextField(labelWithString: text)
        l.frame = frame
        l.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        l.textColor = .secondaryLabelColor
        return l
    }

    func buildUI() {
        guard let root = window?.contentView else { return }

        // 左侧列表
        let scroll = NSScrollView(frame: NSRect(x: 16, y: 96, width: 240, height: 672))
        scroll.documentView = tableView
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = true
        let col = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("main"))
        col.width = 238
        tableView.addTableColumn(col)
        tableView.rowHeight = 34
        tableView.style = .inset
        tableView.dataSource = self; tableView.delegate = self
        root.addSubview(scroll)

        let addBtn = NSButton(title: "+ 添加事件", target: self, action: #selector(addItem))
        addBtn.frame = NSRect(x: 16, y: 56, width: 110, height: 30)
        addBtn.bezelStyle = .rounded; root.addSubview(addBtn)
        let delBtn = NSButton(title: "− 删除", target: self, action: #selector(delItem))
        delBtn.frame = NSRect(x: 134, y: 56, width: 90, height: 30)
        delBtn.bezelStyle = .rounded; root.addSubview(delBtn)

        rotateCheck = NSButton(title: "自动轮换显示", target: self, action: #selector(rotateChanged(_:)))
        rotateCheck.setButtonType(.switch)
        rotateCheck.frame = NSRect(x: 16, y: 20, width: 130, height: 24)
        root.addSubview(rotateCheck)
        intervalPopup = NSPopUpButton(frame: NSRect(x: 150, y: 20, width: 106, height: 24), pullsDown: false)
        intervalPopup.addItems(withTitles: ["3 秒", "5 秒", "10 秒", "15 秒", "30 秒", "自定义…"])
        intervalPopup.target = self; intervalPopup.action = #selector(rotateChanged(_:))
        root.addSubview(intervalPopup)

        // 右侧表单
        let x: CGFloat = 272
        root.addSubview(makeLabel("名称", NSRect(x: x, y: 732, width: 120, height: 18)))
        nameField = NSTextField(frame: NSRect(x: x, y: 706, width: 420, height: 26))
        nameField.placeholderString = "例如：妈妈生日"
        nameField.target = self; nameField.action = #selector(formChanged(_:))
        nameField.delegate = self
        root.addSubview(nameField)

        root.addSubview(makeLabel("备注说明", NSRect(x: x, y: 672, width: 120, height: 18)))
        notesField = NSTextField(frame: NSRect(x: x, y: 646, width: 420, height: 26))
        notesField.placeholderString = "可选：备注、说明等"
        notesField.target = self; notesField.action = #selector(formChanged(_:))
        notesField.delegate = self
        root.addSubview(notesField)

        root.addSubview(makeLabel("类别", NSRect(x: x, y: 608, width: 120, height: 18)))
        categoryPopup = NSPopUpButton(frame: NSRect(x: x, y: 580, width: 200, height: 26), pullsDown: false)
        categoryPopup.addItems(withTitles: defaultCategories + ["自定义…"])
        categoryPopup.target = self; categoryPopup.action = #selector(categoryChanged(_:))
        root.addSubview(categoryPopup)

        root.addSubview(makeLabel("计时模式", NSRect(x: x, y: 544, width: 120, height: 18)))
        modePopup = NSPopUpButton(frame: NSRect(x: x, y: 516, width: 240, height: 26), pullsDown: false)
        modePopup.addItems(withTitles: ["已过去（正计时）", "倒计时（还剩多久）"])
        modePopup.target = self; modePopup.action = #selector(formChanged(_:))
        root.addSubview(modePopup)

        // 历法 + 周期（同一行）
        root.addSubview(makeLabel("历法", NSRect(x: x, y: 480, width: 60, height: 18)))
        calPopup = NSPopUpButton(frame: NSRect(x: x + 44, y: 478, width: 120, height: 26), pullsDown: false)
        calPopup.addItems(withTitles: ["阳历", "农历"])
        calPopup.target = self; calPopup.action = #selector(calChanged(_:))
        root.addSubview(calPopup)

        root.addSubview(makeLabel("周期", NSRect(x: x + 180, y: 480, width: 60, height: 18)))
        cyclePopup = NSPopUpButton(frame: NSRect(x: x + 224, y: 478, width: 196, height: 26), pullsDown: false)
        cyclePopup.addItems(withTitles: ["不重复", "每年", "每月", "每周", "每天"])
        cyclePopup.target = self; cyclePopup.action = #selector(formChanged(_:))
        root.addSubview(cyclePopup)

        // 日期区：按周期切换控件（每周=星期、每天=时间、其余=日历）
        dateFieldLabel = makeLabel("日期（点击选择）", NSRect(x: x, y: 442, width: 240, height: 18))
        root.addSubview(dateFieldLabel)

        dateButton = NSButton(title: "", target: self, action: #selector(openCalendar(_:)))
        dateButton.frame = NSRect(x: x, y: 414, width: 220, height: 28)
        dateButton.bezelStyle = .rounded
        dateButton.alignment = .left
        dateButton.font = NSFont.systemFont(ofSize: 13)
        root.addSubview(dateButton)

        weekdayPopup = NSPopUpButton(frame: NSRect(x: x, y: 414, width: 220, height: 26), pullsDown: false)
        weekdayPopup.addItems(withTitles: ["星期一", "星期二", "星期三", "星期四", "星期五", "星期六", "星期日"])
        weekdayPopup.target = self
        weekdayPopup.action = #selector(formChanged(_:))
        weekdayPopup.isHidden = true
        root.addSubview(weekdayPopup)

        dailyTimePicker = NSDatePicker(frame: NSRect(x: x, y: 414, width: 220, height: 26))
        dailyTimePicker.datePickerStyle = .textField
        dailyTimePicker.datePickerElements = [.hourMinuteSecond]
        dailyTimePicker.dateValue = Date()
        dailyTimePicker.target = self
        dailyTimePicker.action = #selector(formChanged(_:))
        dailyTimePicker.isHidden = true
        root.addSubview(dailyTimePicker)

        // 兼容旧逻辑用的隐藏控件
        datePicker = NSDatePicker(frame: NSRect(x: x, y: 414, width: 200, height: 26))
        datePicker.isHidden = true
        root.addSubview(datePicker)
        lunarYearPopup = NSPopUpButton(frame: NSRect(x: x, y: 414, width: 78, height: 26), pullsDown: false)
        lunarYearPopup.isHidden = true
        root.addSubview(lunarYearPopup)
        lunarField = NSTextField(frame: NSRect(x: x + 84, y: 414, width: 116, height: 26))
        lunarField.isHidden = true
        root.addSubview(lunarField)

        dateInfoLabel = NSTextField(labelWithString: "")
        dateInfoLabel.frame = NSRect(x: x + 228, y: 418, width: 220, height: 20)
        dateInfoLabel.font = NSFont.systemFont(ofSize: 11)
        dateInfoLabel.textColor = .secondaryLabelColor
        root.addSubview(dateInfoLabel)

        root.addSubview(makeLabel("图标（点击选择，随类别自动推荐）", NSRect(x: x, y: 378, width: 300, height: 18)))
        buildIconGrid(x: x)

        let uploadBtn = NSButton(title: "上传自定义图标…", target: self, action: #selector(uploadIcon))
        uploadBtn.frame = NSRect(x: x, y: 174, width: 160, height: 28)
        uploadBtn.bezelStyle = .rounded; root.addSubview(uploadBtn)
        iconPreview = NSImageView(frame: NSRect(x: x + 172, y: 174, width: 28, height: 28))
        root.addSubview(iconPreview)
        iconInfoLabel = NSTextField(labelWithString: "")
        iconInfoLabel.frame = NSRect(x: x + 208, y: 178, width: 220, height: 20)
        iconInfoLabel.font = NSFont.systemFont(ofSize: 11)
        iconInfoLabel.textColor = .secondaryLabelColor
        root.addSubview(iconInfoLabel)

        titleCheck = NSButton(title: "显示标题", target: self, action: #selector(formChanged(_:)))
        titleCheck.setButtonType(.switch)
        titleCheck.frame = NSRect(x: x, y: 136, width: 130, height: 24)
        root.addSubview(titleCheck)
        clockCheck = NSButton(title: "显示时分秒", target: self, action: #selector(formChanged(_:)))
        clockCheck.setButtonType(.switch)
        clockCheck.frame = NSRect(x: x + 136, y: 136, width: 150, height: 24)
        root.addSubview(clockCheck)
        primaryCheck = NSButton(title: "固定显示（关闭轮换）", target: self, action: #selector(formChanged(_:)))
        primaryCheck.setButtonType(.switch)
        primaryCheck.frame = NSRect(x: x + 292, y: 136, width: 220, height: 24)
        root.addSubview(primaryCheck)

        // 提醒设置（所有类别通用）：是否提醒 + 时间 + 二级提醒方式
        checkInCheck = NSButton(title: "是否提醒", target: self, action: #selector(formChanged(_:)))
        checkInCheck.setButtonType(.switch)
        checkInCheck.frame = NSRect(x: x, y: 104, width: 100, height: 24)
        root.addSubview(checkInCheck)
        checkInTimePicker = NSDatePicker(frame: NSRect(x: x + 104, y: 104, width: 90, height: 24))
        checkInTimePicker.datePickerStyle = .textField
        checkInTimePicker.datePickerElements = .hourMinute
        checkInTimePicker.dateValue = defaultCheckInTime()
        checkInTimePicker.target = self
        checkInTimePicker.action = #selector(formChanged(_:))
        root.addSubview(checkInTimePicker)
        remindTypePopup = NSPopUpButton(frame: NSRect(x: x + 200, y: 104, width: 108, height: 24), pullsDown: false)
        remindTypePopup.addItems(withTitles: ["签到提醒", "仅提醒"])
        remindTypePopup.target = self
        remindTypePopup.action = #selector(formChanged(_:))
        root.addSubview(remindTypePopup)
        checkInHint = NSTextField(labelWithString: "")
        checkInHint.frame = NSRect(x: x + 314, y: 102, width: 106, height: 30)
        checkInHint.font = NSFont.systemFont(ofSize: 10)
        checkInHint.textColor = .tertiaryLabelColor
        checkInHint.maximumNumberOfLines = 2
        checkInHint.lineBreakMode = .byWordWrapping
        root.addSubview(checkInHint)

        let note = NSTextField(labelWithString: "修改后需点「确认提交」才生效 · 生日/纪念日默认每年重复")
        note.frame = NSRect(x: x, y: 78, width: 440, height: 16)
        note.font = NSFont.systemFont(ofSize: 10)
        note.textColor = .tertiaryLabelColor
        root.addSubview(note)

        // 确认提交机制
        confirmBtn = NSButton(title: "✓ 确认提交", target: self, action: #selector(commitChanges))
        confirmBtn.frame = NSRect(x: x, y: 46, width: 110, height: 26)
        confirmBtn.bezelStyle = .rounded
        confirmBtn.keyEquivalent = "\r"
        root.addSubview(confirmBtn)

        discardBtn = NSButton(title: "放弃修改", target: self, action: #selector(discardChanges))
        discardBtn.frame = NSRect(x: x + 118, y: 46, width: 90, height: 26)
        discardBtn.bezelStyle = .rounded
        root.addSubview(discardBtn)

        statusLabel = NSTextField(labelWithString: "")
        statusLabel.frame = NSRect(x: x + 218, y: 50, width: 200, height: 18)
        statusLabel.font = NSFont.systemFont(ofSize: 10)
        statusLabel.textColor = .secondaryLabelColor
        root.addSubview(statusLabel)

        reloadAll()
    }

    func buildIconGrid(x: CGFloat) {
        let scroll = NSScrollView(frame: NSRect(x: x, y: 198, width: 420, height: 172))
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = true
        window?.contentView?.addSubview(scroll)
        scroll.documentView = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 172))
        // 网格容器在 refreshIconGrid 中填充
        iconGridScroll = scroll
        refreshIconGrid(for: "其他", keepSelection: false)
    }

    var iconGridScroll: NSScrollView!

    func refreshIconGrid(for category: String, keepSelection: Bool) {
        let names = (categoryIcons[category] ?? categoryIcons["其他"]!).filter {
            $0 == kNoSmoking || NSImage(systemSymbolName: $0, accessibilityDescription: nil) != nil
        }
        currentIconNames = names
        for b in iconButtons { b.removeFromSuperview() }
        iconButtons.removeAll()

        let cols = 8
        let cellW: CGFloat = 48, cellH: CGFloat = 40
        let rows = max(1, (names.count + cols - 1) / cols)
        let gridW = CGFloat(cols) * cellW
        let gridH = CGFloat(rows) * cellH
        let grid = NSView(frame: NSRect(x: 0, y: 0, width: gridW, height: gridH))
        for (i, name) in names.enumerated() {
            let r = i / cols, c = i % cols
            let b = NSButton(title: "", target: self, action: #selector(pickSymbol(_:)))
            b.frame = NSRect(x: CGFloat(c) * cellW + 3,
                             y: gridH - CGFloat(r) * cellH - cellH + 3,
                             width: cellW - 6, height: cellH - 6)
            b.image = iconImage(name, template: false)
            b.toolTip = iconLabel(name)
            b.imageScaling = .scaleProportionallyUpOrDown
            b.bezelStyle = .rounded
            b.tag = i
            b.wantsLayer = true
            b.layer?.cornerRadius = 5
            iconButtons.append(b)
            grid.addSubview(b)
        }
        iconGridScroll.documentView = grid
        iconGridScroll.verticalScrollMapperValueHack()
        if keepSelection, Store.shared.items.indices.contains(selectedIndex) {
            highlightIcon(Store.shared.items[selectedIndex])
        }
    }

    // MARK: 表格

    func numberOfRows(in tableView: NSTableView) -> Int { Store.shared.items.count }

    func tableView(_ tv: NSTableView, viewFor column: NSTableColumn?, row: Int) -> NSView? {
        let cid = NSUserInterfaceItemIdentifier("iconcell")
        var cell = tv.makeView(withIdentifier: cid, owner: self) as? IconTableCell
        if cell == nil {
            cell = IconTableCell(frame: NSRect(x: 0, y: 0, width: 238, height: 34))
            cell?.identifier = cid
        }
        let ev = Store.shared.items[row]
        let mark = ev.id == Store.shared.mainID ? "● " : ""
        cell?.titleField.stringValue = "\(mark)\(ev.emojiPrefix)\(ev.title)"
        cell?.titleField.font = NSFont.systemFont(ofSize: 13)
        let img = ev.image(template: true)
        cell?.iconView.image = img
        cell?.iconView.isHidden = (img == nil)
        return cell
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        let row = tableView.selectedRow
        if row >= 0 && row < Store.shared.items.count {
            selectedIndex = row
            loadForm()
        }
    }

    func refreshTableIfVisible() {
        guard let win = window, win.isVisible else { return }
        tableView.reloadData()
    }

    func reloadAll() {
        let count = Store.shared.items.count
        if selectedIndex >= count { selectedIndex = max(0, count - 1) }
        tableView.reloadData()
        if count > 0 { tableView.selectRowIndexes(IndexSet(integer: selectedIndex), byExtendingSelection: false) }
        loadForm()
        loadRotateSettings()
        syncBar()
    }

    // MARK: 表单

    // 当前编辑对象：有草稿时返回草稿，否则返回 Store 中的正式数据
    func currentEv() -> TrackItem? {
        if let d = draft { return d }
        guard Store.shared.items.indices.contains(selectedIndex) else { return nil }
        return Store.shared.items[selectedIndex]
    }

    // 表单发生编辑：标记未提交并刷新按钮状态（不写 Store、不刷菜单栏）
    func markEdited() {
        hasUncommitted = true
        refreshCommitState()
    }

    func refreshCommitState() {
        confirmBtn?.isEnabled = hasUncommitted
        discardBtn?.isEnabled = hasUncommitted
        statusLabel?.stringValue = hasUncommitted ? "● 有未提交的修改，点「确认提交」生效" : "暂无未提交的修改"
        statusLabel?.textColor = hasUncommitted ? .systemOrange : .tertiaryLabelColor
    }

    func loadForm() {
        guard Store.shared.items.indices.contains(selectedIndex) else { return }
        // 切换到新事件时丢弃旧草稿，从 Store 重新建立草稿
        draft = Store.shared.items[selectedIndex]
        hasUncommitted = false
        let ev = draft!
        updatingForm = true
        nameField.stringValue = ev.title
        notesField.stringValue = ev.notes
        titleCheck.state = ev.showTitle ? .on : .off
        if let custom = customCategory, custom == ev.category {
            categoryPopup.selectItem(at: categoryPopup.numberOfItems - 1)
        } else if let idx = (0..<(categoryPopup.numberOfItems - 1)).first(where: {
            categoryPopup.itemTitle(at: $0) == ev.category
        }) {
            categoryPopup.selectItem(at: idx)
        } else {
            categoryPopup.selectItem(at: categoryPopup.numberOfItems - 1)
        }
        modePopup.selectItem(at: ev.mode == .elapsed ? 0 : 1)
        calPopup.selectItem(at: ev.calendarType == .solar ? 0 : 1)
        cyclePopup.selectItem(at: cycleIndex(ev.repeatCycle))
        applyDateControls(for: ev)
        clockCheck.state = ev.showClock ? .on : .off
        primaryCheck.state = (ev.id == Store.shared.mainID) ? .on : .off
        applyCheckInUI(ev)
        refreshCommitState()
        iconPreview.image = ev.image(template: false)
        switch ev.iconKind {
        case .symbol: iconInfoLabel.stringValue = "图标：\(iconLabel(ev.icon))"
        case .emoji: iconInfoLabel.stringValue = "Emoji：\(ev.icon)"
        case .image: iconInfoLabel.stringValue = "自定义图片"
        }
        updateDateInfo(ev)
        refreshIconGrid(for: ev.category, keepSelection: true)
        highlightIcon(ev)
        updatingForm = false
    }

    // 提醒控件：所有类别通用，选中事件时同步开关/时间/方式
    func applyCheckInUI(_ ev: TrackItem) {
        checkInCheck.isHidden = false
        checkInTimePicker.isHidden = false
        remindTypePopup.isHidden = false
        checkInHint.isHidden = false
        checkInCheck.state = ev.checkInEnabled ? .on : .off
        checkInTimePicker.dateValue = ev.checkInTime
        remindTypePopup.selectItem(at: ev.remindType == .checkIn ? 0 : 1)
        let on = ev.checkInEnabled
        checkInTimePicker.isEnabled = on
        remindTypePopup.isEnabled = on
        checkInHint.stringValue = on
            ? (ev.remindType == .checkIn ? "未点签到也算完成 · 点未完成才断签重计" : "到点弹提醒窗 · 可稍后再提醒")
            : "开启后到点弹窗提醒（签到 / 仅提醒）"
    }

    func cycleIndex(_ c: RepeatCycle) -> Int {
        switch c { case .none: return 0; case .yearly: return 1; case .monthly: return 2; case .weekly: return 3; case .daily: return 4 }
    }
    func cycleFrom(_ i: Int) -> RepeatCycle {
        switch i { case 1: return .yearly; case 2: return .monthly; case 3: return .weekly; case 4: return .daily; default: return .none }
    }

    func updateDateInfo(_ ev: TrackItem) {
        let cal = ev.calendarType == .lunar
            ? dateCalc.lunarText(ev.date)
            : dateCalc.solarText(ev.date)
        dateInfoLabel.stringValue = "\(cal) · \(ev.repeatLabel)"
    }

    func highlightIcon(_ ev: TrackItem) {
        for b in iconButtons {
            let on = ev.iconKind == .symbol && b.tag < currentIconNames.count && currentIconNames[b.tag] == ev.icon
            b.layer?.backgroundColor = on
                ? NSColor.controlAccentColor.withAlphaComponent(0.35).cgColor
                : NSColor.clear.cgColor
        }
    }

    // 切换类别：自动换成该类别配套图标；生日/纪念日自动设为每年+倒计时
    @objc func categoryChanged(_ sender: Any) {
        guard !updatingForm, var ev = currentEv() else { return }
        if categoryPopup.indexOfSelectedItem == categoryPopup.numberOfItems - 1 {
            askCustomCategory(); return
        }
        customCategory = nil
        let cat = categoryPopup.titleOfSelectedItem ?? "其他"
        ev.category = cat
        if let icons = categoryIcons[cat], let first = icons.first {
            ev.iconKind = .symbol
            ev.icon = first
        }
        if cat == "生日" || cat == "纪念日" {
            ev.repeatCycle = .yearly
            if ev.mode != .countdown { ev.mode = .countdown }
        }
        draft = ev
        applyCheckInUI(ev)
        applyDateControls(for: ev)
        cyclePopup.selectItem(at: cycleIndex(ev.repeatCycle))
        modePopup.selectItem(at: ev.mode == .elapsed ? 0 : 1)
        refreshIconGrid(for: cat, keepSelection: true)
        highlightIcon(ev)
        iconPreview.image = ev.image(template: false)
        iconInfoLabel.stringValue = "图标：\(iconLabel(ev.icon))"
        updateDateInfo(ev)
        markEdited()
    }

    // 文本输入实时同步：NSTextField 的 action 只在回车/失焦时才触发，
    // 边打字时不会触发，导致备注不进草稿、确认按钮不亮。
    // 这里用 delegate 在每次按键时就把名称/备注写进草稿并刷新按钮状态。
    func controlTextDidChange(_ obj: Notification) {
        guard !updatingForm, let field = obj.object as? NSTextField else { return }
        guard var ev = currentEv() else { return }
        if field === notesField {
            ev.notes = field.stringValue
        } else if field === nameField {
            ev.title = field.stringValue.isEmpty ? "未命名" : field.stringValue
        } else {
            return
        }
        draft = ev
        markEdited()
    }

    @objc func formChanged(_ sender: Any) {
        guard !updatingForm, var ev = currentEv() else { return }

        if sender as? NSPopUpButton === categoryPopup { categoryChanged(sender); return }

        let oldCycle = ev.repeatCycle
        ev.title = nameField.stringValue.isEmpty ? "未命名" : nameField.stringValue
        ev.notes = notesField.stringValue
        ev.showTitle = titleCheck.state == .on
        let ci = categoryPopup.indexOfSelectedItem
        ev.category = ci == categoryPopup.numberOfItems - 1
            ? (customCategory ?? "其他")
            : (categoryPopup.titleOfSelectedItem ?? "其他")
        ev.mode = modePopup.indexOfSelectedItem == 0 ? .elapsed : .countdown
        ev.calendarType = calPopup.indexOfSelectedItem == 0 ? .solar : .lunar
        ev.repeatCycle = cycleFrom(cyclePopup.indexOfSelectedItem)
        ev.showClock = clockCheck.state == .on
        ev.checkInEnabled = checkInCheck.state == .on
        ev.checkInTime = checkInTimePicker.dateValue
        ev.remindType = remindTypePopup.indexOfSelectedItem == 0 ? .checkIn : .notice

        // 周期切换到"每周/每天"时，把日期规整到对应控件的值
        if ev.repeatCycle != oldCycle {
            if ev.repeatCycle == .daily {
                ev.date = normalizedDailyDate(dailyTimePicker.dateValue)
            } else if ev.repeatCycle == .weekly {
                ev.date = dateForWeekday(weekdayPopup.indexOfSelectedItem, basedOn: ev.date)
            }
        } else if ev.repeatCycle == .weekly {
            // 每周：把选中的星期写回 date（保留时分秒），供周期计算用
            ev.date = dateForWeekday(weekdayPopup.indexOfSelectedItem, basedOn: ev.date)
        } else if ev.repeatCycle == .daily, sender as? NSDatePicker === dailyTimePicker {
            // 每天：时间选择器的值写回 date
            ev.date = normalizedDailyDate(dailyTimePicker.dateValue)
        }

        draft = ev
        applyDateControls(for: ev)
        applyCheckInUI(ev)
        markEdited()
    }

    // 把时间规整到当天（用真实今天作基准，只取时分秒）
    func normalizedDailyDate(_ t: Date) -> Date {
        let cal = dateCalc.solarCal
        let h = cal.component(.hour, from: t), m = cal.component(.minute, from: t), s = cal.component(.second, from: t)
        return cal.date(bySettingHour: h, minute: m, second: s, of: Date()) ?? t
    }

    // 下拉索引 0=周一…6=周日 → 设置 date 到该星期（取本周内最近的该星期）
    func dateForWeekday(_ index: Int, basedOn base: Date) -> Date {
        let cal = dateCalc.solarCal
        let targetWeekday = (index == 6) ? 1 : index + 2   // 周日=1
        var d = base
        for _ in 0..<7 {
            if cal.component(.weekday, from: d) == targetWeekday { return d }
            d = cal.date(byAdding: .day, value: 1, to: d) ?? d
        }
        return base
    }

    // 切换阳历/农历：切换日期输入控件，并把当前日期同步到对应控件
    @objc func calChanged(_ sender: Any) {
        guard !updatingForm, var ev = currentEv() else { return }
        let isLunar = calPopup.indexOfSelectedItem == 1
        ev.calendarType = isLunar ? .lunar : .solar
        draft = ev
        applyDateControls(for: ev)
        markEdited()
    }

    // 农历日期输入：解析中文农历 → 公历日期，实时显示对应公历
    @objc func lunarFieldChanged(_ sender: Any) {
        guard !updatingForm, var ev = currentEv() else { return }
        ev.calendarType = .lunar
        let yearText = lunarYearPopup.titleOfSelectedItem ?? ""
        let yearStr = yearText.replacingOccurrences(of: "年", with: "")
        let year = Int(yearStr) ?? dateCalc.solarCal.component(.year, from: Date())
        let input = lunarField.stringValue.trimmingCharacters(in: .whitespaces)
        let fullText = "\(year)年\(input)"
        if let d = dateCalc.solarDate(fromLunarText: fullText) {
            ev.date = dateCalc.solarCal.startOfDay(for: d)
            dateInfoLabel.stringValue = "对应公历 \(dateCalc.solarText(ev.date))"
            dateInfoLabel.textColor = .secondaryLabelColor
        } else {
            dateInfoLabel.stringValue = input.isEmpty ? "输入农历日期，如 七月初七" : "⚠️ 无法识别，试试 七月初七 / 八月十五 / 闰六月初一"
            dateInfoLabel.textColor = .systemOrange
        }
        draft = ev
        markEdited()
    }

    // 按周期切换日期区控件：每周=星期、每天=时间、其余=日历
    func applyDateControls(for ev: TrackItem) {
        let cal = ev.calendarType == .lunar ? dateCalc.lunarText(ev.date) : dateCalc.solarText(ev.date)
        switch ev.repeatCycle {
        case .weekly:
            dateFieldLabel.stringValue = "选择星期（每周重复）"
            dateButton.isHidden = true
            weekdayPopup.isHidden = false
            dailyTimePicker.isHidden = true
            // Calendar weekday: 周日=1…周六=7 → 下拉索引 周一=0…周日=6
            let wd = dateCalc.solarCal.component(.weekday, from: ev.date)
            let idx = (wd == 1) ? 6 : wd - 2
            weekdayPopup.selectItem(at: idx)
            dateInfoLabel.stringValue = "每周\(weekdayPopup.titleOfSelectedItem ?? "") · 周期 \(ev.repeatLabel)"
        case .daily:
            dateFieldLabel.stringValue = "选择时间（每天 00:00:00 - 23:59:59）"
            dateButton.isHidden = true
            weekdayPopup.isHidden = true
            dailyTimePicker.isHidden = false
            dailyTimePicker.dateValue = ev.date
            let f = DateFormatter(); f.timeZone = tzShanghai; f.dateFormat = "HH:mm:ss"
            dateInfoLabel.stringValue = "每天 \(f.string(from: ev.date)) · 周期 \(ev.repeatLabel)"
        default:
            dateFieldLabel.stringValue = "日期（点击选择）"
            dateButton.isHidden = false
            weekdayPopup.isHidden = true
            dailyTimePicker.isHidden = true
            dateButton.title = cal
            dateInfoLabel.stringValue = "\(ev.calendarType == .lunar ? "农历" : "阳历") \(cal) · \(ev.repeatLabel)"
        }
        dateInfoLabel.textColor = .secondaryLabelColor
    }

    // 兼容旧调用
    func applyCalendarUI(_ ev: TrackItem) { applyDateControls(for: ev) }

    // 点击日期按钮：弹出日历（阳历网格 + 农历标注）
    @objc func openCalendar(_ sender: NSButton) {
        guard let ev = currentEv() else { return }
        let picker = CalendarPicker(date: ev.date, lunarMode: ev.calendarType == .lunar)
        picker.onSelect = { [weak self] chosen in
            guard let self = self, var draftEv = self.currentEv() else { return }
            draftEv.date = dateCalc.solarCal.startOfDay(for: chosen)
            self.draft = draftEv
            self.applyDateControls(for: draftEv)
            self.updateDateInfo(draftEv)
            self.markEdited()
        }
        let pop = NSPopover()
        pop.contentViewController = picker
        pop.behavior = .transient
        pop.contentSize = NSSize(width: 360, height: 300)
        pop.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
        calendarPopover = pop
    }

    func askCustomCategory() {
        let alert = NSAlert()
        alert.messageText = "自定义类别"
        alert.informativeText = "输入一个类别名称："
        let tf = NSTextField(frame: NSRect(x: 0, y: 0, width: 220, height: 24))
        tf.placeholderString = "例如：宠物"
        alert.accessoryView = tf
        alert.addButton(withTitle: "确定"); alert.addButton(withTitle: "取消")
        if alert.runModal() == .alertFirstButtonReturn && !tf.stringValue.trimmingCharacters(in: .whitespaces).isEmpty {
            let name = tf.stringValue.trimmingCharacters(in: .whitespaces)
            customCategory = name
            if !defaultCategories.contains(name) {
                categoryPopup.insertItem(withTitle: name, at: categoryPopup.numberOfItems - 1)
            }
            categoryPopup.selectItem(withTitle: name)
            categoryChanged(categoryPopup as Any)
        } else { loadForm() }
    }

    @objc func pickSymbol(_ sender: NSButton) {
        guard var ev = currentEv() else { return }
        guard currentIconNames.indices.contains(sender.tag) else { return }
        let name = currentIconNames[sender.tag]
        ev.iconKind = .symbol
        ev.icon = name
        draft = ev
        highlightIcon(ev)
        iconPreview.image = ev.image(template: false)
        iconInfoLabel.stringValue = "图标：\(iconLabel(name))"
        markEdited()
    }
    
    @objc func uploadIcon() {
        guard Store.shared.items.indices.contains(selectedIndex) else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = "选择一张方形图片作为图标"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let src = NSImage(contentsOf: url) else { return }
        let side: CGFloat = 128
        let out = NSImage(size: NSSize(width: side, height: side))
        out.lockFocus()
        src.draw(in: NSRect(x: 0, y: 0, width: side, height: side),
                 from: NSRect(origin: .zero, size: src.size), operation: .sourceOver, fraction: 1.0)
        out.unlockFocus()
        guard let tiff = out.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else { return }
        let fname = UUID().uuidString + ".png"
        try? png.write(to: URL(fileURLWithPath: iconsDir + fname))
        guard var ev = currentEv() else { return }
        ev.iconKind = .image
        ev.icon = fname
        draft = ev
        iconPreview.image = ev.image(template: false)
        iconInfoLabel.stringValue = "自定义图片（已自动适配尺寸）"
        markEdited()
    }

    @objc func addItem() {
        let e = TrackItem(title: "新事件", icon: "star.fill", iconKind: .symbol,
                          category: "其他", date: Date(), mode: .countdown, showClock: false)
        Store.shared.items.append(e)
        Store.shared.save()
        selectedIndex = Store.shared.items.count - 1
        tableView.reloadData()
        tableView.selectRowIndexes(IndexSet(integer: selectedIndex), byExtendingSelection: false)
        loadForm(); syncBar()
    }

    @objc func delItem() {
        guard Store.shared.items.indices.contains(selectedIndex) else { return }
        if Store.shared.items.count == 1 {
            let a = NSAlert(); a.messageText = "至少保留一个事件"; a.runModal(); return
        }
        let name = Store.shared.items[selectedIndex].title
        let alert = NSAlert()
        alert.messageText = "删除「\(name)」？"
        alert.addButton(withTitle: "删除"); alert.addButton(withTitle: "取消")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let removed = Store.shared.items[selectedIndex]
        if removed.iconKind == .image { try? FileManager.default.removeItem(atPath: iconsDir + removed.icon) }
        Store.shared.items.remove(at: selectedIndex)
        if Store.shared.mainID == removed.id { Store.shared.mainID = Store.shared.items[0].id }
        Store.shared.save()
        selectedIndex = 0
        reloadAll()
    }

    let presetIntervals = [3, 5, 10, 15, 30]

    func loadRotateSettings() {
        updatingForm = true
        rotateCheck.state = Store.shared.settings.autoRotate ? .on : .off
        let v = Store.shared.settings.rotateInterval
        if let idx = presetIntervals.firstIndex(of: v) {
            intervalPopup.selectItem(at: idx)
        } else {
            intervalPopup.selectItem(at: presetIntervals.count)  // 自定义…
            intervalPopup.setTitle("\(v) 秒")
        }
        updatingForm = false
    }

    @objc func rotateChanged(_ sender: Any) {
        Store.shared.settings.autoRotate = rotateCheck.state == .on
        let idx = intervalPopup.indexOfSelectedItem
        if idx < presetIntervals.count {
            Store.shared.settings.rotateInterval = presetIntervals[idx]
        } else {
            // 自定义：弹输入框，输入 1~3600 秒
            let alert = NSAlert()
            alert.messageText = "自定义轮换间隔"
            alert.informativeText = "输入秒数（1~3600）："
            let tf = NSTextField(frame: NSRect(x: 0, y: 0, width: 100, height: 24))
            tf.stringValue = String(Store.shared.settings.rotateInterval)
            alert.accessoryView = tf
            alert.addButton(withTitle: "确定"); alert.addButton(withTitle: "取消")
            if alert.runModal() == .alertFirstButtonReturn {
                let n = Int(tf.stringValue.trimmingCharacters(in: .whitespaces)) ?? 0
                if n >= 1 && n <= 3600 {
                    Store.shared.settings.rotateInterval = n
                    intervalPopup.setTitle("\(n) 秒")
                } else {
                    let err = NSAlert(); err.messageText = "请输入 1 到 3600 之间的整数"; err.runModal()
                    intervalPopup.selectItem(at: presetIntervals.firstIndex(of: Store.shared.settings.rotateInterval) ?? 1)
                }
            } else {
                intervalPopup.selectItem(at: presetIntervals.firstIndex(of: Store.shared.settings.rotateInterval) ?? 1)
            }
        }
        Store.shared.save()
        syncBar()
    }

    // 确认提交：把草稿写回 Store 并保存、刷新菜单栏
    @objc func commitChanges() {
        guard let ev = draft, Store.shared.items.indices.contains(selectedIndex) else { return }
        Store.shared.items[selectedIndex] = ev
        if primaryCheck.state == .on { Store.shared.mainID = ev.id }
        Store.shared.save()
        draft = nil
        hasUncommitted = false
        refreshCommitState()
        tableView.reloadData()
        syncBar()
        // 短暂提示已生效
        statusLabel.stringValue = "✓ 已提交生效"
        statusLabel.textColor = .systemGreen
    }

    // 放弃修改：丢弃草稿，从 Store 恢复表单
    @objc func discardChanges() {
        draft = nil
        hasUncommitted = false
        loadForm()
    }

    // 关闭窗口时若有未提交修改，提示确认
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard hasUncommitted else { return true }
        let alert = NSAlert()
        alert.messageText = "有未提交的修改"
        alert.informativeText = "当前修改尚未提交，是否提交后再关闭？"
        alert.addButton(withTitle: "提交并关闭")
        alert.addButton(withTitle: "放弃修改")
        alert.addButton(withTitle: "取消")
        switch alert.runModal() {
        case .alertFirstButtonReturn:
            commitChanges(); return true
        case .alertSecondButtonReturn:
            discardChanges(); return true
        default:
            return false
        }
    }

    func syncBar() { (NSApp.delegate as? AppDelegate)?.bar.tick() }
}

// MARK: - NSScrollView 辅助

extension NSScrollView {
    func verticalScrollMapperValueHack() {
        if let doc = documentView { documentView = doc }
    }
}

// MARK: - 启动

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
