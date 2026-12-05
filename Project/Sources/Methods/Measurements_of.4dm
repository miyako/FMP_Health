// Measurements_of — every measurement of one member, newest first.
//
// A relation attribute ($person.measurements) is cached on the entity
// instance, so a record inserted through the same instance does not show up in
// it. Every reload in this project therefore goes through this explicit query.

#DECLARE($personID : Integer) : cs.MeasurementsSelection

var $selection : cs.MeasurementsSelection
$selection:=ds.Measurements.query("personID = :1"; $personID)
return $selection.orderBy("measuredOn desc")
