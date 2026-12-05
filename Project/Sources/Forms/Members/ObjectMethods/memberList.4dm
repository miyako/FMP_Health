// Double-clicking a row opens the member.

If (Form.selected=Null)
	return 
End if 

var $data : Object
$data:={personID: Form.selected.ID}
OpenWindow("MemberDetail"; "会員 - 健康管理"; $data; True)
Members_reload(Form)
