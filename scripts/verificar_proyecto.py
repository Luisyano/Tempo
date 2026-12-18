#!/usr/bin/env python3
"""Comprobaciones estáticas sin SDK ni conexión a Firebase."""
import json, plistlib, re
from pathlib import Path
from xml.etree import ElementTree

root = Path(__file__).resolve().parents[1]
def exigir(condicion, mensaje):
    if not condicion:
        raise SystemExit("ERROR: " + mensaje)

config = plistlib.loads((root / "Tempo/GoogleService-Info.plist").read_bytes())
proyecto = (root / "Tempo.xcodeproj/project.pbxproj").read_text()
exigir(config["PROJECT_ID"] == "turnojusto", "Proyecto Firebase distinto")
exigir(f'PRODUCT_BUNDLE_IDENTIFIER = {config["BUNDLE_ID"]};' in proyecto, "Bundle ID incompatible")
info = plistlib.loads((root / "Tempo/Info.plist").read_bytes())
exigir("NSFaceIDUsageDescription" not in info and "NSFaceIDUsageDescription" not in proyecto,
       "La app no debe solicitar Face ID")
for k in ("NSLocationWhenInUseUsageDescription", "NSMicrophoneUsageDescription"):
    exigir(bool(info.get(k)), "Permiso de iOS ausente: " + k)
pins = json.loads(next(root.glob("Tempo.xcodeproj/**/Package.resolved")).read_text())["pins"]
exigir(any(p["identity"] == "firebase-ios-sdk" for p in pins), "Firebase ausente del lockfile")
for xc in root.glob("Tempo.xcodeproj/**/Tempo.xcscheme"):
    ElementTree.parse(xc)
for p in (root / "Tempo/Assets.xcassets").rglob("Contents.json"):
    datos = json.loads(p.read_text())
    for img in datos.get("images", []):
        if "filename" in img:
            exigir((p.parent / img["filename"]).is_file(), f"Recurso ausente: {img['filename']}")
indexes = json.loads((root / "firestore.indexes.json").read_text())
actual = {(x["collectionGroup"], x["queryScope"], tuple((f["fieldPath"], f.get("order")) for f in x["fields"])) for x in indexes["indexes"]}
for col, fields in [
    ("turnos", (("estado", "ASCENDING"), ("fechaInicio", "ASCENDING"))),
    ("turnos", (("empleadoId", "ASCENDING"), ("fechaInicio", "ASCENDING"))),
    ("turnos", (("empleadoId", "ASCENDING"), ("estado", "ASCENDING"))),
    ("auditoria", (("accion", "ASCENDING"), ("fechaHora", "DESCENDING")))
]:
    exigir((col, "COLLECTION", fields) in actual, f"Falta índice: {col} {fields}")
for p in (root / "Tempo").rglob("*.swift"):
    exigir(p.stat().st_size > 0, "Swift vacío: " + str(p))
    exigir(not re.search(r"\b(LocalAuthentication|BiometricService|LAContext|evaluatePolicy|deviceOwnerAuthenticationWithBiometrics)\b", p.read_text()),
           "Código de autenticación biométrica inesperado: " + str(p))
exigir(len(re.findall(r'(?m)^\s*@main\b', '\n'.join(p.read_text() for p in (root / "Tempo").rglob("*.swift")))) == 1, "Punto @main no único")
print("Firebase: turnojusto; Bundle ID coincidente.")
print("Plists, permisos, recursos, lockfile, índices y esquema Xcode: verificados.")
print("Swift:", len(list((root / "Tempo").rglob("*.swift"))), "| Archivos XCTest:", len(list((root / "TempoTests").glob("*.swift"))))
print("OK (comprobación estática; no es un build ni prueba de Firebase).")
