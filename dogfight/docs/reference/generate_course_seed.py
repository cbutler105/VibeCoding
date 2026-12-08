"""Generates icc_course_seed.sql from icc_course.json. Do not hand-edit the SQL; edit the JSON and rerun:
   python generate_course_seed.py"""
import json, pathlib
here = pathlib.Path(__file__).parent
c = json.loads((here / "icc_course.json").read_text())
q = lambda s: "N'" + str(s).replace("'", "''") + "'"
L = ["-- GENERATED from icc_course.json by generate_course_seed.py. Do not edit by hand.",
     f"-- Source: {c['source']['document']} rev. {c['source']['revision']} (captured {c['source']['capturedOn']})",
     "-- Target: Azure SQL. Idempotent: deletes and re-inserts the ICC course inside one transaction.",
     "SET XACT_ABORT ON;", "BEGIN TRANSACTION;", "",
     f"DELETE FROM dbo.HoleYardage WHERE CourseId = {q(c['courseId'])};",
     f"DELETE FROM dbo.Hole        WHERE CourseId = {q(c['courseId'])};",
     f"DELETE FROM dbo.TeeRating   WHERE CourseId = {q(c['courseId'])};",
     f"DELETE FROM dbo.Tee         WHERE CourseId = {q(c['courseId'])};",
     f"DELETE FROM dbo.Course      WHERE CourseId = {q(c['courseId'])};", "",
     "INSERT INTO dbo.Course (CourseId, Name, ShortName, Established, Address, Phone, Website, ParOut, ParIn, ParTotal, SourceRevision)",
     f"VALUES ({q(c['courseId'])}, {q(c['name'])}, {q(c['shortName'])}, {c['established']}, {q(c['address'])}, {q(c['phone'])}, {q(c['website'])}, "
     f"{c['par']['out']}, {c['par']['in']}, {c['par']['total']}, {q(c['source']['revision'])});", "",
     "INSERT INTO dbo.Tee (CourseId, TeeName, SortOrder, IsCombo, IsActive, PrimaryColor, SecondaryColor, YardsOut, YardsIn, YardsTotal) VALUES"]
rows = []
for t in c["tees"]:
    col = t["colors"] + [None]
    rows.append(f"  ({q(c['courseId'])}, {q(t['name'])}, {t['sortOrder']}, {int(t['isCombo'])}, {int(t['activeByDefault'])}, "
                f"{q(col[0])}, {q(col[1]) if col[1] else 'NULL'}, {t['yardage']['out']}, {t['yardage']['in']}, {t['yardage']['total']})")
L.append(",\n".join(rows) + ";"); L.append("")
L.append("INSERT INTO dbo.TeeRating (CourseId, TeeName, RatingSet, CourseRating, Slope, Par) VALUES")
rows = []
for t in c["tees"]:
    for rs, key in (("M", "men"), ("F", "ladies")):
        r = t["ratings"][key]
        if r: rows.append(f"  ({q(c['courseId'])}, {q(t['name'])}, '{rs}', {r['courseRating']:.1f}, {r['slope']}, {r['par']})")
L.append(",\n".join(rows) + ";"); L.append("")
L.append("INSERT INTO dbo.Hole (CourseId, HoleNumber, Par, StrokeIndexMen, StrokeIndexLadies) VALUES")
L.append(",\n".join(f"  ({q(c['courseId'])}, {h['number']}, {h['par']}, {h['strokeIndexMen']}, {h['strokeIndexLadies']})" for h in c["holes"]) + ";")
L.append("")
L.append("INSERT INTO dbo.HoleYardage (CourseId, HoleNumber, TeeName, Yards) VALUES")
L.append(",\n".join(f"  ({q(c['courseId'])}, {h['number']}, {q(t)}, {y})" for h in c["holes"] for t, y in h["yards"].items()) + ";")
L += ["", "COMMIT TRANSACTION;", ""]
(here / "icc_course_seed.sql").write_text("\n".join(L))
print("wrote icc_course_seed.sql", len(L), "lines")
