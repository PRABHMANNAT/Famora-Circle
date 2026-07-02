# Apple Health Sync

Circle reads Apple Health data only after the user taps **Connect Apple Health**.

## Capability

The iOS target has the HealthKit entitlement enabled in `Circle.entitlements`:

```xml
<key>com.apple.developer.healthkit</key>
<true/>
```

In Xcode, this appears as the **HealthKit** capability.

## Usage Description

`NSHealthShareUsageDescription` is set to:

> Circle uses your selected Apple Health data to build your private daily summary and, only with your permission, share it with your family or doctor.

`NSHealthUpdateUsageDescription` is intentionally not present because this task reads from Apple Health and does not write data to Apple Health.

Clinical Health Records are not requested.

## Read Categories

The app requests read access for step count, active energy, Apple exercise time, sleep analysis, heart rate, resting heart rate, HRV SDNN, body mass and workouts. Oxygen saturation is behind a separate opt-in toggle.

## Privacy Behavior

HealthKit read permission is controlled by iOS. Circle never treats an empty query as proof that data does not exist, and removal from Circle deletes imported cloud summaries only. It never deletes Apple Health data.
