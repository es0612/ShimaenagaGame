#!/usr/bin/env python3
"""遊びの記録（playlog.jsonl）から、日本時間の日ごとの物差しの表を Markdown で出す。

使い方: python3 -I scripts/playlog-report.py <playlog.jsonl>
標準ライブラリだけで動く。読めない行は飛ばし、最後に「読めない行: N」を出す。
"""
import json
import sys
from datetime import datetime
from zoneinfo import ZoneInfo

JST = ZoneInfo("Asia/Tokyo")
HEADER = ["日付", "回数", "合計", "3分以上", "ビルド", "食べ物",
          "新しい食べ物→あげた", "図鑑", "もう一度"]


def parse_line(text):
    """1 行を (開始時刻, 辞書) にする。読めなければ ValueError 等を投げる。"""
    d = json.loads(text)
    if not isinstance(d, dict):
        raise ValueError("not an object")
    start = datetime.fromisoformat(d["start"].replace("Z", "+00:00"))
    if start.tzinfo is None:
        raise ValueError("no timezone")
    seconds = d["seconds"]
    if isinstance(seconds, bool) or not isinstance(seconds, (int, float)):
        raise ValueError("bad seconds")
    for key in ("foods", "replays"):
        if not isinstance(d.get(key, {}), dict):
            raise ValueError("bad " + key)
    if not isinstance(d.get("events", []), list):
        raise ValueError("bad events")
    return start, d


def load(path):
    sessions, bad = [], 0
    with open(path, encoding="utf-8") as f:
        for raw in f:
            if not raw.strip():
                continue
            try:
                sessions.append(parse_line(raw))
            except (ValueError, KeyError, TypeError, AttributeError):
                bad += 1
    return sessions, bad


def fmt_duration(sec):
    sec = int(sec)
    return "%d分%d秒" % (sec // 60, sec % 60)


def fed_marks(day_sessions):
    """その日の newFood:X ごとに、同じ回か後の回で foods[X] >= 1 なら X○、なければ X×。"""
    marks, seen = [], set()
    for i, (_, d) in enumerate(day_sessions):
        for ev in d.get("events", []):
            if not isinstance(ev, str) or not ev.startswith("newFood:"):
                continue
            food = ev[len("newFood:"):]
            if food in seen:
                continue
            seen.add(food)
            fed = any(isinstance(s.get("foods", {}).get(food), (int, float))
                      and s["foods"][food] >= 1 for _, s in day_sessions[i:])
            marks.append(food + ("○" if fed else "×"))
    return ", ".join(marks) or "-"


def sum_counts(day_sessions, key):
    total = {}
    for _, d in day_sessions:
        for k, v in d.get(key, {}).items():
            if isinstance(v, (int, float)) and not isinstance(v, bool):
                total[k] = total.get(k, 0) + v
    return total


def row_for(day, day_sessions):
    total_sec = sum(d["seconds"] for _, d in day_sessions)
    long_count = sum(1 for _, d in day_sessions if d["seconds"] >= 180)
    builds = sorted({str(d.get("build", "?")) for _, d in day_sessions})
    foods = sum_counts(day_sessions, "foods")
    foods_text = ", ".join("%s×%d" % (k, v) for k, v in
                           sorted(foods.items(), key=lambda kv: (-kv[1], kv[0]))) or "-"
    zukan = sum(d.get("zukanOpens", 0) for _, d in day_sessions
                if isinstance(d.get("zukanOpens", 0), (int, float)))
    replays = sum(sum_counts(day_sessions, "replays").values())
    return [day, str(len(day_sessions)), fmt_duration(total_sec), str(long_count),
            ", ".join(builds), foods_text, fed_marks(day_sessions),
            str(int(zukan)), str(int(replays))]


def render(sessions, bad):
    days = {}
    for start, d in sorted(sessions, key=lambda x: x[0]):
        days.setdefault(start.astimezone(JST).strftime("%Y-%m-%d"), []).append((start, d))
    out = ["| " + " | ".join(HEADER) + " |",
           "|" + "|".join(["---"] * len(HEADER)) + "|"]
    for day in sorted(days):
        out.append("| " + " | ".join(row_for(day, days[day])) + " |")
    out.append("")
    out.append("読めない行: %d" % bad)
    return "\n".join(out)


def main(argv):
    if len(argv) != 2:
        print("使い方: python3 -I scripts/playlog-report.py <playlog.jsonl>", file=sys.stderr)
        return 2
    sessions, bad = load(argv[1])
    print(render(sessions, bad))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
