// Members_reload — rebuilds the member list rows.
//
// The FileMaker layout showed the member and its newest readings side by side;
// a list box is fed by a collection of plain row objects so every cell is a
// simple expression (no per-cell entity call), and the row ID opens the detail.
//
// $form : Object   the Form of the Members form

#DECLARE($form : Object)

var $settings : cs.SettingsEntity
$settings:=ds.Settings.all().first()
If ($settings#Null)
	$form.companyName:=$settings.companyName
End if 

var $filter : Text
$filter:=String($form.search)
If ($filter="")
	$filter:="@"
Else 
	$filter:="@"+$filter+"@"
End if 

var $rows : Collection
$rows:=[]
var $person : cs.PersonsEntity
For each ($person; ds.Persons.query("name = :1"; $filter))
	var $latest : cs.MeasurementsEntity
	$latest:=$person.latestMeasurement()
	var $row : Object
	$row:=New object
	$row.ID:=$person.ID
	$row.name:=$person.name
	$row.gender:=$person.gender
	$row.height:=Formatted_number($person.heightCm; "##0.0"; "")
	$row.latestDate:="-"
	$row.temperature:="-"
	$row.weight:="-"
	$row.bodyFat:="-"
	$row.muscleMass:="-"
	$row.bmi:="-"
	If ($latest#Null)
		$row.latestDate:=$latest.dayLabel
		$row.temperature:=Formatted_number($latest.temperature; "##0.0"; "")+"℃"
		$row.weight:=Formatted_number($latest.weight; "##0.0"; "")+"kg"
		$row.bodyFat:=Formatted_number($latest.bodyFat; "##0.0"; "")+"%"
		$row.muscleMass:=Formatted_number($latest.muscleMass; "##0.0"; "")+"kg"
		$row.bmi:=Formatted_number($latest.bmi; "##0.0"; "")
	End if 
	$rows.push($row)
End for each 

$form.rows:=$rows
If (($form.selected=Null) && ($rows.length>0))
	$form.selected:=$rows[0]
End if 
$form.status:="会員 "+String($rows.length)+" 名"
