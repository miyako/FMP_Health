// MemberDetail_syncSelection — mirrors the selected record into Form.edit, the
// plain object the editor inputs are bound to, and refreshes the computed
// read-outs (筋肉量 / BMI are calculated, not stored).
//
// The editor does not bind to Form.selected.<attribute> directly: 4D renders
// such a two-level binding to an entity attribute as an empty field, while the
// same path reads fine from code. Form.edit keeps the binding editable and the
// entity untouched until MemberDetail_save writes the values back.
//
// $form : Object   the Form of the MemberDetail form

#DECLARE($form : Object)

var $edit : Object
$edit:={measuredOn: Null; temperature: Null; weight: Null; bodyFat: Null; note: ""}

If ($form.selected=Null)
	$form.selectedMuscle:="-"
	$form.selectedBmi:="-"
	$form.edit:=$edit
	return 
End if 

$edit.measuredOn:=$form.selected.measuredOn
$edit.temperature:=$form.selected.temperature
$edit.weight:=$form.selected.weight
$edit.bodyFat:=$form.selected.bodyFat
If (Value type($form.selected.note)=Is text)
	$edit.note:=$form.selected.note
End if 
$form.edit:=$edit

$form.selectedMuscle:=Formatted_number($form.selected.muscleMass; "##0.0")+" kg（体重と体脂肪率から算出）"
$form.selectedBmi:=Formatted_number($form.selected.bmi; "##0.0")+"（身長と体重から算出）"
$form.yearLabel:=String($form.year)+"年"
