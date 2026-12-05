// 新規会員 — creates a member and opens the detail layout on it.

var $person : cs.PersonsEntity
$person:=ds.Persons.new()
$person.name:="新規会員"
$person.gender:="男性"
$person.heightCm:=170
var $status : Object
$status:=$person.save()
If ($status.success=False)
	Form.status:="会員を作成できませんでした："+String($status.statusText)
	return 
End if 

var $data : Object
$data:={personID: $person.ID}
OpenWindow("MemberDetail"; "会員 - 健康管理"; $data; True)
Members_reload(Form)
