import Foundation

/// 当前时刻的情境标签快照，供 Widget 与摇一摇共用同一套打分逻辑。
struct ContextSnapshot: Equatable {
    let dayKey: String
    let season: String
    let month: Int
    let weekday: Int
    let dayPart: String
    let festivals: Set<String>
    let weather: String?
    let tempBand: String?
    let solarTerm: String?
    let geoRegion: String
    let altitudeBand: String
    let geoCell: String?
    let locationSource: String
    let localeID: String
    /// 与主天气并存的标签，例如晴天同时有风时的 `weather:windy`。
    let supplementalTags: Set<String>

    init(
        dayKey: String,
        season: String,
        month: Int,
        weekday: Int,
        dayPart: String,
        festivals: Set<String>,
        weather: String?,
        tempBand: String?,
        solarTerm: String?,
        geoRegion: String,
        altitudeBand: String,
        geoCell: String?,
        locationSource: String,
        localeID: String,
        supplementalTags: Set<String> = []
    ) {
        self.dayKey = dayKey
        self.season = season
        self.month = month
        self.weekday = weekday
        self.dayPart = dayPart
        self.festivals = festivals
        self.weather = weather
        self.tempBand = tempBand
        self.solarTerm = solarTerm
        self.geoRegion = geoRegion
        self.altitudeBand = altitudeBand
        self.geoCell = geoCell
        self.locationSource = locationSource
        self.localeID = localeID
        self.supplementalTags = supplementalTags
    }

    /// 扁平标签集，用于 `onlyWhen` / `boost` 匹配。
    var activeTags: Set<String> {
        var tags: Set<String> = [
            "season:\(season)",
            "month:\(month)",
            "month_day:\(dayKey.dropFirst(5))",
            "weekday:\(weekday)",
            "daypart:\(dayPart)",
            "geo:\(geoRegion)",
            "altitude:\(altitudeBand)",
            "location:\(locationSource)",
            "locale:\(localeID)",
        ]
        for f in festivals {
            tags.insert("festival:\(f)")
        }
        if let solarTerm {
            tags.insert("solar_term:\(solarTerm)")
        }
        if let weather {
            tags.insert("weather:\(weather)")
        }
        if let tempBand {
            tags.insert("temp:\(tempBand)")
            // 零下仍然算冷，已有的 temp:cold 加权不会在最冷的那天失效。
            if tempBand == "freezing" {
                tags.insert("temp:cold")
            }
        }
        tags.formUnion(supplementalTags)
        if let geoCell {
            tags.insert("geo_cell:\(geoCell)")
        }
        return tags
    }

    /// 与情境相关的稳定指纹，用于 Widget 日种子。
    var selectionFingerprint: String {
        let parts = [
            season,
            String(month),
            solarTerm ?? "",
            festivals.sorted().joined(separator: ","),
            weather ?? "",
            tempBand ?? "",
            geoRegion,
            geoCell ?? "",
            altitudeBand,
            locationSource,
            supplementalTags.sorted().joined(separator: ","),
        ]
        return parts.joined(separator: "|")
    }
}
