"""Índice local de días para entrevistar al grupo. Python 3.10+, sin dependencias."""
import argparse
import csv
import re
import unicodedata
from collections import defaultdict
from dataclasses import dataclass, field
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# Android e iOS, hora de 12 o 24 horas, exportaciones en español.
HEADER = re.compile(
    r"^\s*\[?(\d{1,2})[/.-](\d{1,2})[/.-](\d{4}|\d{2}),?\s+"
    r"\d{1,2}:\d{2}(?::\d{2})?\s*(?:[ap]\.?\s*m\.?)?\s*(?:\]|\s[-–])\s*(.*)$",
    re.I,
)
MARKS = str.maketrans("", "", "\u200e\u200f\ufeff\u202a\u202c")
TOPICS = {
    "entrega": r"\b(?:proyecto|entrega\w*|demo|examen|parcial|expo|compil\w*|repositorio|commit)\b",
    "apoyo": r"\b(?:te espero|te ayudo|yo llevo|gracias por|conta conmigo|yo te cubro|guarda\w* campo)\b",
    "encuentro": r"\b(?:soda|bus|parada|cumple\w*|paseo|fiesta|almorz\w*|foto|mejenga)\b",
    "humor": r"(?:ja){2,}|(?:je){3,}|😂|🤣",
    "cambio": r"\b(?:primera vez|ultimo dia|gradu\w*|primer brete|matricul\w*|lo logramos|pasamos)\b",
}
PATTERNS = {tag: re.compile(pattern) for tag, pattern in TOPICS.items()}


@dataclass
class Day:
    messages: int = 0
    speakers: set = field(default_factory=set, repr=False)
    topics: set = field(default_factory=set)
    lines: dict = field(default_factory=dict)
    anchor: bool = False

    def scan(self, content):
        plain = unicodedata.normalize("NFKD", content.casefold())
        plain = "".join(c for c in plain if not unicodedata.combining(c))
        for tag, pattern in PATTERNS.items():
            if tag not in self.topics and pattern.search(plain):
                self.topics.add(tag)

    def priority(self):
        # Ninguna cantidad de mensajes desplaza un recuerdo marcado por el grupo.
        return (3 * min(3, len(self.topics)) + 2 * min(3, len(self.lines))
                + min(4, len(self.speakers)) + min(2, self.messages // 30))


def read_chat(path, source, days, start, end, month_first=False, observe=None):
    current = None
    recognized = 0
    with path.open(encoding="utf-8-sig") as stream:
        for line_no, raw in enumerate(stream, 1):
            line = raw.translate(MARKS).strip()
            match = HEADER.match(line)
            if not match:
                if current is not None:
                    current.scan(line)
                    if observe:
                        observe(when, source, line_no, line)
                    current.lines[source][1] = line_no
                continue
            current = None
            a, b, year, body = match.groups()
            day, month = (b, a) if month_first else (a, b)
            try:
                when = date(int(year) + (2000 if len(year) == 2 else 0), int(month), int(day))
            except ValueError:
                raise ValueError(f"Chat {source}, línea {line_no}. Revisá el orden de día y mes.") from None
            author, sep, message = body.partition(": ")
            if not sep or not author:
                continue
            recognized += 1
            if not start <= when <= end:
                continue
            current = days[when]
            current.messages += 1
            current.speakers.add(author.strip().casefold())
            current.lines.setdefault(source, [line_no, line_no])[1] = line_no
            current.scan(message)
            if observe:
                observe(when, source, line_no, message)
    if not recognized:
        raise ValueError(f"Chat {source} sin mensajes reconocidos. Revisá el formato del TXT.")
    return recognized


def shortlist(days, limit):
    selected = sorted(d for d in days if days[d].anchor)
    if len(selected) > limit:
        raise ValueError("Hay más recuerdos marcados que cupos. Aumentá --limite.")
    pool = [d for d in days if not days[d].anchor]
    # Un gesto breve puede perderse entre varias entregas multitudinarias.
    quiet = [d for d in pool if days[d].messages <= 15 and days[d].topics & {"apoyo", "cambio"}]
    if quiet and len(selected) < limit:
        selected.append(max(quiet, key=lambda d: (days[d].priority(), -d.toordinal())))
    while len(selected) < limit:
        seen = {tag for d in selected for tag in days[d].topics}
        months = {(d.year, d.month) for d in selected}

        def score(d):
            distance = min((abs((d - other).days) for other in selected), default=30)
            new_month = (d.year, d.month) not in months
            weight = days[d].priority() + 4 * len(days[d].topics - seen) + 3 * new_month
            return weight, min(distance, 30), -d.toordinal()

        candidates = [d for d in pool if all(abs((d - other).days) > 2 for other in selected)]
        if not candidates:
            break
        selected.append(max(candidates, key=score))
    return sorted(selected)


def outside_repo(path):
    path = Path(path).expanduser().resolve()
    if path.is_relative_to(ROOT):
        raise argparse.ArgumentTypeError("Guardá los chats y el índice fuera del repositorio.")
    return path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("chats", type=outside_repo, nargs="+")
    parser.add_argument("--desde", type=date.fromisoformat, required=True)
    parser.add_argument("--hasta", type=date.fromisoformat, required=True)
    parser.add_argument("--fechas", type=outside_repo, help="Una fecha AAAA-MM-DD por línea")
    parser.add_argument("--salida", type=outside_repo, required=True)
    parser.add_argument("--limite", type=int, default=12)
    parser.add_argument("--mes-primero", action="store_true")
    args = parser.parse_args()
    if args.desde > args.hasta or args.limite < 1:
        parser.error("Revisá el intervalo y la cantidad de candidatos.")
    if len(set(args.chats)) != len(args.chats):
        parser.error("Incluí una sola copia de cada chat.")
    days = defaultdict(Day)
    try:
        for i, path in enumerate(args.chats, 1):
            count = read_chat(path, i, days, args.desde, args.hasta, args.mes_primero)
            print(f"C{i} · {count} mensajes reconocidos en todo el archivo")
        if args.fechas:
            for number, line in enumerate(args.fechas.read_text(encoding="utf-8-sig").splitlines(), 1):
                if line.strip():
                    try:
                        when = date.fromisoformat(line.strip())
                    except ValueError:
                        parser.error(f"Revisá la fecha de la línea {number}.")
                    if args.desde <= when <= args.hasta:
                        days[when].anchor = True
        if not days:
            parser.error("El intervalo no contiene mensajes ni recuerdos marcados.")
        selected = shortlist(days, args.limite)
        with args.salida.open("x", encoding="utf-8-sig", newline="") as stream:
            writer = csv.writer(stream)
            writer.writerow(["fecha", "marcada", "mensajes", "autores_aprox", "señales", "chat_y_líneas"])
            for d in selected:
                day = days[d]
                refs = [f"C{i} L{first}-{last}" for i, (first, last) in day.lines.items()]
                writer.writerow([d, "sí" if day.anchor else "no", day.messages,
                                 len(day.speakers), " / ".join(sorted(day.topics)), " / ".join(refs)])
        print(f"{len(selected)} fechas para revisar entre {len(days)} días con mensajes o recuerdos.")
    except FileExistsError:
        parser.error("La salida ya existe. Elegí otro nombre.")
    except OSError:
        parser.error("No se pudieron abrir los archivos. Revisá rutas y permisos.")
    except UnicodeError:
        parser.error("Exportá el chat en texto UTF-8.")
    except ValueError as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
