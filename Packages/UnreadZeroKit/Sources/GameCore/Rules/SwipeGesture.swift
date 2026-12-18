/// 「払う」の判定。しきい値のある指の解釈はここに置き、Mac のテストで確かめられるようにする。
public enum SwipeGesture {
    /// 指を離したとき、行が消えるだけ払われたか。向きは問わない。
    public static func commits(translation: Double, rowWidth: Double, feel: Tuning.Feel) -> Bool {
        rowWidth > 0 && abs(translation) >= rowWidth * feel.swipeCommitDistance
    }
}
