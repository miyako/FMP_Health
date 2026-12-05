# Port mapping — FileMaker 0116「健康管理」→ 4D 21.2 LTS

原典（`Source/健康管理.fmp12`、リポジトリには含めていません）の構造と、この 4D
プロジェクトの対応表です。フィールド名・スクリプト名は原典の表記のまま引用しています。

## テーブル

| FileMaker | 4D データクラス | 備考 |
| --- | --- | --- |
| `person`（会員） | `Persons` | `ID`, `fmId`, `name`, `gender`, `heightCm`。名前の全角スペースは原典どおり保持 |
| `log`（測定ログ） | `Measurements` | `ID`, `fmId`, `personID`, `measuredOn`, `temperature`, `weight`, `bodyFat`, `note` |
| `systemDefault`（設定） | `Settings` | `ID`, `fmId`, `systemTitle`, `companyName`, `updateLog`, `logo` |
| `gSystem`（グローバル） | なし | グローバルフィールドは 4D の `Settings` 実体＋メソッド引数に置き換え |

### フィールド対応

`log`

| FileMaker | 4D | 変換 |
| --- | --- | --- |
| `主キー` | `ID` | 連番。`fmId` に元の UUID を残す |
| `fkeyPerson` | `personID` | `Measurements.person` リレーション（`Persons.measurements`） |
| `測定日` | `measuredOn` | Date。起動時に「最終日＝本日」へ平行移動 |
| `体温` / `体重` / `体脂肪率` | `temperature` / `weight` / `bodyFat` | Real |
| `メモ` | `note` | 原典で入力があるのは 2 件のみ |
| `作成/修正情報タイムスタンプ` ほか 5 列 | なし | 4D の `__Stamp`/`__User` 系は使わず、移植対象外として明記 |
| `c年` `c月` `c日` `c年月` | なし（`MeasurementsEntity` の計算属性） | `yearMonthLabel`, `dayLabel` |
| `cBMI` | `MeasurementsEntity.bmi` | 身長と体重から算出 |
| `c筋肉量` | `MeasurementsEntity.muscleMass` | 体重 × 体脂肪率から算出 |
| `s平均体重` `s平均筋肉量` | `Measurements_average` メソッド | 集計は ORDA のループで実行 |

`person`

| FileMaker | 4D |
| --- | --- |
| `名前` / `性別` / `身長cm` | `name` / `gender` / `heightCm` |
| `g測定日` `g体温入力` `g体重入力` `g体脂肪率入力` `gメモ入力` | `Form.edit`（フォームデータ） |
| `gグラフ表示年月` / `gグラフ表示年` | `Form.mode`（`"month"` / `"year"`）と `Form.year` |

`systemDefault`

| FileMaker | 4D |
| --- | --- |
| `システムタイトル` / `会社名` | `systemTitle` / `companyName` |
| `cUpdateLog` | `updateLog`（`Settings_appendLog` が追記） |
| `システムロゴ` / `cSystemLogoData`（コンテナ） | `logo`（テキスト）＋ `Resources/Images/logo.svg`。元の画像は復元できないため差し替え |
| `_1`, 作成/修正系 | 移植対象外 |

## レイアウト → フォーム

| FileMaker レイアウト | 4D フォーム | サイズ |
| --- | --- | --- |
| メニュー | `Menu` | 460 × 620 |
| 会員一覧 | `Members` | 900 × 600 |
| 会員 - 健康管理 | `MemberDetail` | 1000 × 800 |
| システム設定 | `Settings` | 600 × 480 |
| About（情報） | `About` | 560 × 440 |

FileMaker のポータル（履歴）はコレクション型リストボックス、チャートオブジェクトは
`ChartBuilder` が生成する SVG を `input`（ピクチャ）に表示する形にしました。
ボタンは `action: "cancel"` などの標準アクションと、オブジェクトメソッドの組み合わせです。

## スクリプト → メソッド

| FileMaker スクリプト | 4D |
| --- | --- |
| 起動時処理（`OnFirstWindowOpen` 相当） | `Start`（`4dstartup` のハブパターン、`CALL WORKER(1; …)`） |
| 会員一覧へ移動 | `Menu` のボタン → `OpenWindow("Members"; "会員一覧"; {}; False)` |
| 会員詳細へ移動 | `Members` の「詳細を開く」→ `OpenWindow("MemberDetail"; …; {personID}; True)` |
| 会員一覧の絞り込み | `Members_applySearch` / `Members_reload` |
| 新規会員 | `Members` の「新規会員」→ 未保存の `Persons` エンティティで詳細画面を開き、「会員情報を保存」で確定（閉じればレコードは残らない） |
| 会員情報の保存 | `MemberDetail_savePerson`（氏名・性別・身長） |
| 記録の新規作成 | `MemberDetail_newRecord`（当日・最新値でプリフィル） |
| 記録の保存 | `MemberDetail_save`（`Form.edit` を検証してから 1 レコードに書き戻す） |
| 記録の削除 | `MemberDetail_delete` |
| 履歴の選択 | `MemberDetail_select`（`currentItemSource` の値を ID で引き直す） |
| グラフ表示切替 | `MemberDetail_applyChart` + `MemberDetail_chartData` |
| 設定の保存 | `Settings_save` → `Settings_appendLog` |
| サンプルデータ投入 | `SeedData`（`Resources/sampleData.json`） |

## 実装しないと決めたもの

- **FileMaker のフレームワーク列**（`作成情報タイムスタンプ` など 5〜7 列）と
  それを使うスクリプト。4D 側では作成者・更新日時を業務要件に含めていません。
- **`gSystem` のグローバルフィールド**。4D では `Settings` の実体と、フォームデータ
  （`Form`）で代替します。グローバル変数を画面間で共有する必要がないためです。
- **チャートオブジェクト**。4D にチャートオブジェクトはないので SVG 生成に置き換え。
  tool4d（ヘッドレス）では SVG がラスタライズされないため、テストは画像ではなく
  データ（月別 12 点、年別ラベルなど）を検証します。
- **コンテナのロゴ画像**。原典から取り出せないため、同じ位置に SVG のプレースホルダー。

## データ

`Resources/sampleData.json` は `dev/make_sample_data.py` で元の `.fmp12` から
生成した固定データです（決定的に再生成できます）。

- 会員 2 名: 板橋 太郎（男性 180.0cm）、六本木 みなみ（女性 160.5cm）
- 測定 671 件（板橋 669 件 / 六本木 2 件 — 原典の件数のまま）
- 期間 2021-01-01 〜 2022-10-31、`seedAnchor` を基準に起動時に日付を平行移動
