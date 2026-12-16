#!/usr/bin/python3
"""Tareas y notas del día en la nota diaria del vault de Obsidian (panel del calendario).

Toda la lectura y escritura de `<vault>/<carpeta del diario>/AAAA-MM-DD.md` pasa por aquí;
el QML (Diary.qml) solo lanza órdenes y pinta la instantánea. Cada orden imprime UNA línea
JSON en stdout y sale con 0: `{"ok": true, ...}` o `{"ok": false, "error": "...",
"conflict": true}` (conflict solo si la nota cambió y hay que releer).

Órdenes (FECHA = AAAA-MM-DD):
  leer FECHA
  anadir-tarea FECHA RUTA TEXTO
  anadir-nota FECHA RUTA TEXTO
  marcar FECHA VERSION LINEA RAW
  editar FECHA SECCION VERSION LINEA RAW TEXTO      (SECCION = tareas | notas)
  borrar FECHA SECCION VERSION LINEA RAW
  enviar FECHA VERSION LINEA RAW DESTINO            (tarea pendiente de un día pasado a hoy)

Solo biblioteca estándar. El vault se resuelve igual que nvim/lua/config/vault.lua, salvo
que una OBSIDIAN_VAULT definida pero inválida es un error (no se sigue buscando), para que
una prueba mal configurada nunca escriba en el vault real.

Variables solo para pruebas: DIARIO_HOY=AAAA-MM-DD, DIARIO_FALLAR_TRAS_COPIAR=1,
DIARIO_RETRASO_ESCRIBIR=N (s, tras comprobar el destino y antes de publicar) y
DIARIO_RETRASO_LEER=N (s, antes de responder a `leer`).
"""

from __future__ import annotations

import contextlib
import datetime as dt
import fcntl
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import time

MSG_CONFLICTO = "la nota cambió; vuelve a intentarlo"

DIAS = ["lunes", "martes", "miércoles", "jueves", "viernes", "sábado", "domingo"]
DIAS_CORTOS = ["lun", "mar", "mié", "jue", "vie", "sáb", "dom"]
MESES = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto",
         "septiembre", "octubre", "noviembre", "diciembre"]
MESES_CORTOS = ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"]

# Tokens de Moment que traduce el script; `[...]` es un literal
TOKEN_RE = re.compile(r"\[[^\]]*\]|YYYY|YY|MMMM|MMM|MM|M|DD|D|dddd|ddd|HH|mm|.", re.S)
SEPARADORES = "-_. /"

TAREA_RE = re.compile(r"^- \[([ xX>])\] (.*)$")
NOTA_RE = re.compile(r"^- (.+)$")
ENCABEZADO_RE = re.compile(r"^#{1,2}(\s|$)")
SECCION_RE = re.compile(r"^##\s+(.+?)\s*$")
CERCA_RE = re.compile(r"^ {0,3}(`{3,}|~{3,})(.*)$")
MARCA_CERCA_RE = re.compile(r"^ {0,3}(```|~~~)")


class DiarioError(Exception):
    def __init__(self, mensaje: str, conflicto: bool = False):
        super().__init__(mensaje)
        self.mensaje = mensaje
        self.conflicto = conflicto


def conflicto(mensaje: str = MSG_CONFLICTO) -> DiarioError:
    return DiarioError(mensaje, True)


# ---------------------------------------------------------------- fechas y formato

def parse_fecha(texto: str) -> dt.date:
    if not re.fullmatch(r"\d{4}-\d{2}-\d{2}", texto or ""):
        raise DiarioError(f"fecha no válida (se espera AAAA-MM-DD): {texto}")
    try:
        return dt.date.fromisoformat(texto)
    except ValueError:
        raise DiarioError(f"fecha no válida: {texto}")


def hoy() -> dt.date:
    forzada = os.environ.get("DIARIO_HOY")
    if forzada:
        return parse_fecha(forzada)
    return dt.date.today()


def formatear(formato: str, fecha: dt.date, ahora: dt.datetime) -> str:
    """Traductor mínimo de Moment con nombres en español; lo no soportado se deja tal cual."""
    salida = []
    for m in TOKEN_RE.finditer(formato):
        t = m.group(0)
        if t.startswith("[") and t.endswith("]") and len(t) >= 2:
            salida.append(t[1:-1])
        elif t == "YYYY":
            salida.append(f"{fecha.year:04d}")
        elif t == "YY":
            salida.append(f"{fecha.year % 100:02d}")
        elif t == "MMMM":
            salida.append(MESES[fecha.month - 1])
        elif t == "MMM":
            salida.append(MESES_CORTOS[fecha.month - 1])
        elif t == "MM":
            salida.append(f"{fecha.month:02d}")
        elif t == "M":
            salida.append(str(fecha.month))
        elif t == "DD":
            salida.append(f"{fecha.day:02d}")
        elif t == "D":
            salida.append(str(fecha.day))
        elif t == "dddd":
            salida.append(DIAS[fecha.weekday()])
        elif t == "ddd":
            salida.append(DIAS_CORTOS[fecha.weekday()])
        elif t == "HH":
            salida.append(f"{ahora.hour:02d}")
        elif t == "mm":
            salida.append(f"{ahora.minute:02d}")
        else:
            salida.append(t)
    return "".join(salida)


def validar_formato_nombre(formato: str) -> None:
    """El formato del nombre debe ser inequívoco: YYYY, MM y DD, literales y separadores."""
    tokens = []
    for m in TOKEN_RE.finditer(formato):
        t = m.group(0)
        if t.startswith("[") and t.endswith("]") and len(t) >= 2:
            continue
        if t in ("YYYY", "MM", "DD"):
            tokens.append(t)
        elif len(t) == 1 and t in SEPARADORES:
            continue
        else:
            raise DiarioError(
                f"error de configuración: el formato del diario «{formato}» no es válido "
                f"(solo YYYY, MM, DD, literales [..] y separadores - _ . espacio /; sobra «{t}»)")
    for necesario in ("YYYY", "MM", "DD"):
        if necesario not in tokens:
            raise DiarioError(
                f"error de configuración: el formato del diario «{formato}» debe contener YYYY, MM y DD")
    if formato.startswith("/"):
        raise DiarioError("error de configuración: el formato del diario no puede empezar por «/»")
    for segmento in formato.split("/"):
        if segmento in ("", ".", ".."):
            raise DiarioError(
                f"error de configuración: el formato del diario «{formato}» tiene un segmento vacío, «.» o «..»")


# ---------------------------------------------------------------- vault y configuración

def es_dir(ruta: str | None) -> bool:
    return bool(ruta) and os.path.isdir(ruta)


def carpeta_documentos() -> str:
    try:
        r = subprocess.run(["xdg-user-dir", "DOCUMENTS"], capture_output=True, text=True, timeout=3)
        if r.returncode == 0:
            salida = r.stdout.strip()
            if es_dir(salida):
                return salida
    except (OSError, subprocess.SubprocessError):
        pass
    return os.path.expanduser("~/Documents")


def resolver_vault() -> str:
    env = os.environ.get("OBSIDIAN_VAULT")
    if env:
        ruta = os.path.expanduser(env)
        if es_dir(ruta) and os.path.isdir(os.path.join(ruta, ".obsidian")):
            return os.path.realpath(ruta)
        raise DiarioError("OBSIDIAN_VAULT no es un vault (falta el directorio o su .obsidian/)")
    por_defecto = os.path.expanduser("~/Documentos/notas")
    if es_dir(por_defecto):
        return os.path.realpath(por_defecto)
    docs = carpeta_documentos()
    try:
        nombres = sorted(n for n in os.listdir(docs)
                         if es_dir(os.path.join(docs, n)) and es_dir(os.path.join(docs, n, ".obsidian")))
    except OSError:
        nombres = []
    if nombres:
        return os.path.realpath(os.path.join(docs, nombres[0]))
    raise DiarioError("no se encontró el vault de Obsidian")


def dentro_del_vault(vault: str, ruta: str) -> bool:
    try:
        return os.path.commonpath([vault, ruta]) == vault
    except ValueError:
        return False


def limpiar_carpeta(valor) -> str | None:
    """Como folder() de vault.lua: "", "/" y "./…" no valen; se quita una / inicial y final."""
    if not isinstance(valor, str) or valor == "" or valor == "/" or valor.startswith("./"):
        return None
    if valor.startswith("/"):
        valor = valor[1:]
    if valor.endswith("/"):
        valor = valor[:-1]
    return valor


class Contexto:
    def __init__(self):
        self.vault = resolver_vault()
        self.hoy = hoy()
        self.ahora = dt.datetime.now()
        self.carpeta = "diario"
        self.formato = "YYYY-MM-DD"
        self.plantilla: str | None = None
        self._cargar_config()

    def _cargar_config(self) -> None:
        ruta = os.path.join(self.vault, ".obsidian", "daily-notes.json")
        if os.path.exists(ruta):
            try:
                with open(ruta, encoding="utf-8") as f:
                    datos = json.load(f)
            except (OSError, ValueError) as e:
                raise DiarioError(f"error de configuración: daily-notes.json no se puede leer ({e})")
            if not isinstance(datos, dict):
                raise DiarioError("error de configuración: daily-notes.json no es un objeto JSON")
            carpeta = limpiar_carpeta(datos.get("folder"))
            self.carpeta = carpeta if carpeta is not None else "diario"
            formato = datos.get("format")
            if isinstance(formato, str) and formato != "":
                self.formato = formato
            plantilla = datos.get("template")
            if isinstance(plantilla, str) and plantilla != "":
                if plantilla.endswith(".md"):
                    plantilla = plantilla[:-3]
                candidata = os.path.join(self.vault, plantilla + ".md")
                if os.path.isfile(candidata):
                    real = os.path.realpath(candidata)
                    if not dentro_del_vault(self.vault, real):
                        raise DiarioError("error de configuración: la plantilla queda fuera del vault")
                    self.plantilla = real
        validar_formato_nombre(self.formato)

    def ruta_nota(self, fecha: dt.date) -> tuple[str, str]:
        """(ruta canónica de la nota, nombre sin .md con el formato del diario)."""
        nombre = formatear(self.formato, fecha, self.ahora)
        for segmento in nombre.split("/"):
            if segmento in ("", ".", ".."):
                raise DiarioError("error de configuración: el nombre de la nota no es válido")
        ruta = os.path.realpath(os.path.join(self.vault, self.carpeta, nombre + ".md"))
        if ruta == self.vault or not dentro_del_vault(self.vault, ruta):
            raise DiarioError("la nota queda fuera del vault")
        return ruta, nombre

    def render_plantilla(self, fecha: dt.date, nombre: str) -> str:
        if not self.plantilla:
            return f"# {fecha.isoformat()}\n"
        try:
            with open(self.plantilla, encoding="utf-8") as f:
                texto = f.read()
        except (OSError, UnicodeDecodeError) as e:
            raise DiarioError(f"no se pudo leer la plantilla ({e})")

        def sustituir(m: re.Match) -> str:
            if m.group(0) == "{{title}}":
                return os.path.basename(nombre)
            if m.group(0) == "{{time}}":
                return f"{self.ahora.hour:02d}:{self.ahora.minute:02d}"
            fmt = m.group(1) if m.group(1) is not None else self.formato
            return formatear(fmt, fecha, self.ahora)

        return re.sub(r"\{\{date(?::([^}]*))?\}\}|\{\{title\}\}|\{\{time\}\}", sustituir, texto)


# ---------------------------------------------------------------- archivo y versión

def leer_bytes(ruta: str) -> bytes | None:
    try:
        with open(ruta, "rb") as f:
            return f.read()
    except FileNotFoundError:
        return None
    except OSError as e:
        raise DiarioError(f"no se pudo leer la nota ({e})")


def version_de(ruta: str, datos: bytes | None) -> str:
    h = hashlib.sha1(os.fsencode(ruta))
    h.update(b"\0")
    h.update(b"ausente" if datos is None else b"c\0" + datos)
    return h.hexdigest()


def decodificar(datos: bytes) -> str:
    try:
        return datos.decode("utf-8")
    except UnicodeDecodeError:
        raise DiarioError("la nota no es UTF-8 válido")


def trocear(texto: str) -> list[list[str]]:
    """Líneas como [cuerpo, final]; solo se corta en \\n (el \\r\\n queda en el final)."""
    lineas = []
    for m in re.finditer(r"[^\n]*\n|[^\n]+", texto):
        s = m.group(0)
        if s.endswith("\r\n"):
            lineas.append([s[:-2], "\r\n"])
        elif s.endswith("\n"):
            lineas.append([s[:-1], "\n"])
        else:
            lineas.append([s, ""])
    return lineas


def unir(lineas: list[list[str]]) -> bytes:
    return "".join(c + e for c, e in lineas).encode("utf-8")


def final_dominante(lineas: list[list[str]]) -> str:
    crlf = sum(1 for _, e in lineas if e == "\r\n")
    lf = sum(1 for _, e in lineas if e == "\n")
    return "\r\n" if crlf > lf else "\n"


@contextlib.contextmanager
def bloqueo(vault: str):
    """flock exclusivo sobre el directorio raíz del vault, espera máxima de 5 s."""
    fd = os.open(vault, os.O_RDONLY)
    try:
        limite = time.monotonic() + 5
        while True:
            try:
                fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except BlockingIOError:
                if time.monotonic() >= limite:
                    raise DiarioError("la nota está ocupada")
                time.sleep(0.05)
        yield
    finally:
        os.close(fd)


def escribir_nota(ruta: str, viejo: bytes | None, nuevo: bytes) -> None:
    """Publica `nuevo` de forma atómica; conflicto si la nota cambió desde que se leyó."""
    carpeta = os.path.dirname(ruta)
    if viejo is None:
        os.makedirs(carpeta, exist_ok=True)
        mascara = os.umask(0)
        os.umask(mascara)
        modo = 0o666 & ~mascara
    else:
        try:
            modo = os.stat(ruta).st_mode & 0o7777
        except FileNotFoundError:
            raise conflicto()
    fd, tmp = tempfile.mkstemp(dir=carpeta, prefix=".diario-", suffix=".tmp")
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(nuevo)
            f.flush()
            os.fchmod(f.fileno(), modo)
        # Comprobar el destino justo antes de publicar
        if viejo is None:
            if os.path.lexists(ruta):
                raise conflicto()
        else:
            try:
                actual = leer_bytes(ruta)
            except DiarioError:
                raise conflicto()
            if actual != viejo:
                raise conflicto()
        retraso = os.environ.get("DIARIO_RETRASO_ESCRIBIR")
        if retraso:
            time.sleep(float(retraso))
        if viejo is None:
            try:
                os.link(tmp, ruta)
            except FileExistsError:
                raise conflicto()
        else:
            os.replace(tmp, ruta)
    finally:
        with contextlib.suppress(FileNotFoundError):
            os.unlink(tmp)


# ---------------------------------------------------------------- análisis de la nota

class Analisis:
    def __init__(self, lineas: list[list[str]]):
        self.lineas = lineas
        n = len(lineas)
        self.omitir = [False] * n  # frontmatter, cercas y su contenido
        fm = 0
        if n and lineas[0][0].rstrip() == "---":
            for j in range(1, n):
                if lineas[j][0].rstrip() == "---":
                    fm = j + 1
                    break
        for i in range(fm):
            self.omitir[i] = True
        abierta = None
        for i in range(fm, n):
            cuerpo = lineas[i][0]
            m = CERCA_RE.match(cuerpo)
            if abierta:
                self.omitir[i] = True
                if (m and m.group(1)[0] == abierta[0] and len(m.group(1)) >= abierta[1]
                        and m.group(2).strip() == ""):
                    abierta = None
            elif m and not (m.group(1)[0] == "`" and "`" in m.group(2)):
                abierta = (m.group(1)[0], len(m.group(1)))
                self.omitir[i] = True
        self.sin_cerrar = abierta is not None
        encabezados = [i for i in range(n) if not self.omitir[i] and ENCABEZADO_RE.match(lineas[i][0])]
        self.secciones: dict[str, tuple[int, int]] = {}
        for k, i in enumerate(encabezados):
            m = SECCION_RE.match(lineas[i][0])
            if not m:
                continue
            nombre = m.group(1).lower()
            if nombre in ("tareas", "notas") and nombre not in self.secciones:
                fin = encabezados[k + 1] if k + 1 < len(encabezados) else n
                self.secciones[nombre] = (i, fin)

    def elementos(self, seccion: str) -> list[dict]:
        """Elementos `- …` de nivel superior de la sección (tareas o notas) con su bloque."""
        if seccion not in self.secciones:
            return []
        ini, fin = self.secciones[seccion]
        res = []
        i = ini + 1
        while i < fin:
            cab = None
            if not self.omitir[i]:
                cuerpo = self.lineas[i][0]
                t = TAREA_RE.match(cuerpo)
                if seccion == "tareas" and t:
                    cab = {"state": t.group(1).lower() if t.group(1) in "xX" else t.group(1),
                           "text": t.group(2)}
                elif seccion == "notas" and not t:
                    n = NOTA_RE.match(cuerpo)
                    if n:
                        cab = {"text": n.group(1)}
            if cab is None:
                i += 1
                continue
            j = i + 1
            while j < fin and self._continuacion(j):
                j += 1
            cab.update({"line": i, "end": j, "extra": j - i - 1, "raw": self.lineas[i][0]})
            res.append(cab)
            i = j
        return res

    def _continuacion(self, j: int) -> bool:
        cuerpo = self.lineas[j][0]
        return (cuerpo.strip() != "" and cuerpo[0] in " \t" and not self.omitir[j]
                and not MARCA_CERCA_RE.match(cuerpo))

    def continuacion_separada(self, elem: dict, seccion: str) -> bool:
        """Línea en blanco y luego una línea sangrada tras el bloque (dentro de la sección)."""
        fin = self.secciones[seccion][1]
        j = elem["end"]
        if j >= fin or self.lineas[j][0].strip() != "":
            return False
        while j < fin and self.lineas[j][0].strip() == "":
            j += 1
        return j < fin and self.lineas[j][0][0] in " \t"


def colocar(lineas: list[list[str]], pos: int, cuerpos: list[str], eol: str) -> None:
    """Inserta líneas en `pos`; al final de un archivo sin salto final se conserva así."""
    sin_final = pos == len(lineas) and bool(lineas) and lineas[-1][1] == ""
    if sin_final:
        lineas[-1][1] = eol
    nuevas = [[c, eol] for c in cuerpos]
    if sin_final:
        nuevas[-1][1] = ""
    lineas[pos:pos] = nuevas


def anadir_elemento(lineas: list[list[str]], seccion: str, cuerpo: str) -> None:
    an = Analisis(lineas)
    if an.sin_cerrar:
        raise DiarioError("la nota tiene un bloque de código sin cerrar")
    eol = final_dominante(lineas)
    if seccion in an.secciones:
        elems = an.elementos(seccion)
        pos = elems[-1]["end"] if elems else an.secciones[seccion][0] + 1
        colocar(lineas, pos, [cuerpo], eol)
        return
    titulo = "## Tareas" if seccion == "tareas" else "## Notas"
    if seccion == "tareas" and "notas" in an.secciones:
        pos = an.secciones["notas"][0]
        cuerpos = [titulo, cuerpo, ""]
        if pos > 0 and lineas[pos - 1][0].strip() != "":
            cuerpos.insert(0, "")
        colocar(lineas, pos, cuerpos, eol)
        return
    cuerpos = [titulo, cuerpo]
    if lineas and lineas[-1][0].strip() != "":
        cuerpos.insert(0, "")
    colocar(lineas, len(lineas), cuerpos, eol)


# ---------------------------------------------------------------- órdenes

def limpiar_texto(texto: str) -> str:
    texto = re.sub(r"\r\n|\r|\n", " ", texto or "").strip()
    if not texto:
        raise DiarioError("el texto está vacío")
    return texto


def validar_nota_texto(texto: str) -> None:
    if re.match(r"^\[[ xX>]\]", texto):
        raise DiarioError("eso es una tarea: añádela en Tareas")


def exigir_no_pasado(ctx: Contexto, fecha: dt.date) -> None:
    if fecha < ctx.hoy:
        raise DiarioError("día pasado: la nota es de solo lectura")


def cargar(ctx: Contexto, fecha: dt.date):
    ruta, nombre = ctx.ruta_nota(fecha)
    datos = leer_bytes(ruta)
    return ruta, nombre, datos


def cmd_leer(ctx: Contexto, fecha_s: str) -> dict:
    fecha = parse_fecha(fecha_s)
    ruta, _, datos = cargar(ctx, fecha)
    tareas, notas = [], []
    if datos is not None:
        an = Analisis(trocear(decodificar(datos)))
        for e in an.elementos("tareas"):
            tareas.append({"line": e["line"], "raw": e["raw"], "state": e["state"],
                           "text": e["text"], "extra": e["extra"]})
        for e in an.elementos("notas"):
            notas.append({"line": e["line"], "raw": e["raw"], "text": e["text"], "extra": e["extra"]})
    resp = {"ok": True, "date": fecha.isoformat(), "path": ruta, "version": version_de(ruta, datos),
            "exists": datos is not None, "tasks": tareas, "notes": notas}
    retraso = os.environ.get("DIARIO_RETRASO_LEER")
    if retraso:
        time.sleep(float(retraso))
    return resp


def cuerpo_nuevo(ctx: Contexto, fecha: dt.date, nombre: str, datos: bytes | None) -> list[list[str]]:
    """Líneas de la nota existente o de una nueva desde la plantilla."""
    if datos is not None:
        return trocear(decodificar(datos))
    return trocear(ctx.render_plantilla(fecha, nombre))


def cmd_anadir(ctx: Contexto, seccion: str, fecha_s: str, ruta_esperada: str, texto: str) -> dict:
    fecha = parse_fecha(fecha_s)
    exigir_no_pasado(ctx, fecha)
    texto = limpiar_texto(texto)
    if seccion == "notas":
        validar_nota_texto(texto)
    with bloqueo(ctx.vault):
        ruta, nombre, datos = cargar(ctx, fecha)
        if ruta != ruta_esperada:
            raise conflicto()
        lineas = cuerpo_nuevo(ctx, fecha, nombre, datos)
        cuerpo = f"- [ ] {texto}" if seccion == "tareas" else f"- {texto}"
        anadir_elemento(lineas, seccion, cuerpo)
        escribir_nota(ruta, datos, unir(lineas))
    return {"ok": True}


def localizar(lineas: list[list[str]], seccion: str, linea_s: str, raw: str):
    """(análisis, elemento) tras validar la línea: exacta, del tipo y dentro de la sección."""
    an = Analisis(lineas)
    if an.sin_cerrar:
        raise DiarioError("la nota tiene un bloque de código sin cerrar")
    try:
        linea = int(linea_s)
    except ValueError:
        raise DiarioError("número de línea no válido")
    if linea < 0 or linea >= len(lineas) or lineas[linea][0] != raw:
        raise DiarioError("la línea no coincide con la nota")
    if seccion not in an.secciones:
        raise DiarioError(f"la nota no tiene la sección {seccion}")
    for e in an.elementos(seccion):
        if e["line"] == linea:
            return an, e
    raise DiarioError(f"esa línea no es un elemento de la sección {seccion}")


def cargar_con_version(ctx: Contexto, fecha: dt.date, version: str):
    ruta, nombre, datos = cargar(ctx, fecha)
    if version_de(ruta, datos) != version:
        raise conflicto()
    if datos is None:
        raise DiarioError("la nota no existe")
    return ruta, nombre, datos, trocear(decodificar(datos))


def cmd_marcar(ctx: Contexto, fecha_s: str, version: str, linea: str, raw: str) -> dict:
    fecha = parse_fecha(fecha_s)
    exigir_no_pasado(ctx, fecha)
    with bloqueo(ctx.vault):
        ruta, _, datos, lineas = cargar_con_version(ctx, fecha, version)
        _, e = localizar(lineas, "tareas", linea, raw)
        if e["state"] == ">":
            raise DiarioError("la tarea ya se envió")
        nuevo = "x" if e["state"] == " " else " "
        lineas[e["line"]][0] = f"- [{nuevo}] {e['text']}"
        escribir_nota(ruta, datos, unir(lineas))
    return {"ok": True}


def cmd_editar(ctx: Contexto, fecha_s: str, seccion: str, version: str, linea: str, raw: str,
               texto: str) -> dict:
    fecha = parse_fecha(fecha_s)
    exigir_seccion(seccion)
    exigir_no_pasado(ctx, fecha)
    texto = limpiar_texto(texto)
    if seccion == "notas":
        validar_nota_texto(texto)
    with bloqueo(ctx.vault):
        ruta, _, datos, lineas = cargar_con_version(ctx, fecha, version)
        _, e = localizar(lineas, seccion, linea, raw)
        if seccion == "tareas":
            lineas[e["line"]][0] = f"- [{e['state']}] {texto}"
        else:
            lineas[e["line"]][0] = f"- {texto}"
        escribir_nota(ruta, datos, unir(lineas))
    return {"ok": True}


def cmd_borrar(ctx: Contexto, fecha_s: str, seccion: str, version: str, linea: str, raw: str) -> dict:
    fecha = parse_fecha(fecha_s)
    exigir_seccion(seccion)
    exigir_no_pasado(ctx, fecha)
    with bloqueo(ctx.vault):
        ruta, _, datos, lineas = cargar_con_version(ctx, fecha, version)
        an, e = localizar(lineas, seccion, linea, raw)
        if an.continuacion_separada(e, seccion):
            raise DiarioError("el elemento tiene contenido separado por una línea en blanco: edítala en Obsidian")
        del lineas[e["line"]:e["end"]]
        escribir_nota(ruta, datos, unir(lineas))
    return {"ok": True}


def exigir_seccion(seccion: str) -> None:
    if seccion not in ("tareas", "notas"):
        raise DiarioError("sección no válida (tareas | notas)")


def cmd_enviar(ctx: Contexto, fecha_s: str, version: str, linea: str, raw: str, destino_s: str) -> dict:
    fecha = parse_fecha(fecha_s)
    destino = parse_fecha(destino_s)
    if destino != ctx.hoy:
        raise conflicto()
    if not fecha < destino:
        raise DiarioError("solo se envían tareas de días pasados")
    with bloqueo(ctx.vault):
        ruta, nombre, datos, lineas = cargar_con_version(ctx, fecha, version)
        ruta_d, nombre_d, datos_d = cargar(ctx, destino)
        if ruta == ruta_d:
            raise DiarioError("el origen y el destino son la misma nota")
        an, e = localizar(lineas, "tareas", linea, raw)
        if e["state"] == ">":
            raise DiarioError("la tarea ya se envió")
        if e["state"] != " ":
            raise DiarioError("solo se envían tareas pendientes")
        texto = e["text"]
        copia = f"{texto} ([[{nombre}]])"
        movidas = sum(1 for t in an.elementos("tareas") if t["state"] == ">" and t["text"] == texto)
        lineas_d = cuerpo_nuevo(ctx, destino, nombre_d, datos_d)
        an_d = Analisis(lineas_d)
        copias = sum(1 for t in an_d.elementos("tareas") if t["text"] == copia)
        if copias <= movidas:
            anadir_elemento(lineas_d, "tareas", f"- [ ] {copia}")
            escribir_nota(ruta_d, datos_d, unir(lineas_d))
        if os.environ.get("DIARIO_FALLAR_TRAS_COPIAR") == "1":
            raise DiarioError("fallo simulado tras copiar la tarea")
        lineas[e["line"]][0] = f"- [>] {texto}"
        escribir_nota(ruta, datos, unir(lineas))
    return {"ok": True}


# Orden -> (número de argumentos, función)
ORDENES = {
    "leer": (1, cmd_leer),
    "anadir-tarea": (3, lambda c, *a: cmd_anadir(c, "tareas", *a)),
    "anadir-nota": (3, lambda c, *a: cmd_anadir(c, "notas", *a)),
    "marcar": (4, cmd_marcar),
    "editar": (6, cmd_editar),
    "borrar": (5, cmd_borrar),
    "enviar": (5, cmd_enviar),
}


def ejecutar(argv: list[str]) -> dict:
    if not argv or argv[0] not in ORDENES:
        raise DiarioError("uso: diario.py <" + "|".join(ORDENES) + "> argumentos…")
    n, funcion = ORDENES[argv[0]]
    if len(argv) - 1 != n:
        raise DiarioError(f"la orden {argv[0]} necesita {n} argumentos")
    ctx = Contexto()
    return funcion(ctx, *argv[1:])


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    try:
        resp = ejecutar(sys.argv[1:])
    except DiarioError as e:
        resp = {"ok": False, "error": e.mensaje}
        if e.conflicto:
            resp["conflict"] = True
    except Exception as e:  # cualquier fallo inesperado sigue siendo JSON para el panel
        resp = {"ok": False, "error": f"error inesperado: {e}"}
    print(json.dumps(resp, ensure_ascii=False))


if __name__ == "__main__":
    main()
