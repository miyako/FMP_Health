// 詳細を開く — opens the selected member (same as double-clicking a row).

If (Form.selected=Null)
	Form.status:="会員を選択してください"
	return 
End if 

var $data : Object
$data:={personID: Form.selected.ID}
OpenWindow("MemberDetail"; "会員 - 健康管理"; $data; True)
Members_reload(Form)
