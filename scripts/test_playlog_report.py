"""playlog-report.py のテスト。

`python3 -I` ではスクリプトのあるフォルダが sys.path に入らず、ファイル名にハイフンもあるので、
import せず subprocess で走らせる。
"""
import json
import os
import subprocess
import sys
import tempfile
import unittest

SCRIPT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "playlog-report.py")


def line(start, seconds, **kw):
    d = {"berry": 0, "build": "3", "events": [], "foods": {}, "pet": 0, "poke": 0,
         "replays": {}, "seconds": seconds, "shelf": 0, "start": start, "tasted": 0,
         "v1Backup": False, "zukanOpens": 0}
    d.update(kw)
    return json.dumps(d, sort_keys=True)


def run_report(lines):
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, "playlog.jsonl")
        with open(path, "w", encoding="utf-8") as f:
            f.write("\n".join(lines) + "\n")
        r = subprocess.run([sys.executable, "-I", SCRIPT, path],
                           capture_output=True, text=True, encoding="utf-8")
    return r


class ReportTests(unittest.TestCase):
    def setUp(self):
        self.lines = [
            line("2026-12-06T01:00:00Z", 200, events=["newFood:bathe"], foods={"nap": 2}),
            line("2026-12-06T02:00:00Z", 60, foods={"bathe": 1}, zukanOpens=1, replays={"nap": 1}),
            line("2026-12-07T03:00:00Z", 30),
            "{broken",
        ]
        self.r = run_report(self.lines)
        self.out = self.r.stdout.splitlines()

    def test_one_row_per_day(self):
        self.assertEqual(self.r.returncode, 0, self.r.stderr)
        rows = [l for l in self.out if l.startswith("| 2026-")]
        self.assertEqual(len(rows), 2)
        self.assertTrue(rows[0].startswith("| 2026-12-06"))
        self.assertTrue(rows[1].startswith("| 2026-12-07"))

    def test_totals_for_dec06(self):
        row = [l for l in self.out if l.startswith("| 2026-12-06")][0]
        self.assertIn("2 | 4分20秒 | 1 |", row)
        self.assertIn("bathe○", row)
        self.assertIn("nap×2", row)

    def test_unreadable_count(self):
        self.assertEqual(self.out[-1], "読めない行: 1")

    def test_utc_start_becomes_jst_day(self):
        r = run_report([line("2026-12-06T16:00:00Z", 10)])
        rows = [l for l in r.stdout.splitlines() if l.startswith("| 2026-")]
        self.assertEqual(len(rows), 1)
        self.assertTrue(rows[0].startswith("| 2026-12-07"))

    def test_unreadable_zero_is_printed(self):
        r = run_report([line("2026-12-06T01:00:00Z", 10)])
        self.assertEqual(r.stdout.splitlines()[-1], "読めない行: 0")

    def test_new_food_not_fed_and_later_session(self):
        r = run_report([
            line("2026-12-06T01:00:00Z", 10, events=["newFood:bathe", "newFood:nap"]),
            line("2026-12-06T02:00:00Z", 10, foods={"nap": 1}),
            # 別の日にあげても数えない
            line("2026-12-07T02:00:00Z", 10, foods={"bathe": 1}),
        ])
        row = [l for l in r.stdout.splitlines() if l.startswith("| 2026-12-06")][0]
        self.assertIn("bathe×", row)
        self.assertIn("nap○", row)

    def test_order_by_start_not_file_order(self):
        # ファイル上は後の回が先でも、start 順で「同じ回か後の回」を判定する
        r = run_report([
            line("2026-12-06T05:00:00Z", 10, foods={"bathe": 1}),
            line("2026-12-06T01:00:00Z", 10, events=["newFood:bathe"]),
        ])
        row = [l for l in r.stdout.splitlines() if l.startswith("| 2026-12-06")][0]
        self.assertIn("bathe○", row)

    def test_three_minutes_and_builds(self):
        r = run_report([
            line("2026-12-06T01:00:00Z", 180, build="3"),
            line("2026-12-06T02:00:00Z", 179, build="4"),
        ])
        row = [l for l in r.stdout.splitlines() if l.startswith("| 2026-12-06")][0]
        self.assertIn("| 2 | 5分59秒 | 1 |", row)
        self.assertIn("3, 4", row)


if __name__ == "__main__":
    unittest.main()
