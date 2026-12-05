// 新規会員 — opens the detail layout on a member that is not written yet.
// 会員情報を保存 creates the record, so closing the window cancels the add.

var $person : cs.PersonsEntity
$person:=ds.Persons.new()
$person.name:=""
$person.gender:="男性"
$person.heightCm:=170

var $data : Object
$data:={person: $person; isNew: True}
OpenWindow("MemberDetail"; "会員 - 健康管理"; $data; True)
Members_reload(Form)
