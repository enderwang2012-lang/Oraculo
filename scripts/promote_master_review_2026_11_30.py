#!/usr/bin/env python3
"""Apply the confirmed full-corpus review and 2027 Q1 selections."""
from __future__ import annotations

import argparse
import csv
import hashlib
import json
from collections import Counter
from pathlib import Path
from xml.etree import ElementTree as ET
from zipfile import ZipFile

from import_corpus_review import (
    OOXML_NS,
    _cell_text,
    _column_name,
    _shared_strings,
    _worksheet_paths,
)
from reset_corpus_review import (
    EDITORIAL_THEME_TO_EMOTION,
    cadence_group,
    editorial_theme,
    semantic_cluster,
)

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "starbucks_now_passphrases.csv"
BASELINE = ROOT / "review/corpus_master_review_2026_11_30.csv"
CANDIDATES = ROOT / "review/corpus_candidates_2027_01_03_v1.csv"
SELECTED = ROOT / "review/corpus_candidates_2027_01_03_selected.csv"
COMPLETED = ROOT / "review/corpus_master_review_2026_11_30_completed.csv"
RECEIPT = ROOT / "review/corpus_release_2026_11_30.json"

TRANSLATIONS = {
    "A01": "On a whim",
    "A02": "In a style of your own",
    "A05": "Lost in thought",
    "A06": "Without giving it away",
    "A07": "Still wanting more",
    "A08": "Half understanding",
    "A09": "Off on a tangent",
    "A10": "Between the lines",
    "A11": "Neither near nor far",
    "A12": "A knowing smile",
    "A14": "A little absent-minded",
    "A15": "A flavor of its own",
    "A16": "Why not",
    "A17": "To be continued",
    "A18": "A little less knowing",
    "A19": "Half dreaming, half awake",
    "A20": "Quietly sure",
    "A21": "Still on my mind",
    "A22": "Unexpected",
    "A23": "Just what I had in mind",
    "A24": "It's a promise",
    "B01": "The year begins anew",
    "B02": "Hello, new year",
    "B03": "A gift for every year",
    "B04": "After Laba, the new year draws near",
    "B05": "The new year is in the air",
    "B06": "Getting ready for the new year",
    "B07": "Happy Lunar New Year's Eve",
    "B08": "Abundance, year after year",
    "B09": "Joy for the whole family",
    "B10": "Good fortune in the new spring",
    "B11": "Wishing you prosperity",
    "B12": "Full of festive cheer",
    "B13": "Welcome, god of wealth",
    "B14": "A heart that belongs",
    "B15": "With you is enough",
    "B16": "The feeling is mutual",
    "B17": "A full moon, a circle complete",
    "B18": "A welcoming glow",
    "B19": "Lantern Festival joy",
    "B20": "The spring dragon lifts its head",
    "B21": "Look up to joy",
    "B22": "A mind of your own",
    "B23": "A grace of one's own",
    "B24": "A tree in fresh green",
    "C01": "Homeward through a snowy night",
    "C02": "Slanting shadows",
    "C03": "Night talk by the fire",
    "C04": "The east wind thaws the ice",
    "C05": "Spring comes to the world",
    "C06": "New peach charms replace the old",
    "C07": "Hometown, tonight",
    "C08": "The lantern market, bright as day",
    "C09": "A sudden glance back",
    "C10": "Good rain knows its season",
    "C11": "Thunder wakes the spring",
    "C12": "Grass green afar, gone up close",
    "C13": "Spring stirs on red apricot boughs",
    "C14": "The east wind, a familiar face",
    "C15": "Sleeping through the spring dawn",
    "C16": "The east wind returns with spring",
    "C17": "Sleeping to rain on a painted boat",
    "C18": "The second month's wind, like scissors",
    "C19": "Early orioles vie for sunlit trees",
    "C20": "Spring wind, fragrant flowers and grass",
    "C21": "New Year's Day",
    "C22": "Here Comes The Sun",
    "C23": "An apple in one hand",
    "C24": "In spring",
    "U01": "The empty rice shop",
}

# Lunar dates and editorial windows retain their year. They must never become
# recurring MM-DD rules merely because the review concerns a single quarter.
CALENDAR_WINDOWS = {
    "q1_2027_laba": ("腊八", "2027-01-15", "2027-01-15"),
    "q1_2027_year_end": ("腊月至除夕", "2027-01-15", "2027-02-05"),
    "q1_2027_little_new_year": ("小年常见窗口", "2027-01-30", "2027-01-31"),
    "q1_2027_new_year_eve": ("农历除夕", "2027-02-05", "2027-02-05"),
    "q1_2027_family_greetings": ("除夕至春节祝语窗口", "2027-02-05", "2027-02-12"),
    "q1_2027_spring_greetings": ("春节祝语窗口", "2027-02-06", "2027-02-12"),
    "q1_2027_wealth_day": ("正月初五", "2027-02-10", "2027-02-10"),
    "q1_2027_new_year_day": ("正月初一", "2027-02-06", "2027-02-06"),
    "q1_2027_lantern_day": ("元宵当日", "2027-02-20", "2027-02-20"),
    "q1_2027_dragon_head": ("农历二月二", "2027-03-09", "2027-03-09"),
    "q1_2027_march_equinox": ("春分至三月末", "2027-03-21", "2027-03-31"),
    "q1_2027_lunar_second_month": ("农历二月本批窗口", "2027-03-08", "2027-03-31"),
    "q1_2027_equinox_day": ("春分当日", "2027-03-21", "2027-03-21"),
}

WINDOW_BY_CANDIDATE = {
    "B04": "laba", "B05": "year_end", "B06": "little_new_year",
    "B07": "new_year_eve", "B08": "family_greetings", "B09": "family_greetings",
    "B10": "spring_greetings", "B11": "spring_greetings", "B12": "spring_greetings",
    "B13": "wealth_day", "B17": "lantern_day", "B18": "lantern_day",
    "B19": "lantern_day", "B20": "dragon_head", "B21": "dragon_head",
    "C06": "new_year_day", "C07": "new_year_eve", "C08": "lantern_day",
    "C09": "lantern_day", "C15": "march_equinox",
    "C18": "lunar_second_month", "C22": "equinox_day",
}

CADENCE_OVERRIDES = {
    **{f"A{number:02d}": "idiom_short" for number in range(1, 25) if number != 14},
    "A14": "mood_state",
    **{
        f"B{number:02d}": "festival_greeting"
        for number in (1, 3, 7, 9, 10, 11, 12, 13, 21)
    },
    "B14": "relational_phrase", "B15": "relational_phrase",
    "B16": "relational_phrase", "B18": "seasonal_phrase",
    "B20": "seasonal_phrase", "B22": "stance_short", "B24": "seasonal_phrase",
    "C02": "short_image", "C03": "seasonal_phrase", "C05": "seasonal_phrase",
    "C07": "time_observation", "C09": "mood_state", "C12": "landscape_image",
    "C15": "seasonal_phrase", "C24": "seasonal_phrase",
}

SOURCE_FIELDS = ["id", "phrase", "approx_period", "theme", "source_id", "evidence", "notes"]
REVIEW_FIELDS = [
    "id", "phrase", "english", "sourceTheme", "evidence", "sourceId",
    "sourceCategory", "rightsStatus", "reviewBasis", "decision", "reviewCode",
    "lifecycle", "proposedPhrase", "proposedEnglish", "editorialTheme",
    "emotionTheme", "semanticCluster", "cadenceGroup", "englishStatus",
    "dispatchStatus", "dispatchConstraint", "reviewerNote", "reviewReason",
]


def load_json(path: str) -> dict:
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def load_csv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8-sig", newline="") as handle:
        return list(csv.DictReader(handle))


def write_csv(path: Path, fields: list[str], rows: list[dict]) -> None:
    with path.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields, lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def write_json(path: str, value: object) -> None:
    (ROOT / path).write_text(
        json.dumps(value, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def read_review(path: Path) -> dict[str, dict[str, str]]:
    with ZipFile(path) as archive:
        strings = _shared_strings(archive)
        sheet = _worksheet_paths(archive)["候选评审"]
        xml = ET.fromstring(archive.read(sheet))
        result = {}
        for row in xml.findall(f".//{{{OOXML_NS}}}sheetData/{{{OOXML_NS}}}row"):
            if int(row.attrib["r"]) < 6:
                continue
            values = {
                _column_name(cell.attrib["r"]): _cell_text(cell, strings).strip()
                for cell in row.findall(f"{{{OOXML_NS}}}c")
            }
            pid = values.get("A", "")
            if not pid:
                continue
            if pid in result:
                raise SystemExit(f"Duplicate review ID: {pid}")
            if values.get("C", "") not in {"", "通过", "舍弃", "调整"}:
                raise SystemExit(f"Invalid review decision: {pid}")
            result[pid] = values
        return result


def dispatch_for(candidate_id: str) -> dict:
    only_when = []
    exclusive = False
    if candidate_id in WINDOW_BY_CANDIDATE:
        only_when = ["festival:q1_2027_" + WINDOW_BY_CANDIDATE[candidate_id]]
        exclusive = (candidate_id.startswith("B") and candidate_id != "B05") or candidate_id in {
            "C06", "C07", "C08", "C09", "C22",
        }
    elif candidate_id in {"B01", "B02", "B03"}:
        only_when = ["month_day:01-01", "month_day:01-02"]
        exclusive = True
    elif candidate_id in {"B14", "B15", "B16"}:
        only_when = ["month_day:02-14"]
        exclusive = True
    elif candidate_id in {"B22", "B23"}:
        only_when = ["month_day:03-08"]
        exclusive = True
    elif candidate_id == "B24":
        only_when = ["month_day:03-12"]
        exclusive = True
    elif candidate_id == "C01":
        only_when = ["solar_term:xiaohan", "solar_term:dahan"]
    elif candidate_id == "C02":
        only_when = [
            "solar_term:xiaohan", "solar_term:dahan",
            "solar_term:lichun", "solar_term:yushui",
        ]
    elif candidate_id == "C03":
        only_when = ["solar_term:dahan"]
    elif candidate_id in {"C04", "C05"}:
        only_when = ["solar_term:lichun"]
    elif candidate_id == "C10":
        only_when = ["solar_term:yushui"]
    elif candidate_id == "C11":
        only_when = ["solar_term:jingzhe"]
    elif candidate_id == "C21":
        only_when = ["month_day:01-01"]
        exclusive = True
    elif candidate_id == "C23":
        only_when = ["month_day:03-01"]
    elif candidate_id == "U01":
        only_when = [f"month_day:03-{day:02d}" for day in range(1, 8)]
    elif candidate_id.startswith("C"):
        only_when = ["month:3"]
    dispatch = {"universal": not only_when, "onlyWhen": only_when, "boost": []}
    if only_when:
        dispatch["dateBinding"] = {
            "mode": "exclusive" if exclusive else "boost",
            "rules": only_when,
            "priority": 100 if exclusive else 10,
        }
    return dispatch


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--workbook", type=Path, required=True)
    parser.add_argument("--apply", action="store_true")
    args = parser.parse_args()

    workbook = read_review(args.workbook)
    baseline = load_csv(BASELINE)
    candidates = {row["candidate_id"]: row for row in load_csv(CANDIDATES)}
    source = load_csv(SOURCE)
    review = load_json("config/phrase_editorial_review.json")
    english = load_json("scripts/phrases_en.json")
    overrides = load_json("config/phrase_dispatch_overrides.json")
    festivals = load_json("config/festivals_cn.json")
    vocabulary = load_json("config/tag_vocabulary.json")
    if len(source) != 310 or Counter(x["decision"] for x in review.values()) != {
        "keep": 223, "retire": 87,
    }:
        raise SystemExit("Expected the untouched v13 editorial baseline")

    retired_now = []
    selected = []
    completed = []
    for old in baseline:
        pid = old["record_id"]
        row = workbook[pid]
        if row.get("B") != old["phrase"] or row.get("F") != old["current_state"]:
            raise SystemExit(f"Unexpected direct baseline change: {pid}")
        decision = row.get("C", "")
        if old["current_state"] == "历史已退出":
            resolved = "维持退出"
            if decision == "通过" or row.get("D") or row.get("H"):
                raise SystemExit(f"Retired row cannot be restored in this release: {pid}")
        else:
            resolved = "舍弃" if decision == "舍弃" else "通过"
        if row.get("E"):
            raise SystemExit(f"Unprocessed reviewer note: {pid}: {row['E']}")
        if pid.startswith("sb_"):
            entry = review[pid]
            if resolved == "舍弃":
                retired_now.append(pid)
                entry.update({
                    "decision": "retire", "lifecycle": "retired",
                    "reviewCode": "user_retired_2026_11_30",
                    "reviewReason": "退出：用户在 2026-11-30 全量评审中明确舍弃。",
                })
            if row.get("D") or row.get("H"):
                if pid not in {"sb_265", "sb_289"}:
                    raise SystemExit(f"Unprocessed rewrite: {pid}")
                text = row.get("D") or old["phrase"]
                text_en = row.get("H") or "Curiosity"
                entry.update({
                    "proposedPhrase": text, "proposedEnglish": text_en,
                    "english": text_en, "englishStatus": "approved",
                    "reviewCode": "user_rewrite_2026_11_30",
                    "reviewReason": "保留：采用用户 2026-11-30 全量评审确认的改稿。",
                })
                english[pid] = text_en
                if pid == "sb_289":
                    entry["cadenceGroup"] = "mood_state"
            if decision or row.get("D") or row.get("H"):
                note = f"2026-11-30 全量评审：{resolved}。"
                entry["reviewerNote"] = "；".join(filter(None, [
                    entry.get("reviewerNote", ""), note,
                ]))
        elif resolved == "通过":
            selected.append({**candidates[pid], "english": TRANSLATIONS[pid]})
        completed.append({
            **old,
            "review_decision": decision,
            "proposed_phrase": row.get("D", ""),
            "proposed_english": row.get("H", ""),
            "user_note": row.get("E", ""),
            "resolved_decision": resolved,
        })

    additions = {pid: row for pid, row in workbook.items() if pid.startswith("U") and row.get("B")}
    if set(additions) != {"U01"} or any(
        additions["U01"].get(key) != value
        for key, value in {"B": "空空的米店", "I": "日期典故", "J": "三月初"}.items()
    ):
        raise SystemExit("Unexpected user additions")
    if (
        len(retired_now) != 32 or len(selected) != 69
        or {key for key in candidates if workbook[key].get("C") == "舍弃"}
        != {"A03", "A04", "A13"}
    ):
        raise SystemExit("Review totals do not match the confirmed 261-row release")
    selected.append({
        "candidate_id": "U01", "group": "allusion", "phrase": "空空的米店",
        "english": TRANSLATIONS["U01"], "occasion": "三月初",
        "window_start": "2027-03-01", "window_end": "2027-03-07",
        "event_date": "", "source_kind": "user_seed_excerpt",
        "source_work": "米店", "source_creator": "张玮玮", "source_ref": "M03",
        "relation_kind": "explicit_month_in_work",
        "editorial_note": "用户新增；三月初按首周 3 月 1-7 日落地，保留原文。",
    })

    old_texts = {row["phrase"] for row in source}
    next_id = max(int(row["id"]) for row in source) + 1
    snapshots = []
    for candidate in selected:
        cid, text = candidate["candidate_id"], candidate["phrase"]
        if text in old_texts:
            raise SystemExit(f"Duplicate new phrase: {text}")
        old_texts.add(text)
        number, pid = str(next_id), f"sb_{next_id}"
        source_theme = {
            "general": "生活态度", "festival": "节日祝福", "allusion": "诗性意象",
        }[candidate["group"]]
        if cid in {"C21", "C22", "C23", "C24", "U01"}:
            source_theme = "歌曲与季节"
        source_id = "2027Q1/" + candidate["source_ref"]
        editorial_origin = candidate["source_kind"] == "editorial_phrase"
        evidence = (
            "user_provided" if cid == "U01"
            else "generated" if editorial_origin else "source_recorded"
        )
        source.append({
            "id": number, "phrase": text, "approx_period": "2027-Q1",
            "theme": source_theme, "source_id": source_id, "evidence": evidence,
            "notes": f"2026-11-30 全量评审入选 {cid}；{candidate['editorial_note']}",
        })
        theme = editorial_theme(text, source_theme)
        if candidate["group"] == "allusion":
            theme = "lyric_image"
        rule = dispatch_for(cid)
        overrides[pid] = rule
        english[pid] = candidate["english"]
        review[pid] = {
            "phrase": text, "sourceTheme": source_theme, "evidence": evidence,
            "sourceId": source_id,
            "sourceCategory": (
                "user_provided" if cid == "U01"
                else "editorial_original" if editorial_origin else "external_observed"
            ),
            "rightsStatus": "editorial_origin_recorded" if editorial_origin else "external_source_recorded_no_clearance_claim",
            "reviewBasis": "fresh_initial_content_review",
            "decision": "keep", "reviewCode": "approved_master_2026_11_30",
            "lifecycle": "active", "proposedPhrase": "", "proposedEnglish": "",
            "editorialTheme": theme, "emotionTheme": EDITORIAL_THEME_TO_EMOTION[theme],
            "semanticCluster": "lyric_image" if cid in {"C23", "U01"} else semantic_cluster(text, source_theme),
            "cadenceGroup": CADENCE_OVERRIDES.get(cid, cadence_group(text, source_theme)),
            "english": candidate["english"], "englishStatus": "approved",
            "dispatchStatus": "manual", "dispatchConstraint": rule["onlyWhen"],
            "reviewerNote": candidate["editorial_note"],
            "reviewReason": "保留：用户全量评审未改默认通过；历史退出项维持退出。",
        }
        snapshots.append({**candidate, "source_id": source_id, "assigned_id": number})
        if cid == "U01":
            completed.append({
                **{key: "" for key in baseline[0]},
                "record_id": cid, "phrase": text, "current_state": "用户新增",
                "theme": "日期典故", "window": "三月初",
                "resolved_decision": "通过",
            })
        next_id += 1

    existing_festivals = {item["id"] for item in festivals["festivals"]}
    for key, (name, start, end) in CALENDAR_WINDOWS.items():
        if key in existing_festivals:
            raise SystemExit(f"Calendar window already exists: {key}")
        festivals["festivals"].append({
            "id": key, "name": name,
            "ranges": [{"start": start, "end": end}],
            "pre_days": 0, "post_days": 0,
        })
    festivals["version"] += 1
    dimension = vocabulary["dimensions"]["festival"]
    dimension["desc"] = "节日与编辑日期窗口（与 config/festivals_cn.json 的 id 对齐）"
    dimension["values"].extend(CALENDAR_WINDOWS)
    if Counter(item["decision"] for item in review.values()) != {"keep": 261, "retire": 119}:
        raise SystemExit("Final editorial totals differ from the confirmed review")
    receipt = {
        "reviewedAt": "2026-11-30",
        "workbookSHA256": hashlib.sha256(args.workbook.read_bytes()).hexdigest(),
        "baselineVersion": 13,
        "rules": {
            "unmarkedActiveAndCandidates": "keep",
            "historicalRetired": "remain_retired",
            "earlyMarchUserAddition": "03-01 through 03-07",
        },
        "baselineActiveCount": 223, "retiredFromActive": retired_now,
        "historicalRetiredCount": 87, "retainedActiveCount": 191,
        "acceptedCandidateCount": 69, "userAdditionCount": 1,
        "finalActiveCount": 261, "sourceRowCount": len(source),
        "rejectedCandidates": ["A03", "A04", "A13"],
        "rewrites": {
            "sb_289": {"text": "好奇心", "textEn": "Curiosity"},
            "sb_265": {"text": "听从内心", "textEn": "follow your heart"},
        },
        "newIds": {row["candidate_id"]: f"sb_{row['assigned_id']}" for row in snapshots},
    }
    if not args.apply:
        print(json.dumps(receipt, ensure_ascii=False, indent=2))
        return
    write_csv(SOURCE, SOURCE_FIELDS, source)
    write_json("scripts/phrases_en.json", english)
    write_json("config/phrase_editorial_review.json", review)
    write_json("config/phrase_dispatch_overrides.json", overrides)
    write_json("config/festivals_cn.json", festivals)
    write_json("config/tag_vocabulary.json", vocabulary)
    write_json(str(RECEIPT.relative_to(ROOT)), receipt)
    selected_fields = [
        key for key in snapshots[0]
        if key not in {"review_decision", "proposed_phrase", "user_note", "status"}
    ]
    write_csv(SELECTED, selected_fields, [
        {key: row.get(key, "") for key in selected_fields} for row in snapshots
    ])
    write_csv(COMPLETED, list(completed[0]), completed)
    write_csv(ROOT / "review/corpus_review_2026_08_full.csv", REVIEW_FIELDS, [
        {
            "id": f"sb_{row['id']}",
            **{
                key: json.dumps(review[f"sb_{row['id']}"][key], ensure_ascii=False)
                if key == "dispatchConstraint" else review[f"sb_{row['id']}"][key]
                for key in REVIEW_FIELDS if key != "id"
            },
        }
        for row in source
    ])
    print(f"Applied full review: 380 source rows, 261 keep, 119 retire; {len(snapshots)} additions")


if __name__ == "__main__":
    main()
