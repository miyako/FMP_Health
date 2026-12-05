// MemberDetail_save — writes the measurement shown in the editor.
//
// The FileMaker layout saved on field exit; the port saves explicitly so a
// half-typed day is never stored, and reports why a save was refused. The
// editor values live in Form.edit until they pass validation.
//
// $form : Object   the Form of the MemberDetail form
// Returns Boolean  True when a record was written

#DECLARE($form : Object) : Boolean

If ($form.selected=Null)
	$form.status:="保存する記録がありません"
	return False
End if 

If (Value type($form.edit.measuredOn)#Is date)
	$form.status:="測定日を入力してください"
	return False
End if 

If (Value type($form.edit.weight)#Is real)
	$form.status:="体重を入力してください"
	return False
End if 
If ($form.edit.weight<=0)
	$form.status:="体重を入力してください"
	return False
End if 

$form.selected.measuredOn:=$form.edit.measuredOn
$form.selected.temperature:=$form.edit.temperature
$form.selected.weight:=$form.edit.weight
$form.selected.bodyFat:=$form.edit.bodyFat
$form.selected.note:=$form.edit.note

var $status : Object
$status:=$form.selected.save()
If ($status.success=False)
	$form.status:="保存できませんでした："+String($status.statusText)
	return False
End if 

// keep the editor on the record just saved, not on a stale copy
var $savedID : Integer
$savedID:=$form.selected.ID
$form.list:=Measurements_of($form.person.ID)
$form.selected:=$form.list.query("ID = :1"; $savedID).first()
If ($form.selected=Null)
	$form.selected:=$form.list.first()
End if 
$form.year:=Year of($form.selected.measuredOn)
$form.status:="保存しました（"+$form.selected.dayLabel+"）"
MemberDetail_refresh($form)
return True
