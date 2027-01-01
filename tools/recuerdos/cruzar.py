"""Busca pistas para cada anécdota local. No emite texto, nombres ni rutas."""
import argparse
import csv
import re
import unicodedata
from collections import Counter, defaultdict, deque
from datetime import date
from xml.etree import ElementTree
from zipfile import BadZipFile, ZipFile

from seleccionar import Day, outside_repo, read_chat

STOP = set("""
sobre cuando donde desde antes hasta despues entonces luego estaba estaban alguna
alguien nuestro nuestra nosotros todos siempre porque habia hacer hacen primera
primer ultima ultimo tambien aquel aquella salimos fuimos entre tanto mismo misma
semestre grupo mensaje llegar llegaron durante nadie universidad
""".split())
STAMP = re.compile(r"^[#*\s>-]*(\d{4}-\d{2}-\d{2})\b")
SPAN = 20
MAX_DOCUMENT = 8 * 1024 * 1024


def terms(value):
    plain = unicodedata.normalize("NFKD", value.casefold())
    plain = "".join(c for c in plain if not unicodedata.combining(c))
    return set(re.findall(r"[a-z]{5,}", plain)) - STOP


def paragraphs(path):
    if path.suffix.lower() == ".docx":
        with ZipFile(path) as doc:
            info = doc.getinfo("word/document.xml")
            if info.file_size > MAX_DOCUMENT:
                raise ValueError("Dividí el documento en archivos más pequeños.")
            xml = doc.read(info)
        if b"<!DOCTYPE" in xml:
            raise ValueError("Exportá las notas como texto.")
        ns = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"
        for p in ElementTree.fromstring(xml).iter(ns + "p"):
            yield "".join(t.text or "" for t in p.iter(ns + "t"))
    elif path.suffix.lower() in {".txt", ".md"}:
        with path.open(encoding="utf-8-sig") as stream:
            yield from stream
    else:
        raise ValueError("Las notas deben ser DOCX, TXT o MD.")


class Clues:
    """Cada ventana pertenece a un solo chat y día. Solo conserva palabras del documento."""

    def __init__(self, paths, start, end):
        self.by_word = defaultdict(set)
        self.dated = defaultdict(list)
        self.best = {}
        self.current = None
        self.window = deque()
        for doc, path in enumerate(paths, 1):
            for number, value in enumerate(paragraphs(path), 1):
                if not value.strip():
                    continue
                ref = f"D{doc} P{number}"
                stamp = STAMP.match(value)
                if stamp:
                    try:
                        when = date.fromisoformat(stamp[1])
                    except ValueError:
                        raise ValueError(f"Fecha inválida en {ref}.") from None
                    if start <= when <= end:
                        self.dated[when].append(ref)
                else:
                    self.best[ref] = {}
                    for word in terms(value):
                        self.by_word[word].add(ref)

    def observe(self, when, source, number, text):
        if self.current != (source, when):
            self.current = source, when
            self.window.clear()
        words = {w for w in terms(text) if w in self.by_word} if self.by_word else set()
        if not words:
            return
        while self.window and number - self.window[0][0] >= SPAN:
            self.window.popleft()
        self.window.append((number, words))
        found = Counter()
        for word in set().union(*(item[1] for item in self.window)):
            found.update(self.by_word[word])
        for ref, score in found.items():
            if score < 2:
                continue
            candidates = self.best[ref]
            if when not in candidates or candidates[when][0] < score:
                candidates[when] = (score, source, self.window[0][0], number)
            if len(candidates) > 2:
                del candidates[min(candidates, key=lambda d: (candidates[d][0], -d.toordinal()))]

    def rows(self, days):
        for when, refs in sorted(self.dated.items()):
            lines = days[when].lines
            spans = [f"C{i} L{a}-{b}" for i, (a, b) in lines.items()]
            for ref in refs:
                yield [ref, "fecha indicada", when, " / ".join(spans), ""]
        for ref, hits in self.best.items():
            if not hits:
                yield [ref, "sin pista", "", "", ""]
            for when, (score, source, a, b) in sorted(hits.items(), key=lambda i: (-i[1][0], i[0])):
                yield [ref, "por revisar", when, f"C{source} L{a}-{b}", score]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("chats", type=outside_repo, nargs="+")
    parser.add_argument("--nota", action="append", required=True, type=outside_repo)
    parser.add_argument("--salida", type=outside_repo, required=True)
    parser.add_argument("--desde", type=date.fromisoformat, required=True)
    parser.add_argument("--hasta", type=date.fromisoformat, required=True)
    parser.add_argument("--mes-primero", action="store_true")
    args = parser.parse_args()
    inputs = args.nota + args.chats
    if args.desde > args.hasta or len(set(inputs)) != len(inputs):
        parser.error("Revisá las fechas y los archivos repetidos.")
    try:
        clues = Clues(args.nota, args.desde, args.hasta)
        if not clues.dated and not clues.best:
            parser.error("No hay anécdotas dentro del intervalo.")
        days = defaultdict(Day)
        for i, path in enumerate(args.chats, 1):
            read_chat(path, i, days, args.desde, args.hasta, args.mes_primero, clues.observe)
        with args.salida.open("x", encoding="utf-8-sig", newline="") as stream:
            writer = csv.writer(stream)
            writer.writerow(["nota", "tipo", "fecha", "chat_y_líneas", "coincidencias"])
            writer.writerows(clues.rows(days))
    except FileExistsError:
        parser.error("La salida ya existe. Elegí otro nombre.")
    except (OSError, KeyError, BadZipFile, ElementTree.ParseError, RuntimeError, UnicodeError):
        parser.error("Revisá los documentos, su formato y los permisos.")
    except ValueError as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
