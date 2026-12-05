// MemberDetail_select — loads the record picked in the history list box into the
// editor.
//
// The list box fills Form.selectedItem through its currentItemSource; a
// collection list box hands back the selected item, so the entity is re-read by
// ID. That keeps save() and drop() working on a real entity instead of a copy,
// and it also survives the list being rebuilt after a save or delete.
//
// $form : Object   the Form of the MemberDetail form

#DECLARE($form : Object)

var $item : Variant
$item:=$form.selectedItem
If (Value type($item)#Is object)
	return 
End if 

var $id : Integer
$id:=Num(String($item.ID))
If ($id<=0)
	return 
End if 

var $entity : cs.MeasurementsEntity
$entity:=ds.Measurements.get($id)
If ($entity=Null)
	return 
End if 

$form.selected:=$entity
$form.year:=Year of($entity.measuredOn)
MemberDetail_refresh($form)
