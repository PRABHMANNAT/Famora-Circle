import Foundation

struct HealthKitAggregator: Sendable {
    private let dateFormatter: DateFormatter

    init(calendar: Calendar) {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        self.dateFormatter = formatter
    }

    func aggregate(
        personID: UUID,
        from startDate: Date,
        through endDate: Date,
        calendar: Calendar,
        samples: HealthSampleBatch
    ) -> [DailyHealthSnapshotDraft] {
        let days = daysByKey(from: startDate, through: endDate, calendar: calendar)

        return days.map { day in
            let dayEnd = calendar.date(byAdding: .day, value: 1, to: day.start)!
            let quantities = samples.quantities.filter { $0.endDate > day.start && $0.startDate < dayEnd }
            let sleepIntervals = samples.sleepIntervals.filter { $0.endDate > day.start && $0.startDate < dayEnd }
            let workouts = samples.workouts.filter { $0.endDate > day.start && $0.startDate < dayEnd }

            return DailyHealthSnapshotDraft(
                personID: personID,
                snapshotDate: day.key,
                steps: roundedInt(sum(.steps, quantities, dayStart: day.start, dayEnd: dayEnd)),
                activeEnergyKcal: roundedDouble(sum(.activeEnergy, quantities, dayStart: day.start, dayEnd: dayEnd)),
                exerciseMinutes: roundedInt(sum(.exerciseMinutes, quantities, dayStart: day.start, dayEnd: dayEnd)),
                sleepMinutes: mergedIntervalMinutes(sleepIntervals, dayStart: day.start, dayEnd: dayEnd),
                restingHeartRate: average(.restingHeartRate, quantities),
                averageHeartRate: average(.heartRate, quantities),
                hrvMs: average(.heartRateVariability, quantities),
                oxygenSaturationPct: average(.oxygenSaturation, quantities).map { $0 * 100 },
                weightKg: latestValue(.weight, quantities),
                workoutsCount: workouts.isEmpty ? nil : workouts.count,
                recoveryScore: nil
            )
        }
    }

    func upsertPayloads(from drafts: [DailyHealthSnapshotDraft]) -> [DailyHealthSnapshotUpsert] {
        drafts.map(DailyHealthSnapshotUpsert.init)
    }

    private func daysByKey(from startDate: Date, through endDate: Date, calendar: Calendar) -> [(key: String, start: Date)] {
        var days: [(String, Date)] = []
        var cursor = calendar.startOfDay(for: startDate)
        let finalDay = calendar.startOfDay(for: endDate)

        while cursor <= finalDay {
            days.append((dateFormatter.string(from: cursor), cursor))
            cursor = calendar.date(byAdding: .day, value: 1, to: cursor)!
        }

        return days
    }

    private func sum(
        _ kind: HealthMetricKind,
        _ quantities: [HealthQuantitySample],
        dayStart: Date,
        dayEnd: Date
    ) -> Double? {
        let values = quantities.filter { $0.kind == kind }.map { sample in
            proratedValue(sample, dayStart: dayStart, dayEnd: dayEnd)
        }
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +)
    }

    private func proratedValue(_ sample: HealthQuantitySample, dayStart: Date, dayEnd: Date) -> Double {
        let overlapStart = max(sample.startDate, dayStart)
        let overlapEnd = min(sample.endDate, dayEnd)
        let sampleDuration = sample.endDate.timeIntervalSince(sample.startDate)

        guard sampleDuration > 0 else {
            return sample.value
        }

        let overlapDuration = max(0, overlapEnd.timeIntervalSince(overlapStart))
        return sample.value * (overlapDuration / sampleDuration)
    }

    private func average(_ kind: HealthMetricKind, _ quantities: [HealthQuantitySample]) -> Double? {
        let values = quantities.filter { $0.kind == kind }.map(\.value)
        guard !values.isEmpty else { return nil }
        return roundedDouble(values.reduce(0, +) / Double(values.count))
    }

    private func latestValue(_ kind: HealthMetricKind, _ quantities: [HealthQuantitySample]) -> Double? {
        quantities
            .filter { $0.kind == kind }
            .max { $0.endDate < $1.endDate }
            .map { roundedDouble($0.value) }
    }

    private func mergedIntervalMinutes(
        _ intervals: [HealthIntervalSample],
        dayStart: Date,
        dayEnd: Date
    ) -> Int? {
        let clipped = intervals
            .filter { $0.kind == .sleep }
            .compactMap { interval -> (Date, Date)? in
                let start = max(interval.startDate, dayStart)
                let end = min(interval.endDate, dayEnd)
                return end > start ? (start, end) : nil
            }
            .sorted { $0.0 < $1.0 }

        guard !clipped.isEmpty else { return nil }

        var merged: [(Date, Date)] = []
        for interval in clipped {
            guard let last = merged.last else {
                merged.append(interval)
                continue
            }

            if interval.0 <= last.1 {
                merged[merged.count - 1] = (last.0, max(last.1, interval.1))
            } else {
                merged.append(interval)
            }
        }

        let seconds = merged.reduce(0.0) { total, interval in
            total + interval.1.timeIntervalSince(interval.0)
        }
        return Int((seconds / 60).rounded())
    }

    private func roundedInt(_ value: Double?) -> Int? {
        value.map { Int($0.rounded()) }
    }

    private func roundedDouble(_ value: Double?) -> Double? {
        value.map(roundedDouble)
    }

    private func roundedDouble(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }
}
