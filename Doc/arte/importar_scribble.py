# Mete Scribble (JujuAdams, MIT; paquete .yymps abierto en herramientas\scribble\pkg) en el proyecto sin el IDE:
# copia scripts, shaders, la fuente y el sprite de respaldo, y registra carpetas, recursos y la licencia en el .yyp.
# Uso (desde la carpeta del proyecto): python -I Doc/arte/importar_scribble.py <carpeta pkg>
import sys, os, io, re, shutil
pkg = sys.argv[1]
py = io.open(os.path.join(pkg, "Scribble.yyp"), encoding="utf-8").read()
yyp = [x for x in os.listdir(".") if x.endswith(".yyp")][0]
s = io.open(yyp, encoding="utf-8", newline="").read(); nl = "\r\n" if "\r\n" in s else "\n"
def block(src, key):
    a = src.index('"%s":[' % key); a = src.index("\n", a) + 1; b = src.index("  ],", a)
    return [l.rstrip("\r") for l in src[a:b].split("\n") if l.strip()]
def add(key, new):
    global s
    a = s.index('"%s":[' % key); a = s.index(nl, a) + len(nl); b = s.index("  ],", a)
    old = [l for l in s[a:b].split(nl) if l.strip()]
    lines = old + [l for l in new if l not in old]
    s = s[:a] + nl.join(lines) + nl + s[b:]
add("Folders", block(py, "Folders"))
res = [l for l in block(py, "resources") if '"path":"' in l]
add("resources", res)
add("IncludedFiles", ['    {"$GMIncludedFile":"","%Name":"scribble_license.txt","CopyToMask":-1,"filePath":"datafiles","name":"scribble_license.txt","resourceType":"GMIncludedFile","resourceVersion":"2.0",},'])
for l in res:
    p = re.search(r'"path":"([^"]+)"', l).group(1)          # p. ej. scripts/scribble/scribble.yy
    d = os.path.dirname(p)
    if os.path.exists(d): shutil.rmtree(d)
    shutil.copytree(os.path.join(pkg, d), d)
shutil.copy(os.path.join(pkg, "datafiles", "scribble_license.txt"), "datafiles/scribble_license.txt")
io.open(yyp, "w", encoding="utf-8", newline="").write(s)
print("ok:", len(res), "recursos")
