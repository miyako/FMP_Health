// PersonsEntity — a gym member (FileMaker `person` record).
//
// FileMaker kept the newest measurement in unstored calculation fields on the
// person layout; here the readings are queried from the related measurements.

Class extends Entity

// Newest measurement for this member, or Null when the member has none.
local Function latestMeasurement() : cs.MeasurementsEntity
	return This.measurements.orderBy("measuredOn desc").first()
