/// 画面に出す数字の書式。端末の地域設定に左右されず、どこでも同じ文字列になる。
public enum CountFormat {
    /// 3 桁ごとにカンマを入れる（1000000000 → "1,000,000,000"）。
    public static func grouped(_ value: Int) -> String {
        let digits = String(value.magnitude)
        var result = ""
        for (offset, digit) in digits.enumerated() {
            if offset > 0, (digits.count - offset).isMultiple(of: 3) {
                result.append(",")
            }
            result.append(digit)
        }
        return value < 0 ? "-" + result : result
    }

    /// 空き容量。1000 倍ごとに KB → MB → GB → TB と単位が上がる。
    ///
    /// KB は整数、それより上は小数 1 桁。持っている量より多く見せないよう、切り捨てる。
    public static func storage(kilobytes: Int) -> String {
        let units = ["KB", "MB", "GB", "TB"]
        var unitIndex = 0
        var divisor = 1
        while unitIndex < units.count - 1, kilobytes / divisor >= 1_000 {
            divisor *= 1_000
            unitIndex += 1
        }
        if unitIndex == 0 {
            return "\(grouped(kilobytes)) KB"
        }
        let tenths = kilobytes / (divisor / 10)
        return "\(grouped(tenths / 10)).\(tenths % 10) \(units[unitIndex])"
    }
}
