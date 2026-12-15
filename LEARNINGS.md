# LEARNINGS — senpai-spin-ios 固有の知見

このリポジトリだけで通じる知見を書く。全リポジトリ共通の知見は `~/.agents/LEARNINGS.md` に書く。
PC 固有の値（ローカルパス・Simulator の UDID・ユーザー名）と秘密情報は書かない。

## SwiftLint

- `identifier_name` は小文字の英字で始まる名前しか通さないので、Swift Testing のテスト関数に日本語の名前を付けられない。`@Test("日本語の説明") func englishName()` の形にする（2026-12-15）
- Xcode のビルドでは SwiftLint は Build Tool Plugin の警告として出るだけで、CI は `swiftlint lint --strict` で警告もエラーにする。手元では、一度ビルドした DerivedData の `SourcePackages/artifacts/swiftlintplugins/SwiftLintBinary/SwiftLintBinary.artifactbundle/macos/swiftlint` で `lint --strict` を流してから push する（2026-12-15）
- よく引っかかる規則: `empty_count`（`count > 0` ではなく `!isEmpty`、件数の下限は `count >= 1`）、`large_tuple`（3 要素以上のタプルは型にする）、`trailing_comma`（配列の末尾のカンマを書かない）、`implicit_return`（1 式の本体に `return` を書かない）（2026-12-15）

## レビュー

- shariverse の組織には CodeRabbit が入っていないので、PR にレビューは付かない。CI が通り、セルフレビューに必須（`must-badge`）の指摘が無ければマージする（2026-12-15）

## Swift のコンパイラ

- `@MainActor` の `@Observable` のモデルのメソッドを、`Binding(get: …, set: model.setDirection)` のように関数としてそのまま渡すと、Xcode 26.6 の Swift のコンパイラが IR の生成で落ちる（`report_at_maximum_capacity`。エラーの行は出ず `Command SwiftCompile failed`）。`set: { model.setDirection($0) }` とクロージャで包む（2026-12-15。既定の隔離が MainActor・`NonisolatedNonsendingByDefault` の設定）
- `xcodebuild build-for-testing` が失敗しても、続けて流した `test-without-building` は前のビルドで動いて成功を返す。ビルドの終了コードを見てから次に進む（2026-12-15）

## UI テスト

- ホーム画面は `List` なので、画面の外の行は作られず、`waitForExistence` で見つからない。バーにボタンを足すなどで内容がずれると、前は見えていた行が画面の外に出ることがある。スワイプしてから探す（`scrollTo`）（2026-12-15）
- SwiftUI の `.alert` に置いたボタンは、XCUITest で同じ識別子の要素が入れ子で 2 つ見つかり、`tap()` が「Multiple matching elements」で失敗する。`.firstMatch` で押す（2026-12-15）
- 起動テスト（`SenpaiSpinUITestsLaunchTests`）は外観と向きを変えて流すので、手元で流すと Simulator がダークや横向きのまま残る。手元では `-only-testing:SenpaiSpinUITests/SenpaiSpinUITests` に絞り、残ったら Simulator を再起動する（2026-12-15）
