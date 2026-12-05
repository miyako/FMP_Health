# FMP_Health — 健康管理（4D 移植版）

Claris の FileMaker サンプルアプリ **0116「健康管理」**（作者：株式会社スプラッシュ）を
**4D 21.2 LTS** のプロジェクトに移植した学習用サンプルです。

![メニュー](Documentation/images/menu.png)

| 会員一覧 | 会員 - 健康管理 |
| --- | --- |
| ![会員一覧](Documentation/images/members.png) | ![会員詳細](Documentation/images/memberdetail.png) |

| システム設定 | About |
| --- | --- |
| ![システム設定](Documentation/images/settings.png) | ![About](Documentation/images/about.png) |

登録した直後の会員（記録 0 件）でも、要約カード・グラフ・履歴が空の状態で描画されます。

![記録のない会員](Documentation/images/memberdetail_empty.png)

- 原典: <https://content.claris.com/jpapps/0116>
- 4D プロジェクト: `Project/FMP_Health.4DProject`（4D 21.2 LTS で作成、`compatibilityVersion: 2102`）
- スクリーンショットは 4D 21.2 LTS（ビルド 100695）で実際にフォームを表示して撮影したものです

> このプロジェクトは移植の学習用サンプルであり、株式会社スプラッシュ様および
> Claris International Inc. による承認・保証を示すものではありません。

## これは何か

FileMaker の 4 テーブル構成（`person` / `log` / `systemDefault` / `gSystem`）と
スクリプトによる画面遷移を、4D のデータクラス・ORDA・フォーム・プロジェクトメソッドで
組み直したものです。機能はオリジナルに合わせています。

- **会員&健康管理** … 会員の一覧（検索・新規・詳細）
- **会員 - 健康管理** … 最新の記録、月別／年別グラフ、履歴、記録の追加・保存・削除
- **システム設定** … システムタイトル／会社名の編集と更新ログ
- **About** … クレジット

グラフは FileMaker のチャートオブジェクトの代わりに、SVG を組み立てて
`SVG EXPORT TO PICTURE` で描画しています（`ChartBuilder` クラス）。

## 動かす

```sh
git clone --recursive https://github.com/miyako/FMP_Health.git
```

1. 4D 21.2 LTS で `Project/FMP_Health.4DProject` を開きます。
2. データファイルがない場合は 4D が作成します。初回起動時に
   `Resources/sampleData.json`（会員 2 名・測定 671 件）が投入されます。
3. スタートアップメソッド `Start` がメニュー画面を開きます。

クローン直後（データファイルなし）でも、コマンドラインからそのまま検証できます。

```sh
./dev/run4d.sh test_all    # データを作り、投入し、27 項目を検証して終了
```

サンプルデータの日付は「元データの最終日（2022-10-31）＝ 本日」になるよう
起動時に平行移動しています。グラフが常に直近 2 年分表示されるようにするためです。

## 中身

```
Project/Sources/
├── catalog.4DCatalog    3 テーブル（Persons / Measurements / Settings）とリレーション
├── Classes/             ChartBuilder（SVG グラフ）, PersonsEntity, MeasurementsEntity
├── DatabaseMethods/     onStartup
├── Forms/               Menu / Members / MemberDetail / Settings / About
├── Methods/             Start, SeedData, Members_*, MemberDetail_*, Settings_*, test_all
├── menus.json           メニューバー
└── folders.json         エクスプローラのフォルダ構成
Resources/
├── sampleData.json      投入用サンプルデータ
└── Images/logo.svg      ロゴ（原典のコンテナ画像は復元できないため差し替え）
dev/
├── run4d.sh             tool4d 実行ラッパ（pty とプロセス後始末）
├── check.sh             全ゲート（言語・スキーマ・監査・レイアウト・受入テスト）
├── seed_only.sh         サンプルデータだけを作り直す
└── capture.sh           4D 本体で 5 フォームを撮影
```

元の FileMaker フィールドと 4D の属性の対応、スクリプトとメソッドの対応は
[Documentation/Port-mapping.md](Documentation/Port-mapping.md) にまとめています。

## 検証

すべてのゲートをまとめて実行できます。

```sh
./dev/check.sh        # 言語検証・スキーマ・監査・レイアウト・受入テスト
```

`./tools/` は `.gitignore` 対象（4D の CLI ツール群）です。素のクローンでは
言語検証とスキーマ検証が `SKIP` になり、残りのゲートはそのまま動きます。
ツールは 4D スキルの `4dtools` で導入できます。

```
0 diagnostics       (tool4d-lsp-stdio validate, 全 .4dm)
catalog ok          (catalog.4DCatalog の DTD 検証)
ok About … ok Menu  (5 フォームのスキーマ検証)
5 form(s) audited, 0 finding(s)   (form_audit.py)
ok 5 フォーム        (form_layout_calc.py: フォーカスリングを含む可視矩形の重なりなし)
SUMMARY pass=27 fail=0
```

受入テストはヘッドレス（tool4d）で実データに対して実行します。グラフは
ピクチャではなく「データが揃っているか」を検証します（tool4d には GUI がなく
SVG のラスタライズが行われないため）。

```sh
./dev/run4d.sh test_all          # 既存データで実行
FRESH=1 ./dev/run4d.sh test_all  # データを作り直してから実行
```

フォームの見た目は 4D 本体（GUI）で撮影します。

```sh
./dev/seed_only.sh               # サンプルデータを作り直す
./dev/capture.sh                 # 5 フォームを作業用ディレクトリに撮影
```

## 前提と割り切り

- **UI 言語**: 日本語のみ。原典が日本語のサンプルなので、XLIFF による
  多言語化はしていません（`4dlocalise` を適用していない唯一の大きな差分）。
- **データ言語**: `Resources/sampleData.json` も日本語（会員名・会社名・グラフの
  月ラベル）。UI 言語と同じにしてあります。
- **`.4DSettings` は同梱していません**。4D の既定設定（データファイルを
  `Project/Data` に作る）で動くことを、クローン直後のテストで確認しています。
- **配色**: 全フォームに `"colorScheme": "light"` を固定。OS がダークモードでも
  撮影とスクリーンショットが同じ見た目になります。
- **対応バージョン**: 4D 21.2 LTS（ビルド 100695）で作成・検証。`compatibilityVersion`
  は `2102`。

## 移植で分かったこと

4D 21.2 LTS で実際に踏んだ落とし穴（フォームメソッドが引数を受け取らない、
`text` オブジェクトの `dataSource` は無視される、エンティティ属性 2 段の束縛は
空欄になる、など）と、その回避策は [FINDINGS.md](FINDINGS.md) にまとめています。
4D スキル（<https://github.com/miyako/skills>）への提案は
[SKILLS-PR-PROPOSAL.md](SKILLS-PR-PROPOSAL.md) にまとめ、
[PR #196](https://github.com/miyako/skills/pull/196) として送信しました。

---

# FMP_Health — 健康管理 (4D port)

A study port of Claris's FileMaker sample app **0116 "健康管理" (health management)**,
written by **株式会社スプラッシュ**, to a **4D 21.2 LTS** project.

- Original: <https://content.claris.com/jpapps/0116>
- Project file: `Project/FMP_Health.4DProject`
- Screenshots were captured from the running forms with 4D 21.2 LTS (build 100695)

The FileMaker solution's four tables (`person`, `log`, `systemDefault`, `gSystem`),
its layouts and its navigation scripts are rebuilt with 4D data classes, ORDA,
forms and project methods. The FileMaker chart object is replaced by an SVG
renderer (`ChartBuilder`), because 4D has no built-in chart object.

Run it by opening `Project/FMP_Health.4DProject` in 4D 21.2 LTS. On first launch
`Resources/sampleData.json` (2 members, 671 measurements) is imported and the dates
are shifted so the sample's last day (2022-10-31) becomes today.

Headless verification (tool4d):

```sh
./dev/check.sh            # every gate, ends with SUMMARY pass=27 fail=0
```

Field/script mapping: [Documentation/Port-mapping.md](Documentation/Port-mapping.md).
Pitfalls found while porting: [FINDINGS.md](FINDINGS.md).

> This is a study port. It implies no endorsement by 株式会社スプラッシュ or
> Claris International Inc.

## License

The 4D project in this repository is provided as a study sample. The original
FileMaker application remains the property of its author; the `.fmp12` source is
not redistributed here.
