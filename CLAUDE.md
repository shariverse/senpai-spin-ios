# SenpaiSpin

## 全員向けの事実

<!-- AskHub のワーカーの Claude にも渡す、このリポジトリの事実（アプリの作り・決まり・ビルドで気をつけること）を書く。
     AskHub はこの節があればこの節だけを、無ければ CLAUDE.md 全体を Claude に渡す -->

- CI・リリースのワークフローは、共通リポジトリ [shilokuma-inc/app-kit](https://github.com/shilokuma-inc/app-kit) の再利用ワークフローを呼ぶ。`.github/workflows/` の呼ぶ側のファイルと SwiftLint・CodeRabbit の設定は app-kit が配るので、ここでは直さない。リポジトリごとの値は `.github/app-kit.json` に書く

### アプリの概要

**先輩スピン**（英語名 Senpai Spin）は、先輩・後輩、上司・部下、学年、年代のような立場で当たりやすさが変わる、役決めのルーレット（iOS 17 以上の iPhone / iPad）。
`docs/SPEC.md` が機能仕様の正で、実装で数値や振る舞いを変えたら同じ PR で直す。市場調査は `docs/RESEARCH.md`、v1.0.0 までの作業の一覧は Issue #3。

- **盤面の広さ＝当たりやすさ**を守る。スライスの角度は確率そのもので、細いスライスも広げない。止まる位置は盤面全体から一様な乱数で選び、その位置のスライスを結果にする（SPEC §5.1）。
- 結果を前もって決める機能・重みを隠す機能・見た目と確率を分ける機能・隠し操作・画面の収録の検知は**作らない**（審査ガイドライン 1.1.6。前身のアプリはこれで審査に落ちた）。止まり際の焦らし（ニアミスに見える動き）も入れない。
- 性別などの属性のテンプレート、下の立場ほど当たりやすい向きのテンプレートは作らない（SPEC §7.1）。
- 文言で当たった人を「負け」「罰」と呼ばず、見せ場として描く。「賭け」・bet・odds・casino・jackpot の語、カジノ風の見た目を使わない（SPEC §11）。

### 実装の決まり

- SwiftUI + `@Observable`。`ObservableObject` は使わない。Swift 6 の言語モード（Strict Concurrency）。
- モデルは `@MainActor` で、View は薄く保つ。ロジックは `Core/` の純粋関数に寄せ、乱数は `RandomNumberGenerator` を注入してテストする（テストは Swift Testing）。
- 文言は `Localizable.xcstrings` にだけ置く（日本語・英語）。
- プロジェクトはフォルダ同期グループなので、ファイルの追加・削除で pbxproj は変わらない。
- スピン・演出・音・共有画像などは、前身のアプリ（`shariverse/deki-roulette-ios`。審査に落ちて開発を止めた）のコードを移して使う。
  移すときは、等分の盤面を前提にした計算（`360 / count`）を、重みに応じた境目の角度（`SliceLayout`）で計算するように直す。指定・印・ステルスに関わるコード（`targetId` / `firstId` / `lastId`、`MarkVisibility`、`ScreenCaptureMonitor`、`SpinTease`）は持ち込まない。

### ビルドとテスト

```bash
xcodebuild -project SenpaiSpin.xcodeproj -scheme SenpaiSpin -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
xcodebuild -project SenpaiSpin.xcodeproj -scheme SenpaiSpin -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:SenpaiSpinTests test
```

## 人のセッション向けの手順

<!-- 人の Claude Code のセッションだけが使う手順を書く -->
