// 会員情報を保存 — writes 名前 / 性別 / 身長.
// The BMI of every measurement depends on the height, so the chart and the
// summary are recomputed after the save.

var $status : Object
$status:=Form.person.save()
If ($status.success=False)
	Form.status:="会員情報を保存できませんでした："+String($status.statusText)
	return 
End if 
Form.status:="会員情報を保存しました"
MemberDetail_refresh(Form)
