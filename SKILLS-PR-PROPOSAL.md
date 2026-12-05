# スキル（miyako/skills）への提案

FileMaker 0116「健康管理」の移植中に踏んだ事象のうち、**現在のスキルに書かれていない**
ものだけを、追記先を特定してまとめました。すべて 4D 21.2 LTS（ビルド 100695）/
macOS 27.2.1（26B8132）/ Apple M5 Pro での実測です。

**提案 PR は送信済みです: <https://github.com/miyako/skills/pull/196>**

| 追記先 | 内容 |
| --- | --- |
| `4dform/references/objects/input.md` | エンティティ属性 2 段の束縛は空欄になる（＋回避パターン） |
| `4dform/references/objects/listbox.md` | `LISTBOX SELECT ROW` は `On Selection Change` を発火しない（＋テスト可能な形） |
| `4dlang/references/pitfalls.md` | 文字列リテラルにバックスラッシュエスケープはない（`Char(13)`） |
| `4dform/references/layout.md` | フォーカスリングはエディタに出ないので `--live` で測る（ボタンの宣言間隔は 10px / 余裕を見るなら 12px 以上） |
| `4dcli/SKILL.md` | `POST CLICK` はフォーム部品に届かない（`GET WINDOW RECT` 由来の座標・画面座標・process 指定でも再現） |

テスト用のプロジェクト: <https://github.com/miyako/FMP_Health>

---

## 1. `4dform` — エンティティ属性 2 段の束縛は空欄になる

```json
{ "type": "input", "dataSource": "Form.selected.weight", "dataSourceTypeHint": "real" }
```

`Form.selected:=$selection.first()` のようにフォーム側で実体を差し替える場合、
この入力は**空欄のまま**描画されます。スキーマ検証は通り、`validate` も何も言わず、
実行時エラーも出ません（同じパスをコードから読むと正しく取れるので原因が見えません）。
`Form.person.name`（エンティティ属性だが、フォームが再代入しないプロパティ経由）は
表示される、という非対称性が混乱を招きます。

回避策（提案した内容）: エンティティを素のオブジェクトに写して束縛し、保存前に書き戻す。

```4d
Form.edit:={measuredOn: $entity.measuredOn; weight: $entity.weight}
// 入力は Form.edit.weight に束縛
$entity.weight:=Form.edit.weight
$entity.save()
```

入力途中の値をエンティティに入れないので、検証に落ちたときの後始末も楽になります。

## 2. `4dform` — リストボックスの選択は headless で駆動できない

`LISTBOX SELECT ROW(*; "historyList"; 3; lk replace selection)` を `CALL FORM` から
実行しても、`On Selection Change` のオブジェクトメソッドは**1 行も走りません**
（メソッド先頭の `LOG EVENT` が無出力）。`tool4d` にはクリックを発生させる手段が
ないため、「行を選ぶ → 詳細ペインが変わる」という処理はそのままでは自動テストに
載りません。`POST CLICK` での代替も GUI キャプチャ中に失敗し、確立できませんでした。

テスト可能な形（提案した内容）: オブジェクトメソッドは 1 行だけにして、
選択要素を ID で引き直すプロジェクトメソッドを呼ぶ。

```4d
// ObjectMethods/historyList.4dm
MemberDetail_select(Form)

// MemberDetail_select.4dm
#DECLARE($form : Object)
If (Value type($form.selectedItem)#Is object)
	return
End if
$form.selected:=ds.Measurements.get(Num(String($form.selectedItem.ID)))
```

これなら `Form.selectedItem:={ID: $id}` を渡すだけでヘッドレスに検証できます
（このプロジェクトの `test_all` の `history select`）。

## 3. `4dlang` — 文字列リテラルにバックスラッシュエスケープはない

`"a\rb"` は 5 文字の `a \ r b` です。`tool4d-lsp-stdio validate` は 0 診断、
ヘッドレス実行ではそのまま文字列が入ります。**GUI ではモーダルの
シンタックスエラーダイアログが出て**、`DIALOG` + スクリーンショットのチェーンが
「出力なしのハング」に見えます（実際に 1 時間これで止まりました）。

4D の改行は CR（`Char(13)`）なので、複数行は連結で作ります。

```4d
$cr:=Char(13)
$log:=$a+$cr+$b
```

---

## 既にスキルに記載があったもの（提案から外した）

| 事象 | 記載箇所 |
| --- | --- |
| `String(Null)` は `"null"` を返す | `4dlang/references/pitfalls.md`（Value Types, Null and Guards） |
| `--user-param` の区切り数と空セグメント（`::` と `:::`） | `4dcli/SKILL.md` |
| tool4d が pty なしでハングする / `script -q /dev/null` | `4dcli`（実行プロトコル） |
| GUI 4D 強制終了後の復旧ダイアログ・ジャーナル | `4dcli`（shared-desktop 節） |
| `text` オブジェクトは `dataSource` を黙って無視する | `4dform/references/objects/text.md` |
| フォームメソッドは引数を取らない（`#DECLARE` は無効） | `4dform/SKILL.md` |
| `"method": "method.4dm"` がないと On Load が動かない | `4dform/SKILL.md` |
| リストボックスに `listboxType: "collection"` が必要 | `4dform/references/objects/listbox.md` |
| リレーション属性のエンティティキャッシュ | `4dorda/SKILL.md` |
| ダークモード時の `colorScheme` 固定 | `4dform/SKILL.md` |
| `End for each ($v)` はプロジェクト内で拒否される | `4dlang/references/pitfalls.md` |
| 未知の定数は check-syntax を通り抜ける | `4dlang/references/pitfalls.md` |
