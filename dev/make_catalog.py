#!/usr/bin/env python3
"""Generate Project/Sources/catalog.4DCatalog for FMP_Health.

The port of the FileMaker sample app 0116 (健康管理) uses three tables:

    Persons       <- person
    Measurements  <- log
    Settings      <- systemDefault

FileMaker's own framework columns (作成情報タイムスタンプ, 作成者, ... and the
gSystem global table) are deliberately not ported; see Documentation/Port-mapping.md.

UUID scheme (4dcatalog skill): {prefix}{table 3}{field 4} zero padded to 32.
    A table, F field, C index, D relation, B base.

Run:  python3 dev/make_catalog.py
Then: tools/4dcatalog/xmllint --noout --nonet --dtdvalid .agents/schemas/4dcatalog/base.dtd \
          Project/Sources/catalog.4DCatalog
"""
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "Project" / "Sources" / "catalog.4DCatalog"


def uid(prefix, table, field=0, seq=0):
    return f"{prefix}{table:03d}{field:04d}{seq:04d}" + "0" * (32 - 1 - 3 - 4 - 4)


def table_uuid(n):
    return f"A{n:03d}" + "0" * (32 - 4)


def field_uuid(t, f):
    return f"F{t:03d}{f:04d}" + "0" * (32 - 8)


def index_uuid(t, f):
    return f"C{t:03d}{f:04d}" + "0" * (32 - 8)


REL = "D0010000" + "0" * (32 - 8)

# (table number, name, [(field number, name, type, extra attributes, comment)])
TABLES = [
    (1, "Persons", [
        (1, "ID", 4, 'unique="true" autosequence="true" not_null="true"', "primary key"),
        (2, "fmId", 14, "", "FileMaker 主キー (UUID) kept as provenance"),
        (3, "name", 14, "", "FileMaker 名前"),
        (4, "gender", 10, 'limiting_length="20"', "FileMaker 性別 (男性/女性)"),
        (5, "heightCm", 6, "", "FileMaker 身長cm"),
    ]),
    (2, "Measurements", [
        (1, "ID", 4, 'unique="true" autosequence="true" not_null="true"', "primary key"),
        (2, "fmId", 14, "", "FileMaker 主キー (UUID) kept as provenance"),
        (3, "personID", 4, "", "FK -> Persons.ID (FileMaker fkeyPerson)"),
        (4, "measuredOn", 8, "", "FileMaker 測定日"),
        (5, "temperature", 6, "", "FileMaker 体温"),
        (6, "weight", 6, "", "FileMaker 体重"),
        (7, "bodyFat", 6, "", "FileMaker 体脂肪率"),
        (8, "note", 14, "", "FileMaker メモ"),
    ]),
    (3, "Settings", [
        (1, "ID", 4, 'unique="true" autosequence="true" not_null="true"', "primary key"),
        (2, "fmId", 14, "", "FileMaker 主キー (UUID) kept as provenance"),
        (3, "systemTitle", 14, "", "FileMaker システムタイトル"),
        (4, "companyName", 14, "", "FileMaker 会社名"),
        (5, "updateLog", 14, "", "FileMaker cUpdateLog"),
        (6, "logo", 12, "outside_blob=\"true\"", "FileMaker システムロゴ (container)"),
    ]),
]


def main():
    fields = {}
    for t, name, cols in TABLES:
        for f, cname, *_ in cols:
            fields[(t, f)] = field_uuid(t, f)

    out = []
    w = out.append
    w('<?xml version="1.0" encoding="UTF-8"?>')
    w('<!DOCTYPE base SYSTEM "http://www.4d.com/dtd/2007/base.dtd" >')
    w('<base name="FMP_Health" uuid="B0000000000000000000000000000000" collation_locale="ja">')
    w('  <schema name="DEFAULT_SCHEMA"/>')
    w("")
    for t, name, cols in TABLES:
        w(f'  <table name="{name}" uuid="{table_uuid(t)}" id="{t}">')
        for f, cname, ftype, extra, comment in cols:
            attrs = f'name="{cname}" uuid="{fields[(t, f)]}" type="{ftype}"'
            if extra:
                attrs += " " + extra
            attrs += f' id="{f}"'
            w(f"    <field {attrs}>")
            w("      <field_extra>")
            w(f'        <comment format="text">{comment}</comment>')
            w("      </field_extra>")
            w("    </field>")
        w(f'    <primary_key field_name="ID" field_uuid="{fields[(t, 1)]}"/>')
        w("  </table>")
        w("")

    # Measurements.personID -> Persons.ID
    w(f'  <relation name_Nto1="person" name_1toN="measurements" uuid="{REL}"')
    w('    auto_load_Nto1="false" auto_load_1toN="false" integrity="reject" state="1">')
    w('    <related_field kind="source">')
    w(f'      <field_ref uuid="{fields[(2, 3)]}" name="personID">')
    w(f'        <table_ref uuid="{table_uuid(2)}" name="Measurements"/>')
    w("      </field_ref>")
    w("    </related_field>")
    w('    <related_field kind="destination">')
    w(f'      <field_ref uuid="{fields[(1, 1)]}" name="ID">')
    w(f'        <table_ref uuid="{table_uuid(1)}" name="Persons"/>')
    w("      </field_ref>")
    w("    </related_field>")
    w("  </relation>")
    w("")

    for t, name, cols in TABLES:
        w(f'  <index kind="regular" unique_keys="true" uuid="{index_uuid(t, 1)}" type="7">')
        w(f'    <field_ref uuid="{fields[(t, 1)]}" name="ID">')
        w(f'      <table_ref uuid="{table_uuid(t)}" name="{name}"/>')
        w("    </field_ref>")
        w("  </index>")
    w(f'  <index kind="regular" unique_keys="false" uuid="{index_uuid(2, 3)}" type="3">')
    w(f'    <field_ref uuid="{fields[(2, 3)]}" name="personID">')
    w(f'      <table_ref uuid="{table_uuid(2)}" name="Measurements"/>')
    w("    </field_ref>")
    w("  </index>")
    w(f'  <index kind="regular" unique_keys="false" uuid="{index_uuid(2, 4)}" type="3">')
    w(f'    <field_ref uuid="{fields[(2, 4)]}" name="measuredOn">')
    w(f'      <table_ref uuid="{table_uuid(2)}" name="Measurements"/>')
    w("    </field_ref>")
    w("  </index>")
    w("")
    w("  <base_extra>")
    w('    <journal_file journal_file_enabled="true"/>')
    w("  </base_extra>")
    w("</base>")

    OUT.write_text("\n".join(out) + "\n", encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
