"""Pruebas con texto inventado. Ejecutar desde la raíz con Python 3.10+."""
import csv
import subprocess
import sys
import tempfile
import unittest
from zipfile import ZipFile
from cruzar import Clues
from collections import defaultdict
from datetime import date
from pathlib import Path

from seleccionar import Day, outside_repo, read_chat, shortlist
from argparse import ArgumentTypeError


class IndexTest(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.work = Path(work.name)
        self.one = self.work / "grupo.txt"
        self.two = self.work / "otro.txt"
        self.one.write_text(
            "\u200e[01/03/24, 10:01:02 a. m.] Persona A: proyecto SECRETO\n"
            "¡jajaja!\n"
            "2/3/24, 10:32 - Los mensajes están cifrados.\n"
            "05/03/2024, 21:13 - Persona B: Te espero.\n"
            "01/05/2024, 17:41 - Persona A: fuera\n", encoding="utf-8")
        self.two.write_text("1/3/2024, 8:05\u202fp.\u202fm. - Persona C: ¿Bus?\n", encoding="utf-8")

    def test_output(self):
        anchors = self.work / "anclas.txt"
        anchors.write_text("2024-03-12\n", encoding="utf-8")
        result = self.work / "indice.csv"
        cmd = [sys.executable, "-B", str(Path(__file__).with_name("seleccionar.py")),
               "--desde", "2024-03-01", "--hasta", "2024-03-31", "--fechas", str(anchors),
               "--salida", str(result), str(self.one), str(self.two)]
        subprocess.run(cmd, capture_output=True, check=True)
        text = result.read_text(encoding="utf-8-sig")
        rows = list(csv.DictReader(text.splitlines()))
        self.assertEqual([r["mensajes"] for r in rows], ["2", "1", "0"])
        self.assertEqual(rows[0]["chat_y_líneas"], "C1 L1-2 / C2 L1-1")
        self.assertEqual(rows[0]["señales"], "encuentro / entrega / humor")
        self.assertEqual(rows[2]["marcada"], "sí")
        for fragment in ["Persona", "SECRETO", "grupo.txt", "jajaja", "Te espero"]:
            self.assertNotIn(fragment, text)
        self.assertNotEqual(subprocess.run(cmd, capture_output=True).returncode, 0)

    def test_intersection_private(self):
        notes = self.work / "casos.docx"
        with ZipFile(notes, "w") as z:
            z.writestr("word/document.xml",
                       '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
                       '<w:p><w:r><w:t>PROYECTO </w:t></w:r><w:r><w:t>sécreto</w:t></w:r></w:p>'
                       '<w:p><w:r><w:t>2024-03-19 Todavía sin mensajes</w:t></w:r></w:p>'
                       '</w:document>')
        other = self.work / "otro.md"
        other.write_text("Anécdota desconocida\n", encoding="utf-8")
        result = self.work / "cruces.csv"
        cmd = [sys.executable, "-B", str(Path(__file__).with_name("cruzar.py")),
               "--desde", "2024-03-01", "--hasta", "2024-03-31",
               "--nota", str(notes), "--nota", str(other),
               "--salida", str(result), str(self.one), str(self.two)]
        subprocess.run(cmd, capture_output=True, check=True)
        text = result.read_text(encoding="utf-8-sig")
        rows = list(csv.DictReader(text.splitlines()))
        self.assertEqual([r["tipo"] for r in rows], ["fecha indicada", "por revisar", "sin pista"])
        self.assertEqual(rows[1]["chat_y_líneas"], "C1 L1-1")
        self.assertEqual(rows[1]["coincidencias"], "2")
        self.assertEqual(rows[2]["nota"], "D2 P1")
        self.assertNotIn("secreto", text.casefold())
        self.assertNotIn("Persona", text)
        self.assertNotEqual(subprocess.run(cmd, capture_output=True).returncode, 0)

    def test_limits(self):
        notes = self.work / "anecdotas.txt"
        notes.write_text("Jueves garrafones limonada\n", encoding="utf-8")
        c = Clues([notes], date.min, date.max)
        d = date(2024, 3, 1)
        c.observe(d, 1, 1, "Jueves")
        c.observe(d, 1, 21, "garrafones")
        c.observe(d, 2, 1, "limonada")
        self.assertFalse(c.best["D1 P1"])
        for i in range(2, 7):
            c.observe(date(2024, 3, i), 2, i, "jueves garrafones")
        self.assertEqual(len(c.best["D1 P1"]), 2)
        c.observe(date(2024, 3, 6), 2, 7, "limonada")
        self.assertEqual(c.best["D1 P1"][date(2024, 3, 6)][0], 3)

    def test_quiet_and_anchor(self):
        days = defaultdict(Day)
        for i in range(1, 16):
            days[date(2024, 3, i)] = Day(messages=2000, topics={"entrega", "humor"})
        days[date(2024, 3, 9)] = Day(messages=2, topics={"apoyo"})
        days[date(2024, 3, 17)].anchor = True
        self.assertEqual(shortlist(days, 2), [date(2024, 3, 9), date(2024, 3, 17)])
        with self.assertRaises(ValueError):
            shortlist(days, 0)

    def test_ties_span_the_semester(self):
        days = {date(2024, m, d): Day(messages=1000, topics={"entrega"})
                for m in range(3, 8) for d in range(1, 25)}
        self.assertEqual(len({d.month for d in shortlist(days, 5)}), 5)

    def test_permissions_and_dates(self):
        with self.assertRaises(ArgumentTypeError):
            outside_repo(__file__)
        self.two.write_text("[03/24/24, 07:09:09] Autor: Aquí\n", encoding="utf-8")
        days = defaultdict(Day)
        with self.assertRaises(ValueError):
            read_chat(self.two, 1, days, date.min, date.max)
        read_chat(self.two, 1, days, date.min, date.max, True)
        self.assertIn(date(2024, 3, 24), days)


if __name__ == "__main__":
    unittest.main()
