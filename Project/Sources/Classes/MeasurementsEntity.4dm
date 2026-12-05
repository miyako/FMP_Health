// MeasurementsEntity — one health measurement (FileMaker `log` record).
//
// The FileMaker file carried these as calculation fields:
//     c年 / c月 / c日 / c年月   -> computed on the fly (properties below)
//     cBMI                     -> get bmi
//     c筋肉量                  -> get muscleMass
// A ported record therefore stores only what the user typed.
//
// 4D evaluates arithmetic left to right with no precedence (4dlang
// pitfalls), so BMI and muscle mass parenthesise every sub-expression.

Class extends Entity

// 体温 does not take part in any calculation, but the value may be Null for
// a record saved before the column existed; every getter below tolerates it.

local Function get weightOrZero() : Real
	var $v : Variant
	$v:=This.weight
	If (Value type($v)=Is real)
		return $v
	End if 
	return 0

local Function get bmi() : Real
	var $h : Real
	var $w : Real
	$h:=This.person.heightCm
	$w:=This.weightOrZero
	If (($h<=0) || ($w<=0))
		return 0
	End if 
	var $m : Real
	$m:=($h/100)
	return Round($w/($m*$m); 1)

local Function get muscleMass() : Real
	var $w : Real
	var $fat : Real
	$w:=This.weightOrZero
	$fat:=This.bodyFat
	If (($w<=0) || ($fat<=0))
		return 0
	End if 
	return Round($w*(1-($fat/100)); 1)

local Function get dayLabel() : Text
	If (This.measuredOn=Null)
		return ""
	End if 
	return String(This.measuredOn; "yyyy/MM/dd")

local Function get yearMonthLabel() : Text
	If (This.measuredOn=Null)
		return ""
	End if 
	return String(This.measuredOn; "yyyy年MM月")
