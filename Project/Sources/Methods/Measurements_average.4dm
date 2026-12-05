// Measurements_average — mean of one reading over an entity selection.
//
// Returns Null when the selection is empty, which is what the chart needs to
// draw a gap instead of a zero (calc fields in FileMaker returned 0 instead).
//
// $metric: "weight" (体重) | "fat" (体脂肪率) | "muscle" (筋肉量) | "bmi"

#DECLARE($selection : cs.MeasurementsSelection; $metric : Text) : Variant

If ($selection.length=0)
	return Null
End if 

var $sum : Real
$sum:=0
var $count : Integer
$count:=0
var $entity : cs.MeasurementsEntity
For each ($entity; $selection)
	var $value : Real
	Case of 
		: ($metric="fat")
			$value:=$entity.bodyFat
		: ($metric="muscle")
			$value:=$entity.muscleMass
		: ($metric="bmi")
			$value:=$entity.bmi
		Else 
			$value:=$entity.weightOrZero
	End case 
	If ($value>0)
		$sum:=$sum+$value
		$count:=$count+1
	End if 
End for each 

If ($count=0)
	return Null
End if 
return Round($sum/$count; 2)
