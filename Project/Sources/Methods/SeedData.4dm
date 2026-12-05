// SeedData — fills an empty database from Resources/sampleData.json.
//
// The JSON is generated from the FileMaker dump of app0116 by
// dev/make_sample_data.py, so the names, genders, heights, measurements and
// notes are the original records (the FileMaker UUIDs are kept as `fmId`).
//
// Dates are shifted by (Current date - seedAnchor) so the demo always ends
// today: the monthly / yearly graphs show "the last two years" no matter
// when the repository is cloned.
//
// Silent by design: it is called from Start before the launcher opens and
// from test_all in headless runs. It does nothing when the database already
// holds a member.

#DECLARE($verbose : Boolean) : Boolean

If (ds.Persons.all().length>0)
	return False
End if 

var $file : 4D.File
$file:=Folder(fk resources folder).file("sampleData.json")
If (Not($file.exists))
	// no sample data file: keep the app usable with one settings row
	CreateSettings(New object)
	return False
End if 

var $data : Object
$data:=JSON Parse($file.getText())
var $anchor : Date
$anchor:=Date($data.seedAnchor)
var $offset : Integer
$offset:=Current date-$anchor
var $info : Object
$info:={persons: 0; measurements: 0; offset: $offset}

var $rows : Collection
$rows:=[]
var $person : Object
For each ($person; $data.persons)
	var $row : Object
	$row:=New object
	$row.fmId:=$person.fmId
	$row.name:=$person.name
	$row.gender:=$person.gender
	$row.heightCm:=$person.heightCm
	var $measurements : Collection
	$measurements:=[]
	var $m : Object
	For each ($m; $person.measurements)
		var $meas : Object
		$meas:=New object
		$meas.fmId:=$m.fmId
		$meas.measuredOn:=Date($m.measuredOn)+$offset
		$meas.temperature:=$m.temperature
		$meas.weight:=$m.weight
		$meas.bodyFat:=$m.bodyFat
		$meas.note:=$m.note
		$measurements.push($meas)
	End for each 
	$rows.push(New object("person"; $row; "measurements"; $measurements))
End for each 

// one save per member (ID is auto-sequenced), then its measurements in a batch
var $status : Object
var $entity : cs.PersonsEntity
For each ($person; $rows)
	$entity:=ds.Persons.new()
	$entity.fromObject($person.person)
	$status:=$entity.save()
	If ($status.success=False)
		LOG EVENT(Into system standard outputs; "SeedData: member save failed - "+String($status.statusText))
	End if 
	var $personID : Integer
	$personID:=$entity.ID
	$info.persons:=$info.persons+1
	var $coll : Collection
	$coll:=[]
	For each ($m; $person.measurements)
		$m.personID:=$personID
		$coll.push($m)
	End for each 
	If ($coll.length>0)
		ds.Measurements.fromCollection($coll)
		$info.measurements:=$info.measurements+$coll.length
	End if 
End for each 

CreateSettings($data.settings)

If ($verbose)
	LOG EVENT(Into system standard outputs; "SeedData: "+String($info.persons)+" members, "+String($info.measurements)+" measurements, date offset "+String($info.offset)+" days")
End if 

return True
