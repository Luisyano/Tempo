from pathlib import Path
from collections import defaultdict
import re
import sys

root = Path(__file__).resolve().parent.parent / "Tempo"
files = list(root.rglob("*.swift"))
views = defaultdict(list)
allcode = "\n".join(f.read_text(encoding="utf-8") for f in files)
for f in files:
    for n in re.findall(r"(?m)^\s*(?:private\s+)?struct\s+(\w+)(?:<[^>]+>)?\s*:\s*View\s*\{", f.read_text(encoding="utf-8")):
        views[n].append(f.relative_to(root))
duplicate = {n: paths for n, paths in views.items() if len(paths) != 1}
retired = ["CorreccionRealView", "HistorialRealView", "PerfilRealView", "ConfiguracionRealView",
           "SolicitudesRealesView", "NuevaSolicitudRealView", "EditorTurnoRealView", "ReporteRealView",
           "MisSolicitudesView", "SolicitudesAdminView", "MarcarSheet", "AsistenciaDiaView", "OnboardingFlowView"]
stale = [n for n in retired if re.search(r"\b" + n + r"\b", allcode)]
main = len(re.findall(r"(?m)^\s*@main\b", allcode))
unlinked = []
for n, paths in views.items():
    if "Features" in paths[0].parts and not re.search(r"\b" + n + r"\s*(?:\(|\{)", allcode.replace("struct " + n + ":", "struct RETIRED:")):
        unlinked.append(n)
print(f"Archivos Swift: {len(files)} | Declaraciones View detectadas: {len(views)} | @main: {main}")
print("Nombres duplicados:", duplicate or "ninguno")
print("Referencias retiradas:", stale or "ninguna")
print("Posibles pantallas de Features sin llamada:", unlinked or "ninguna")
if duplicate or stale or main != 1 or unlinked:
    sys.exit(1)
print("OK (análisis estático; no es compilación Swift).")
