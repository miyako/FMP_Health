# FINDINGS — FileMaker 0116 を 4D 21.2 LTS に移植して分かったこと

実測にもとづく記録です。環境は macOS 27.2.1（26B8132）/ Apple M5 Pro、
4D 21.2 LTS ビルド 100695、tool4d も同ビルド。すべてこの環境で再現を確認しています。

`★` は「エラーにならず黙って失敗する」もの＝最も時間を奪う種類です。

## 1. 実行環境（tool4d / 4D 本体）

### 1.1 tool4d は制御端末がないとハングする ★

CI やスクリプトから `tool4d --project=… --startup-method=…` を直接実行すると、
CPU 0% のまま戻ってきません。`sample` を取ると `open()` →
`xbox::VFolder::RetainSystemFolder` でブロックしています。

```sh
script -q /dev/null "$TOOL4D" --project=… --startup-method=…     # これで動く
```

pty を与えるだけです。全プロジェクト（最小構成の新規プロジェクトでも）で再現したので、
プロジェクト側の問題ではありません。

### 1.2 強制終了した tool4d がプロジェクトを掴んだままになる

`timeout` で殺したあと次を実行すると、ロック待ちで無言のハングになります。
実行前に必ず落としてください。

```sh
pkill -9 -f "tool4d.*FMP_Health"
```

### 1.3 `--dataless` では ORDA が動かない

`--dataless` で起動すると `ds.Persons` が Null になり、
`[-10716] Object or Collection Expected` になります。データファイルを明示します。

```sh
--data "$PWD/Project/Data/FMP_Health.4DD" --create-data
```

### 1.4 4D 本体（GUI）を強制終了すると次回起動が復旧ダイアログで止まる ★

スクリーンショット取得のように GUI が必要な場面で `pkill -9` すると、
次回起動時に「シンタックスエラー」等のモーダルダイアログが出たまま進みません
（ウィンドウ一覧に `シンタックスエラー, アプリケーション, About` が並ぶ）。
`ACCEPT` / `QUIT 4D` で正常終了させること。詰まったら
`pkill -9 -f "MacOS/4D"` のあと、`Project/Data` を作り直すのが確実でした。

### 1.5 SVG はヘッドレスで描画されない

`SVG EXPORT TO PICTURE` は tool4d（GUI なし）では 0×0 のピクチャを返します。
エラーにはなりません。テストは画像ではなく**グラフの元データ**を検証しています
（月別 12 点、年別ラベル、平均値など）。

## 2. フォーム（`.4DForm`）

### 2.1 `"method": "method.4dm"` がないと On Load は動かない ★

フォームメソッドを `Project/Sources/Forms/<Form>/method.4dm` に置いただけでは
紐づきません。フォーム JSON に `"method": "method.4dm"` が必要です。
`"events": ["onLoad"]` だけでは何も起きず、**エラーも出ません**。
オブジェクトメソッドは `"method": "ObjectMethods/xxx.4dm"` です。

### 2.2 フォームメソッドは引数を受け取らない ★

`#DECLARE($event : Object)` を書くと `$event` は常に Null、`$event.code` は
エラーになり、`Case of` の分岐が丸ごと死にます（3 回ハマりました）。
イベントは `FORM Event` で読みます。

```4d
Case of 
	: (FORM Event.code=On Load)
		Members_reload(Form)
End case 
```

なお `Form` はフォームコンテキストでのみ書き込みでき、スタートアップメソッドからは
読めても代入できません（`Form` が未定義になる）。

### 2.3 `text` オブジェクトの `dataSource` は無視される ★

静的な `text` に `dataSource` を書いても、スキーマ検証も通り、実行時エラーも出ず、
**空欄のまま**描画されます。動的な表示は「編集不可の `input`」にします。

```json
{
  "statusText": {
    "type": "input",
    "dataSource": "Form.statusText",
    "dataSourceTypeHint": "text",
    "enterable": false,
    "focusable": false,
    "borderStyle": "none",
    "hideFocusRing": true
  }
}
```

このプロジェクトでは 22 個の束縛を `dev/make_readonly_inputs.py` で一括変換しました。

### 2.4 エンティティ属性 2 段の束縛は空欄になる ★

`dataSource: "Form.selected.weight"`（`Form.selected` が ORDA エンティティ）は
**表示されません**。同じパスをコードから読むと正しく取れるので、原因が見えにくい。
一方 `Form.person.name` のような束縛は表示されます（エンティティの第 1 階層の属性）。
再現条件は「束縛先が実行時に差し替わるエンティティの属性」のようです。

回避策として、エディタは**素のオブジェクト** `Form.edit` に束縛し、保存時に
エンティティへ書き戻す形にしました（`MemberDetail_syncSelection` / `MemberDetail_save`）。
入力途中の値をエンティティに触らずに保持できるので、副次的に良い設計になりました。

### 2.5 リストボックスの選択は「テストできる形」に落とす

コレクション型リストボックス（`dataSource: Form.list` = エンティティセレクション）で
`currentItemSource: "Form.selected"` を設定し、オブジェクトメソッドで受け取る形は、
ヘッドレスでは検証できませんでした。

- `LISTBOX SELECT ROW(*; "historyList"; 3; lk replace selection)` を実行しても
  `On Selection Change` は発火しない（オブジェクトメソッドのログが 1 行も出ない）
- `POST CLICK` でボタンを押す代替も試したが、`GET WINDOW RECT` から算出した
  正しい座標（ローカル／画面の両方、process 指定あり・なし）でも `On Clicked` は
  発火しなかった。**UI の操作そのものは自動テストに載せられない**

そこで `currentItemSource` を `Form.selectedItem` に変え、オブジェクトメソッドは
`MemberDetail_select(Form)`（プロジェクトメソッド）を呼ぶだけにしました。
`MemberDetail_select` は選択要素の `ID` からエンティティを引き直すので、
`{ID: $id}` を渡すだけでヘッドレスに単体テストできます（`test_all` の
`history select`）。`currentItemSource` が実体を渡すのか複製を渡すのかに
依存しない、という副次的な利点もあります。

ボタンの遷移も同じ方針で、`On Clicked` を合成する代わりに**ボタンが呼ぶ
`OpenWindow` をそのまま呼んで**ウィンドウが 3 枚（健康管理／会員一覧／
会員 - 健康管理）開くこととタイトルを確認し、描画は `FORM SCREENSHOT` で
確かめています。

### 2.6 配色は `colorScheme` で固定する

OS がダークモードだと、明るい色を前提にした `fill` の上で自動色のテキストが
白になり、スクリーンショットが読めなくなります。全フォームに
`"colorScheme": "light"` を入れて固定しました（配布物としての判断）。

## 3. 4D 言語

| 落とし穴 | 症状 | 正解 |
| --- | --- | --- |
| `Date(2026; 1; 1)` | `[58] ")" が期待されています` | `Date("2026-01-01")`（`Date(y;m;d)` は存在しない） |
| 演算子の優先順位がない | `$a=$b+1` が `($a=$b)+1` と解釈され `[15]` | `$a=($b+1)` と括弧を書く |
| `Min`/`Max` に Variant | `Impossible to cast Real to Array<Variant>` | 実数であることを保証してから渡す |
| `local Function` | プレーンクラスでは構文エラー | データモデル／共有／セッションクラスのみ `local Function` 可 |
| `DOM Parse XML variable($t; *)` | 第 2 引数は Boolean（検証フラグ） | `DOM Parse XML variable($t; False)` |
| `SVG EXPORT TO PICTURE($ref; $pic; *)` | `Impossible to cast * to Integer` | 第 3 引数なし |
| `\r` `\n` エスケープ | 文字列にそのまま `\r` が入る（4D にエスケープはない） | `Char(13)` を連結 |
| `String(Null)` | `"null"` という文字列になる | `Value type($v)=Is text` で判定 |
| `Filter` の `This` 記法 | `This!=null` はメソッド名扱いで失敗 | 明示ループ＋`Value type` 判定 |
| `Get system info.platform` | 存在しない。空文字が返る ★ | `System info` の `osVersion` / `processor` |
| `Application version` | `2102` のような数値文字列 | 表示用に整形する（`build` は第 1 引数で受ける） |

### 3.1 リレーション属性はエンティティにキャッシュされる ★

`$person.measurements` を一度読むと、その後 INSERT / DELETE しても
同じエンティティインスタンスでは古いセレクションが返ります。毎回

```4d
ds.Measurements.query("personID = :1"; $personID)
```

で取り直す `Measurements_of` を用意しました。

### 3.2 日付の平行移動で「今日」が重複する

サンプルデータの最終日を本日に移すと、新規記録（今日）と最終行（今日）が
同じ日付になります。`$selection.orderBy("measuredOn desc").first()` は
**ID の小さい方**を返すため、テストで「今作ったレコード」を消したつもりが
元のレコードを消していました。ID を控えて削除する形に修正しました。

## 4. レイアウト（`form_layout_calc.py` の可視矩形）

### 4.1 ボタンを 8px 間隔で並べると「重なっている」と判定される

`form_layout_calc.py --form … --live` は**フォーカスリングを含む可視矩形**で
重なりを判定します。入力欄とボタンは左右に約 5px 広がるため、宣言座標で
8px 空けても可視矩形では 2px 重なります。撮影した画像では問題なく見えるので、
画像を見るだけでは気づけません。

- 実測: `btnSave [384..480]` / `btnClose [480..576]` → 可視 `[379..485]` /
  `[475..581]` で 10px 重なり
- 対処: 12px 以上の間隔にする（このプロジェクトでは MemberDetail の
  ボタン列と Settings の 2 ボタンを 12〜20px に広げ、可視重なり 0 にした）

### 4.2 入力欄は `multiline` と `fill` を明示する

`form_audit.py` は 5 フォームで 61 件を指摘しました。内訳は
`multiline` 未指定 28 件（既定の `automatic` は Return で改行して折り返す）と
`fill` 未指定 33 件（未指定の入力欄は白で塗るので、色帯の上では白地に白文字）。
`dev/make_readonly_inputs.py` で作った入力欄は両方とも未指定だったため、
一括で `"multiline": "no"` と `"fill"`（ラベルは `transparent`、編集欄は `#FFFFFF`）
を入れました。**撮影した画像では正しく見えていた**ので、監査ツールを回さなければ
気づかない類の不備です。

## 5. 検証の道具

- `tool4d-lsp-stdio validate <files> --project <abs path>` が最速のフィードバック。
  `check-syntax` は不安定でした。これも pty が必要です。
- `boon <schema> <instance>` で `.4DForm` を検証（サブコマンドではなく位置引数）。
- 画面の確認は「4D 本体＋`FORM SCREENSHOT`」の 3 段チェーン
  （`dialog_screenshot_with_data` → `goto_page_then_screenshot` →
  `screenshot_and_accept`）。`--headless` も tool4d も不可。
- 撮影した PNG は Vision OCR（`output/ocr/ocr`）で文字列を確認しました。
  画像を目視できない状況でも、ラベルの欠落（=束縛が効いていない）を検出できます。
- `4dform/scripts/form_audit.py`（オブジェクト単位の規則）と
  `form_layout_calc.py --live`（可視矩形の重なり）を `./dev/check.sh` に組み込み、
  言語検証・スキーマ検証・受入テストと同じゲートで回しています。

## 6. 所要時間を食った順

1. tool4d の pty 問題（原因判明まで丸 1 日相当）
2. フォームメソッドの `#DECLARE`（On Load が死んでいることに気づくまで）
3. `text` + `dataSource` の無視（「なぜか値が出ない」）
4. エンティティ 2 段束縛の空欄
5. GUI 4D の強制終了後の復旧ダイアログ（無言ハングと誤認）
