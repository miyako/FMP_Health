# スキル（miyako/skills）への提案

FileMaker 0116「健康管理」の移植中に踏んだ事象のうち、**現在のスキルに書かれていない**
ものだけを、追記先を特定して提案します。すべて 4D 21.2 LTS（ビルド 100695）/
macOS 27.2.1（26B8132）/ Apple M5 Pro での実測です。該当プロジェクト:
<https://github.com/miyako/FMP_Health>

---

## 1. `4dform` — エンティティ属性 2 段の束縛は空欄になる

追記先: `.agents/skills/4dform/references/objects/input.md`
（「Static template」節の近く、または `SKILL.md` の runtime binding の注意節）

### 追記案

> **An input bound to an entity attribute two levels deep renders empty.**
> `"dataSource": "Form.selected.weight"`, where `Form.selected` holds an ORDA
> entity, displays nothing: no schema error, no diagnostic, no runtime error.
> The same path reads correctly from code, so the field looks empty for reasons
> invisible to `validate`. `"dataSource": "Form.person.name"` — also an entity
> attribute, but reached through a property the form never reassigns — does
> render. Measured on 21.2 LTS (100695) with an entity replaced at runtime by
> `Form.selected:=$selection.first()`.
>
> Pattern that works: mirror the entity into a plain object and bind the inputs
> to that object, then copy back before `save()`:
>
> ```4d
> $edit:={measuredOn: $entity.measuredOn; weight: $entity.weight}
> $form.edit:=$edit            // inputs bind to Form.edit.weight
> ```
>
> This also keeps half-typed values out of the entity until validation passes.

### 根拠（このプロジェクトでの観測)

- `MemberDetail` の `Form.selected.*` 束縛 5 個 → 撮影すると全項目が空欄
- 同じエンティティを `Form.edit`（素のオブジェクト）に写した瞬間に表示される
- `Form.person.name`（エンティティ属性 1 段・再代入されない）は最初から表示される

---

## 2. `4dform` — リストボックスの選択は headless で駆動できない

追記先: `.agents/skills/4dform/references/objects/listbox.md`
（`currentItemSource` の行、または「Audit」節の前）

### 追記案

> **Programmatic selection does not fire `onSelectionChange`.**
> `LISTBOX SELECT ROW(*; "lb"; 3; lk replace selection)` from a `CALL FORM`
> handler changed nothing observable: the list box's `onSelectionChange` object
> method never logged a single line (same run, same window, verified by a
> `LOG EVENT` at the top of the object method). A headless `tool4d` run has no
> way to click a row at all, so a "select a row, then read the detail pane"
> handler cannot be covered by `test_all`-style assertions as written.
>
> Pattern that is testable: keep the object method trivial and move the work
> into a project method that takes the selected item, resolving the record by
> ID instead of trusting what `currentItemSource` handed over:
>
> ```4d
> // ObjectMethods/lbHistory.4dm
> MemberDetail_select(Form)
>
> // MemberDetail_select.4dm
> #DECLARE($form : Object)
> If (Value type($form.selectedItem)#Is object)
> 	return
> End if
> $form.selected:=ds.Measurements.get(Num(String($form.selectedItem.ID)))
> ```
>
> A headless test can then call `MemberDetail_select` with `Form.selectedItem:={ID: $id}`.
> Measured on 21.2 LTS (100695).

### 根拠

- `currentItemSource: "Form.selected"` + `On Selection Change` の構成で、
  `LISTBOX SELECT ROW` 後も `Form.selected` は変化せず、オブジェクトメソッドの
  `LOG EVENT` も 0 行
- `POST CLICK` での代替は GUI キャプチャ中に失敗（この検証手段自体が未確立）

---

## 3. `4dlang` — `String(Null)` は `"null"`、文字列にバックスラッシュエスケープはない

追記先: `.agents/skills/4dlang/references/pitfalls.md`

### 追記案

> **`String(Null)` returns `"null"`, not `""`.** A guard written as
> `If (String($entity.note)#"")` is therefore always true for an unset text
> attribute, and `"メモ："+String($entity.note)` renders `メモ：null` on screen.
> Guard with the type instead: `If (Value type($entity.note)=Is text)`.
> Measured on 21.2 LTS (100695); the string version compiled cleanly and only
> showed up in a screenshot of the form.
>
> **4D string literals have no backslash escapes.** `"a\rb"` is the five
> characters `a`, `\`, `r`, `b` — 4D stores a CR (`Char(13)`) as the line
> delimiter, so build multi-line text with
> `$cr:=Char(13)` and `$text:=$a+$cr+$b`. A literal `\r` survives
> `tool4d-lsp-stdio validate` (0 diagnostics) but the GUI pops a modal
> シンタックスエラー dialog when the method runs, which in a screenshot chain
> looks like an unexplained hang. Measured on 21.2 LTS (100695).

---

## 4. `4dcli` — `dialog_screenshot_with_data` の引数順を間違えると無言で終わる

追記先: `.agents/skills/4dcli/SKILL.md`（`dialog_screenshot_with_data` の説明、
asset 一覧の直後）

### 追記案

> `--user-param` is `FormName:Page:lang:factory:/path`. Two ways to get this
> wrong, both of which produce **no output at all** and no PNG (the method
> returns or quits before any logging):
>
> - fewer than five colon-separated parts (`"Menu:1::/tmp/menu.png"`) — the
>   method QUITs 4D on `$params.length<5`;
> - the factory name in the `lang` slot (`"Members:1:Capture_form:/tmp/x.png"`)
>   — `SET DATABASE LOCALIZATION("Capture_form")` fails and the run ends.
>
> Check the PNG's mtime, not the process exit code: a stale file from a previous
> attempt makes a naive `ls` look successful. Measured on 21.2 LTS (100695).

### 根拠

- `"Menu:1:::/path"` は 5 要素なので正しい（`lang` と `factory` が空）
- `"Members:1:Capture_form:/path"` は 4 要素 → 何も出力せず終了
- `"MemberDetail:1:Capture_form:xxx:/path"` は 5 要素だが `lang` にメソッド名が入り失敗

---

## 見送ったもの（既にスキルに記載あり）

| 事象 | 記載箇所 |
| --- | --- |
| tool4d が pty なしでハングする / `script -q /dev/null` | `4dcli`（実行プロトコル） |
| 使い捨てプロセス・ジャーナル・GUI 4D 強制終了後の復旧ダイアログ | `4dcli`（shared-desktop 節） |
| `text` オブジェクトは `dataSource` を黙って無視する | `4dform/references/objects/text.md` |
| フォームメソッドは引数を取らない（`#DECLARE` は無効） | `4dform/SKILL.md` |
| `"method": "method.4dm"` がないと On Load が動かない | `4dform/SKILL.md` |
| リストボックスに `listboxType: "collection"` が必要 | `4dform/references/objects/listbox.md` |
| リレーション属性のエンティティキャッシュ | `4dorda/SKILL.md` |
| ダークモード時の `colorScheme` 固定 | `4dform/SKILL.md` / `demo-presentation` |
