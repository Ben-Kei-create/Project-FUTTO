# FUTTO — 分子の旅

温度を操作し、粒子の表示と相にちなんだ演出を観察する2D教材。温度は外部指定で、粒子の画面速度は実測の分子速度ではありません。物質・圧力・量子効果・相転移・熱伝達を定量的に再現するシミュレーターではありません。273.15 Kと373.15 Kは標準気圧付近の水を参考にした演出境界です。極端な高温のステージでは表示速度を上限付きにします。

## 起動

Xcode 16以降、iOS 17以降、XcodeGen 2.44.1 を使用。
```sh
xcodegen generate --spec project.yml
open FUTTO.xcodeproj
```

FUTTOスキームを選択し、Simulatorで起動。Teamと配信用Bundle IDは未確認です。TestでステージJSON・参考境界値・表示速度を確認できます。
初期P0ではステージの安定ID・次ステージの開放、極端な温度の表示、モーション・ハプティクスの開始停止、データ・教材文言の主要な訂正を行いました。100ステージの教材全件監修、物理モデルの検証、実機センサー・効果音・操作導線の検証は別途必要です。

## 実験記録と温度の操作（第2段階）

開始時・終了時の設定温度、ステージ、日時を端末内に最大100件保存します。途中の最高温度の記録や実測値ではありません。設定温度は0 Kからプランク温度相当の表示上限まで、ドラッグゲージは15,000 Kまでです。微調整（±10 K）と開始温度に戻す操作もあります。リセットは従来の進捗と記録の両方を削除します。

教材の重点訂正：冷凍庫の温度は[FoodSafety.gov](https://www.foodsafety.gov/food-safety-charts/cold-food-storage-charts)、深海水温は[NOAA](https://oceanexplorer.noaa.gov/ocean-fact/temp-vary/)、日最高気温の定義は[気象庁](https://www.jma.go.jp/jma/kishou/know/yougo_hp/kion.html)、宇宙背景放射は[NASA COBE/FIRAS](https://lambda.gsfc.nasa.gov/product/cobe/firas_overview.html)、プランク温度の値は[NIST CODATA](https://physics.nist.gov/cgi-bin/cuu/Value?plktmp)、PCR伸長とアニーリングは[酵素メーカーの資料](https://www.thermofisher.com/jp/ja/home/references/protocols/nucleic-acid-amplification-and-expression-profiling/pcr-protocol/superfi-pcr-protocol.html)を参照。核融合温度を一律な閾値として扱わず、世界記録や未実証の最高温度の断定も除きました。全100件の監修は継続課題です。

前回CIのrun 52634057215は失敗で、実行ログが確認できないためコンパイルの成否は不明です。この段階ではCI設定の推測修正はせず、記録の上限・破損・旧キー移行テストを追加しました。実機およびXcodeによる確認は別途必要です。
