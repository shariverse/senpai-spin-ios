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
- 文言は `Localizable.xcstrings` にだけ置く（日本語・英語）。ホーム画面のアイコンの下のアプリ名は、`Info.plist` の `CFBundleDisplayName`（英語の Senpai Spin）と
  `InfoPlist.xcstrings`（日本語の先輩スピン）。英語は元の言語なので `en.lproj/InfoPlist.strings` は作られず、Info.plist の値をそのまま使う（`InfoPlistTests`）。
  写真への追加の許可の文（`NSPhotoLibraryAddUsageDescription`）も同じ置き方。無いと共有シートに「画像を保存」が出ない（SPEC §9.4）。
- プロジェクトはフォルダ同期グループなので、ファイルの追加・削除で pbxproj は変わらない。
- スピン・演出・音・共有画像などは、前身のアプリ（`shariverse/deki-roulette-ios`。審査に落ちて開発を止めた）のコードを移して使う。
  移すときは、等分の盤面を前提にした計算（`360 / count`）を、重みに応じた境目の角度（`SliceLayout`）で計算するように直す。指定・印・ステルスに関わるコード（`targetId` / `firstId` / `lastId`、`MarkVisibility`、`ScreenCaptureMonitor`、`SpinTease`）は持ち込まない。
- 既定のアクター隔離は MainActor（アプリとテストのターゲット）。テストの引数に渡すファイル直下の定数は `nonisolated` を付ける。

### 配色と書体

- 配色・書体は `Design/Theme.swift` のトークンから引き、View に色や書体を直接書かない。見た目は「明るく軽い、職場や部活の集まりのノリ」で、金・紫の暗い地・電飾のようなカジノ風の配色は使わない。
- 色は `Color(light:dark:)` の 2 値で、外観のモード（`AppearanceMode`。自動 / ライト / ダーク、既定は自動。`@AppStorage(Config.appearanceModeKey)`）がアプリの根の `appAppearance(_:)` で決める。
  地は `paper`、カード・入力欄は `card`、線は `line`、本文は `ink`、補助の文字は `subInk`。
- 朱色（`shu`）はスピンのボタンと「決まり」の印の塗りだけに使う（文字は `onShu`。地の上の朱色の文字は `shuText`）。
- 立場の色（`tierColors`。上の段から 6 色、`Theme.tierColor(rank:)`）は、同じ立場の人を同じ色で塗り、スライスの間を `wheelSeparator` の線で分ける。色は立場の見分けにだけ使い、重みの大小を表さない。上に置く文字は `onTier`。
- 盤面のテーマ（`WheelTheme`。Pro）は、アプリの根が `Environment` の `wheelTheme` に入れて配る（Pro でなければ標準）。立場の色を使う View は
  `@Environment(\.wheelTheme)` を読んで `Theme.tierColor(rank:theme:)` / `sliceColor(rank:indexInTier:theme:)` に渡す。共有画像・動画を焼くときも同じ値を入れる。
- 盤面・立場の色・朱色の塗りは外観で変えない（共有画像・共有動画と同じ見た目にするため）。追加した配色は `ThemeContrastTests` でコントラスト比を確かめる（文字は 4.5:1 以上）。
- 書体は同梱の Zen Maru Gothic（SIL OFL 1.1。`Resources/Fonts` の Regular / Bold / Black とライセンス文。改変せずに置き、`Info.plist` の `UIAppFonts` で登録）。
  テキストスタイルは `Theme.Typography.font(_:weight:)`（Dynamic Type に追従）、盤面・共有画像は `fixed(size:weight:)`、UIKit で描く文字は `uiFont(size:weight:)`。
  太さはフェイスで出すので `.weight(_:)` / `.bold()` を掛けない。アプリの根の `appTypography()` で `.font` を持たない文字も同梱の書体にする。`.fontDesign(.rounded)` を同梱の書体の上の環境に置かない。

### 盤面とスピン

- 盤面（`Features/Wheel/WheelView.swift`）は 12 時を 0 度・時計回り。スライスの角度は `SliceLayout`（重みに比例）から引き、等分を前提にしない。
  塗りは `Theme.sliceColor(rank:indexInTier:)`（同じ立場の中で 1 つおきに明るい色）で、スライスの間は `wheelSeparator` の線。
- ラベルは `WheelLabel.placement(sweep:radius:diameter:)` がスライスごとに文字の大きさと置く範囲を決める（細いスライスは外側に寄せて小さく、`minFontSize` 未満なら省く）。長さは View の `lineLimit(1)` と末尾の省略で実際の字幅に合わせて切る。
- スピンは `HomeModel.beginSpin` が `RouletteMath.draw` で行き先の累積回転角と結果を決め、View が
  `withAnimation(Theme.spinAnimation(model.motion)) { model.rotation = next } completion: { model.finishSpin() }` で回す。結果は開始時に決まり、完了で表に出す。
  完了のコールバックが来ないとき向けに、動きの長さ + `Config.spinFallbackMargin` 秒の保険のタイマーを持つ。「視差効果を減らす」では回さずに角度だけ書き、`Config.reducedMotionSpinDuration` 後に結果を出す。
- 境目を越える時刻（回転音・触覚の刻み）は `SpinMotion.boundaryCrossings(layout:minInterval:)` で、`SliceLayout.crossingRotations` を曲線の逆関数で時刻に直す。
- 回転音は `HomeModel.beginSpin` が求めた `clickTimes` を、`SpinSoundPlayer` が 1 本の波形（`ClickTrack`）に焼いて一度に流す（1 発ずつタイマーで鳴らすとリズムが揺れる）。
  決まり音は結果が出たとき（`onChange(of: model.outcome)`）に鳴らし、「視差効果を減らす」でも鳴らす。`AVAudioSession` は `.ambient`（消音スイッチに従う）。
  触覚は `sensoryFeedback` で、回し始め・境目ごと（`boundaryTick` を `TickScheduler` で刻む）・止まったとき。効果音・触覚の ON / OFF は `@AppStorage(Config.soundEnabledKey / hapticsEnabledKey)`（既定は ON）。
  音源（`Resources/Sounds` の `click.wav` / `chime.wav`）は前身のアプリの `scripts/make-click-sound.swift` / `make-chime-sound.swift` で作ったもの（スクリプトは移していない）。
- 指で回す操作は `WheelView` の `drag`（`WheelDragHandlers`）が受け、`HomeScreen` が `dragRotation`（補間しないトランザクション）で追従させ、離したら `model.rotate(by:)` で取り込んでから
  `FlickSpin.spin` ならスピン（`releaseVelocity` で回り始めの速さを指につなぐ）、そうでなければ `model.beginCoast`（`FlickCoast`。抽選しない）。惰性の途中で触れたら `model.stopCoast()`。
  結果のあとに指で動かしたら `highlightDismissed` で強調だけ外し、共有画像・動画は `resultRotation`（止まったときの角度）で描く。
- 結果の演出（SPEC §5.3）は、紙吹雪（`ConfettiView`。粒は `Core/Confetti.swift` の閉じた式で、種から `SplitMix64` で引く。毎フレームの積み上げはしない）と
  「決定」のはんこ（`ResultStamp`）。どちらも `Features/Home/ResultEffects.swift`。`HomeScreen` が `onChange(of: model.outcome)` で結果が出た瞬間に紙吹雪を始め、
  `Confetti.duration` 秒で消す。ON / OFF は `@AppStorage(Config.effectsEnabledKey)`（既定は ON）で、「視差効果を減らす」では紙吹雪を出さず、はんこは動かさない。
  共有画像のはんこは設定に依らず押す。演出の View は触れた操作を受けず、読み上げから外す。
- バナー広告（SPEC §10.2）は Google Mobile Ads SDK（Swift Package Manager）。シートの `List` に `bannerAdInset()`（`Features/Ads/BannerAd.swift`）を付けて下に置き、
  出すかは `AdPolicy.showsBanner`（`Core/AdPolicy.swift`。広告を出す利用者か = `servesAds`（Pro・撮影モード・広告ユニット ID が無いときは出さない）と、広告の同意の `canRequestAds`）で決める。
  広告の同意は `AdConsent`（`Features/Ads/AdConsent.swift`。Google の UMP）で、アプリの根が起動のたびに、Pro の状態を読んだあと `servesAds` の利用者にだけ `gatherIfNeeded()` を呼ぶ
  （同意が要る地域でだけ同意の画面が出る。AdMob の画面に GDPR のメッセージが無いと出ない）。設定の「広告のプライバシー設定」は `AdPolicy.showsPrivacyOptions` の利用者にだけ出す。
  Debug ビルドは `-ump-debug-eea` を付けて起動すると EEA にいるものとして確かめられる。SDK はバナーを初めて出すときに `AdsSetup.startIfNeeded()` で始め、
  広告の内容の上限を G にする。リクエストは `npa=1`（個人に合わせない広告）だけで、ATT は求めない（`NSUserTrackingUsageDescription` を持たない）。
  AdMob のアプリ ID と広告ユニット ID は xcconfig の `GAD_APPLICATION_IDENTIFIER` / `GAD_BANNER_UNIT_ID` を Info.plist で読む。Debug は Google のテスト用の ID で、Release は本番の ID にする。
- 立場と参加者の編集は `Roster` の mutating な関数（`Core/RosterEditing.swift`。上限・下限・名前の長さはここで守る）で、`HomeModel` の編集の関数は回っている間は何もせず、変えたら表示中の結果を消して `RosterStore`（`UserDefaults` に JSON）へ保存する。
  テンプレートは `RosterTemplate`（立場の文言の鍵と人数）。選び直してもお題は残す。
- ホーム画面は `List`（先頭の Section に題名・盤面・結果・スピンのボタン、その下に立場ごとの Section）。行のスワイプで参加者を消す。名前の入力欄は行の中に文字を持ち、20 文字に切ってからモデルに渡す。
- 盤面の上のルールの 1 文（`RuleCapsule`。中身は `Roster.ruleKind`、文は `L10n.ruleSentence`）を押すと、立場ごとの内訳（`Roster.tierShares`。% だけで重みの数値は出さない）のシートを出す。
  向き・差のつけ方を変えると表示中の結果を消し、お題は消さない（盤面が変わらないため）。英語では「当たりやすさ」を Chances と呼び、odds は使わない。
- 設定画面（`Features/Settings/SettingsSheet.swift`）はホーム画面のバーの歯車から開く。効果音・触覚・外観は `@AppStorage` で、ホーム画面・アプリの根と同じ鍵・既定値で持つ。
  著作権表示（`CopyrightNoticeView`）は設定画面に置く（消さない）。ライセンスの全文は原文の語句のまま、段落の中の改行だけを `LicenseText.reflow` でつないで出す。
- 名前を付けたグループ（`SavedGroup`）は `GroupsModel` が持ち、`GroupStore`（`UserDefaults` に JSON の配列）へ保存する。上限は `GroupLimit`（無料は `Config.freeGroupLimit`、`GroupsModel.isPro` なら上限なし）。読み込みは `HomeModel.load(_:)`。
- 共有画像（`Features/Share/ShareCard.swift` の `ShareCardView`）は 1080 × 1350 を `ShareImageRenderer` が `colorScheme` を `.light`・`scale = 1` で焼く（外観のモードに依らない）。
  ホーム画面が結果が出て止まってから `.task(id:)` で焼き、前回の人を縮めて盤面が変わったら焼き直す。共有シートには画像と本文を別々の項目（`ShareItem`）で渡す。
  共有の型（`ShareItem` / `ShareImageFile`）は共有シートが別のスレッドから書き出すので `nonisolated` にする。
- 共有動画（`Features/Share/ShareVideo.swift`）は、部品を先に画像に焼き（`ShareVideoLayers`。MainActor）、コマの値（`ShareVideoTimeline.frames`）を先に求めて、
  `ShareVideoWriter.write`（`@concurrent`。メインスレッドの外）が盤面の画像を回して重ね、AVAssetWriter で H.264・AAC の mp4 に書き出す。音は `ShareVideoAudio.mix`。
  盤面は画面で止まった角度（`HomeModel.rotation`）で止まるよう、`lastSpinDistance` だけさかのぼって回す。できたら `ActivityPresenter` で共有シートを開く。
- Pro（`Features/Pro`）は `ProStore`（StoreKit 2。`@Observable`）をアプリの根で 1 つ作り、`environment` で配る。`isPro` を `GroupsModel.isPro` に写す（グループの上限）。
  広告・盤面のテーマも `ProStore.isPro` で判定する。手元とテストでは、スキームがリポジトリ直下の `SenpaiSpin.storekit` を読む。購入の流れは単体テストの中では確認の画面が出せず待ち続けるので、テストは商品の読み込みまで。
- 文言に賭け・負け・罰などの語を使わない（SPEC §11）。`ForbiddenWordsTests` が両方の言語のすべての文言で確かめる。
- iPhone は縦向きだけ（盤面とスピンのボタンを 1 画面に収めるため）。iPad は全向き。
- UI テストは保存しない撮影モード（`-screenshot-demo -screenshot-scene home`）で起動する。`List` は画面外の行を作らないので、スワイプしてから探す。
- 文言は `L10n`（`Localization/L10n.swift`）から鍵で引き、鍵を足したら `Localizable.xcstrings` に英語と日本語の値を足して `L10n.keys` にも足す（`L10nTests`）。

### ビルドとテスト

```bash
xcodebuild -project SenpaiSpin.xcodeproj -scheme SenpaiSpin -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
xcodebuild -project SenpaiSpin.xcodeproj -scheme SenpaiSpin -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:SenpaiSpinTests test
```

```bash
swift scripts/make-icon.swift --candidates <出力先>  # アプリアイコンの案（32 案と一覧）を書き出す。アプリには入れない
swift scripts/make-icon-senpai.swift <出力先>  # アイコンの案の第 2 弾（33〜44。ネクタイなどの先輩らしい装い＋格好いい配色、文字なし）と一覧
swift scripts/make-icon-senpai.swift --app-icon SenpaiSpin/Assets.xcassets/AppIcon.appiconset/AppIcon.png  # アプリのアイコン（案 35。ネクタイが針）を書き出す。App Store のアイコンはアルファを持てないので、アルファ無しの PNG にする
```

## 人のセッション向けの手順

<!-- 人の Claude Code のセッションだけが使う手順を書く -->
