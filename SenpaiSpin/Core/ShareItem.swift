import Foundation

/// 「共有」で共有シートに渡す 1 つの項目。画像と本文を別々の項目にして渡す（本文を画像に添えるだけだと、
/// 「メモ」など添えた本文を読まない共有先に画像しか届かない）。前身のアプリの仕組み。画像の型は呼び出し側が決める（View では `ShareImageFile`）。
nonisolated enum ShareItem<Image> {
    /// 結果の画像（PNG）。
    case image(Image)
    /// 共有の本文（ハッシュタグ入り）。
    case text(String)

    /// 共有シートに渡す項目の並び。画像があれば画像・本文の順の 2 つ、無ければ本文だけ。
    static func items(image: Image?, text: String) -> [ShareItem] {
        guard let image else { return [.text(text)] }
        return [.image(image), .text(text)]
    }
}

extension ShareItem: Sendable where Image: Sendable {}
