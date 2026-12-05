// MemberDetail_newRecord — starts a measurement for today, prefilled with the
// newest readings so a daily log is two edits away (FileMaker offered the
// same "new record" behaviour through the 記録編集 button).
//
// $form : Object   the Form of the MemberDetail form

#DECLARE($form : Object)

If ($form.isNew=True)
	$form.status:="先に会員情報を保存してください"
	return 
End if 

var $record : cs.MeasurementsEntity
$record:=ds.Measurements.new()
$record.person:=$form.person
$record.measuredOn:=Current date

var $latest : cs.MeasurementsEntity
$latest:=$form.person.latestMeasurement()
If ($latest#Null)
	$record.temperature:=$latest.temperature
	$record.weight:=$latest.weight
	$record.bodyFat:=$latest.bodyFat
End if 

$form.selected:=$record
$form.mode:="month"
$form.year:=Year of(Current date)
MemberDetail_refresh($form)
$form.status:="新しい記録を入力してください"
