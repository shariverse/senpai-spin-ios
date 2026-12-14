# 市場調査（2026-12-15）

先輩スピンの企画のために、2026-12-15 に行った調査のまとめ。評価・件数は確認日の値で、第三者の推定値には「推定」と付ける。
仕様は [SPEC.md](SPEC.md)。

## 1. 企画への示唆

1. **立場で確率が変わるルーレットは、日本にも英語圏にも見つからなかった。** 重み付きの盤面はありふれているが、重みはどれも項目ごとの数値。立場の考え方は、日本の傾斜割り勘の計算アプリにしか無い（§4）。
2. **「見える重み」は差別化になる。** 大手にも重みを隠して均等に見せる機能がある一方、確率を見せることを売りにするアプリ（Decide Now!、ぐるりん）も出ている。英語圏のレビューには「仕組まれている」という不満がある（§2・§3）。
3. **重みや基本機能を課金の壁に入れると強く嫌われる。** 収益の標準は「広告＋広告削除の買い切り」（§2・§3）。
4. **大ヒットではなく、長く使われる型の分野。** 英語圏の上位 2 本は評価 9〜10 万件だが、無料ランキングの上位 100 にルーレットのアプリは無い（§3）。
5. **奢り・傾斜割り勘の分野は 2025 年以降に参入が急増しているが、定番は無い**（評価が数件の個人アプリばかり）（§2）。
6. **「上司・先輩が多めに払う」は多数派の感覚。** 一方で上の世代も負担を感じていて、重くなる本人が納得して回す形が良い（§5）。
7. **払う役は「負け」ではなく「見せ場」として描く。** 男気ジャンケンは「負けた人が払う」案を「イジメに見える」と止められ、「勝った人が払える」形にした（§5）。
8. **英語圏では先輩・上司が奢る習慣は弱い。** 英語版では「前回払った人」「役割」など文化によらない立場を前に出す（§5）。
9. **審査の分かれ目は年齢制限の質問票。** 個人のアカウントは擬似ギャンブルのアプリを出せない。「ルーレット」という語だけで落ちる根拠は見つからなかった（§6）。

## 2. 日本の競合（日本の App Store）

### 2.1 定番のルーレット・くじ引き

| アプリ | 評価（件数） | 収益の形 | 重み |
|---|---|---|---|
| [ルーレット!](https://apps.apple.com/jp/app/id1405862584) | 4.6（54,999） | 広告（レビューに「広告が多い」） | 比率 9 段階 |
| [るーれっと](https://apps.apple.com/jp/app/id1573133915) | 4.7（46,654） | 広告＋月 ¥200・年 ¥980・買い切り ¥2,000 | 比率 |
| [迷った時のルーレット](https://apps.apple.com/jp/app/id1088626624) | 4.4（46,571） | 無料（最終更新 2016 年） | 比率 |
| [ふつうのルーレット](https://apps.apple.com/jp/app/id1476404311) | 4.7（4,213） | 広告＋広告非表示 ¥300 | 投票数。当選確率を表示 |
| [即決ルーレット](https://apps.apple.com/jp/app/id1516442179) | 4.6（1,307） | 広告＋広告削除 ¥300 | 比率。範囲が広がる |
| [Tiny Decisions](https://apps.apple.com/jp/app/id1338769645) | 4.6（731） | 広告＋サブスク・買い切り | 重み。「重みを非表示」もある |
| [くじ引きメーカー](https://apps.apple.com/jp/app/id1661386123) | 4.4（69） | 広告＋Pro（買い切り） | 重み。区画の大きさに出る（Pro） |
| [Decide Now!](https://apps.apple.com/jp/app/id383718755) | 4.5（19） | ¥300 の買い切り、広告なし | ×0.25〜×10。扇形が大きくなる |

罰ゲームや役決めのテンプレートを内蔵した定番アプリは見つからなかった。

### 2.2 結果を操作できる系（配信中）

[インチキルーレット](https://apps.apple.com/jp/app/id1666018138)（4.0・220 件）、[あのルーレット](https://apps.apple.com/jp/app/id6736842060)（「八百長設定」。12+ で擬似ギャンブルを申告）、[ルーレットSS](https://apps.apple.com/jp/app/id1638657043)、[いかさまルーレット](https://apps.apple.com/jp/app/id1543736011)、[偏りルーレット](https://apps.apple.com/jp/app/id6450523479)、[チートルーレット](https://apps.apple.com/jp/app/id6761591227)。
審査の判断は一貫していないので、前例があっても通る保証にはならない。逆に公平さを売りにする [ぐるりん：イカサマできないルーレット](https://apps.apple.com/jp/app/id6835688893)（2026-11）も出ている。

### 2.3 奢り・支払い・傾斜割り勘

- 奢り・支払い: [ルーレット de お会計](https://apps.apple.com/jp/app/id6840869907)（止まったマスの % を払う）、[くじモア](https://apps.apple.com/jp/app/id6773243480)（順位別傾斜）、[Who Pais](https://apps.apple.com/jp/app/id1536553028) など。どれも評価が数件。
- 傾斜割り勘: [傾斜が楽ちん](https://apps.apple.com/jp/app/id6757268488)（役職ごとの倍率と人数）、[飲み会精算](https://apps.apple.com/jp/app/id6827124927)（部長 1.5・課長 1.3・一般 1.0・新人 0.7）、[忖度割り勘](https://apps.apple.com/jp/app/id6748628455)、[端数どうする？？](https://apps.apple.com/jp/app/id6775199729)。UI はどれも「役職名＋倍率」で、円グラフで比を見せるものは無い。
- 「奢り」「誰が払う」「傾斜割り勘」の検索の上位 20 本は、ほとんどが 2025 年以降の公開で評価 10 件未満。

## 3. 英語圏の競合（米国の App Store・Web）

| アプリ | 評価（件数） | 収益の形 | 重み |
|---|---|---|---|
| [Spin The Wheel - Random Picker](https://apps.apple.com/us/app/id1467343690) | 4.87（99,136） | 広告、$6.99 の買い切り | 1/50x〜50x |
| [Tiny Decisions](https://apps.apple.com/us/app/id1338769645) | 4.71（89,999） | 広告、$1.99/月・$9.99/年・買い切り | 重み。**隠せる** |
| [Chooser!](https://apps.apple.com/us/app/id1275945156) | 4.49（39,145） | 週額のサブスク | 無し（指で選ぶ） |
| [Wheel +](https://apps.apple.com/us/app/id1573133915) | 4.79（12,034） | 広告、サブスク・買い切り | 重み。13+（Simulated Gambling） |
| [Decide Now!](https://apps.apple.com/us/app/id383718755) | 4.75（734） | $1.99 の有料 | 「the wheel always shows the true chances」 |
| [LifeSpin](https://apps.apple.com/us/app/id6757314565) | — | $2.99/年 | **Hidden Weights** |

- Web: [Wheel of Names](https://wheelofnames.com/faq) は 2026 年の回転が約 4.6 億回、月約 3,100 万訪問（推定、[Semrush](https://www.semrush.com/website/wheelofnames.com/overview/)）。広告だけ。[Picker Wheel](https://pickerwheel.com/) は重みに比例して広さが変わる。
- 推定（[AppGoblin](https://appgoblin.info/apps/1338769645)）: Tiny Decisions は累計約 3,090 万インストール・月 130 万人。推定元によって 1 桁以上違うので目安にとどめる。
- 誰が払うかを決めるアプリ: [Who Pays the Bill](https://apps.apple.com/us/app/id6806661490)（食べた額でスライスが広がり、% を事前に表示）が最も近い。どれも評価はほぼ 0 件で、ギャンブル扱いの 17+ は無い。
- レビューの不満: 基本機能の課金・週額のサブスク（Chooser! は ★3 以下の多くが課金への不満）、**重みが有料**、スピンの前の広告、「仕組まれている」という疑い。

## 4. 立場・関係性で確率が変わるルーレット

**日本にも英語圏にも見つからなかった。**

- 試した検索語（日本の App Store）: 「上司 部下 ルーレット」「先輩 後輩 ルーレット」「年齢 ルーレット」「立場 ルーレット」（どれも 0 件）、「学年 ルーレット」「傾斜 ルーレット」「重み ルーレット」「おごり ルーレット」「割り勘 ルーレット」「誰が払う」ほか。約 400 本の説明文から立場の語を含むものも読んだ。
- 試した検索語（英語）: "weighted wheel" "who pays" "credit card roulette" "fair picker" "seniority" ほか。
- 近いもの: 当たった回数が少ない人ほど当たりやすい [記録型指名ルーレット](https://apps.apple.com/jp/app/id6835040623)、前回の担当者を避ける [当番決め](https://apps.apple.com/jp/app/id6797401879)、教室の Fair mode（回数の少ない生徒から選ぶ）。

## 5. 利用者のニーズと文化

- 職場の飲み会で「上司・先輩が多めに出すべき」56.2%、「全額おごるべき」13.2%、「割り勘でよい」28.0%（[マイナビ学生の窓口](https://gakumado.mynavi.jp/freshers/articles/13896)、社会人 386 人、2018 年）。
- 飲み会の「費用負担が大きい」は 50 代で 72.0%、20 代で 35.0%（[@DIME](https://dime.jp/genre/2071051/)、会社員 360 人、2025 年 12 月）。
- 理想の分け方は、お酒を飲む人で「飲んだ人が多めに払う（ざっくり調整）」45.7% が最多（[@DIME](https://dime.jp/genre/2032792/)、ホットペッパーグルメ外食総研、2025 年 6 月）。
- 「デートや食事のお金は男性が負担すべき」に同意は男性 37.3%・女性 22.1%（[内閣府](https://www.gender.go.jp/public/kyodosankaku/2021/202110/202110_02.html)、令和 3 年度）。「奢り奢られ論争」はたびたび炎上している（[週刊女性PRIME](https://www.jprime.jp/articles/-/27609)）。→ 性別のテンプレートは置かない。
- 男気ジャンケンは「負けた人が払う」案を「イジメに見える」と止められ、「勝った人が払える」形にした（[PRESIDENT Online](https://president.jp/articles/-/73727)）。→ 当たった人を見せ場として描く。
- 「奢りじゃんけん」系の動画は人気 YouTuber で数百万回再生（2026-12-15 の検索結果の表示）。主流はじゃんけんで、ルーレットは少数派。
- パワハラは「優越的な関係を背景に」した言動（[厚生労働省](https://no-harassment.mhlw.go.jp/foundation/harassment_list/power-hara/)）。→ 下の立場に負担を寄せるテンプレートは作らない。
- 英語圏はグループの会計で「自分の注文分」41%・「均等割り」41%（[GOBankingRates](https://www.gobankingrates.com/?p=1126771)）。[credit card roulette](https://en.wikipedia.org/wiki/Credit_card_roulette) は全員同じ確率。韓国は年長者が払う文化が残り、日本に近い（[Korea JoongAng Daily](https://www.koreajoongangdaily.com/business/why-ill-get-it-my-treat-its-on-me/10960806)）。

## 6. 審査と法律

- [審査ガイドライン](https://developer.apple.com/app-store/review/guidelines/)（2026-10-16 版）:
  - 1.1.6: "trick/joke functionality … Stating that the app is "for entertainment purposes" won't overcome this guideline."
  - 1.1.1: 性別などに関する差別的な内容。
  - 4.3(b): 似たアプリが多い分野は、意味のある違いが無ければ受け付けない。
  - 5.1.1(ix): 規制の厳しい分野（gambling など）は法人が出す。
- 個人のアカウントの擬似ギャンブルのアプリは、2018-08 から審査の通知文で受け付けていない（[MacRumors](https://www.macrumors.com/2018/08/09/apps-caught-up-in-app-store-ban-gambling-apps/)）。擬似ギャンブルの定義は "Betting or wagering without using real money …"（[年齢制限の定義](https://developer.apple.com/help/app-store-connect/reference/age-ratings-values-and-definitions/)）。
- 年齢制限の質問票: 2025-07 に 13+・16+・18+ が加わった（[Apple](https://developer.apple.com/news/?id=ks775ehf)）。2026-11 の質問の追加で、すべてのアプリの回答期限は 2027-01-12（[Apple](https://developer.apple.com/news/?id=yxkh08us)）。
- サイコロのアプリが 2.3.6 で擬似ギャンブルを求められ、審査メモで説明して通った例がある（[Developer Forums](https://developer.apple.com/forums/thread/662141)）。
- 刑法 185 条は「一時の娯楽に供する物を賭けたにとどまるときは、この限りでない」（[e-Gov](https://laws.e-gov.go.jp/law/140AC0000000045)）。その場の飲食の負担は例外に当たる可能性が高いとされる（判例は解説サイトからの二次情報）。アプリは現金を賭ける使い方を勧めない。
- 景品・アプリ内通貨を持たない限り、景品表示法・資金決済法は関係しない（[景品表示法](https://laws.e-gov.go.jp/law/337AC0000000134)・[資金決済法](https://laws.e-gov.go.jp/law/421AC0000000059)）。
