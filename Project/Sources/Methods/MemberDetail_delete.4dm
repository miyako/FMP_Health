// MemberDetail_delete — removes the measurement shown in the editor.
//
// $form : Object   the Form of the MemberDetail form
// Returns Boolean  True when a record was dropped

#DECLARE($form : Object) : Boolean

If ($form.selected=Null)
	$form.status:="削除する記録がありません"
	return False
End if 

If ($form.selected.ID=0)
	// unsaved record: only the editor holds it
	$form.selected:=$form.list.first()
	$form.status:="未保存の記録を取り消しました"
	return False
End if 

var $label : Text
$label:=$form.selected.dayLabel
$form.selected.drop()
$form.list:=Measurements_of($form.person.ID)
$form.selected:=$form.list.first()
$form.status:=$label+" の記録を削除しました"
MemberDetail_refresh($form)
return True
