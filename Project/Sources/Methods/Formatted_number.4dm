// Formatted_number — String() that returns the placeholder for a missing value.
//
// $value : Variant  number or Null
// $format : Text    ICU pattern (##0.0)
// $empty : Text     text used when the value is empty (default "-")

#DECLARE($value : Variant; $format : Text; $empty : Text) : Text

If (Count parameters<3)
	$empty:="-"
End if 
If (Value type($value)#Is real)
	return $empty
End if 
If ($value=0)
	return $empty
End if 
return String($value; $format)
