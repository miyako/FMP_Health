// Double-clicking a row opens the member (FileMaker's behaviour). The object
// method also fires on selection changes, so the open is gated on the event
// code; a single click only moves Form.selected.

If (FORM Event.code#On Double Clicked)
	return 
End if 

If (Form.selected=Null)
	return 
End if 

var $data : Object
$data:={personID: Form.selected.ID}
OpenWindow("MemberDetail"; "会員 - 健康管理"; $data; True)
Members_reload(Form)
