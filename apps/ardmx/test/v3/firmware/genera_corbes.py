"""Genera corbes.txt: punts a l'atzar calculats per interpolar() del firmware de
debò. corbes_test.dart comprova que l'app calcula exactament el mateix.

    python test/v3/firmware/genera_corbes.py [carpeta del firmware v3]
"""
import pathlib, subprocess, sys, tempfile

AQUI = pathlib.Path(__file__).resolve().parent
FW = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else AQUI.parents[5] / 'ardmx4-evo-firmware-v3'
sys.path.insert(0, str(FW / 'proves/pc'))
import prova

codi = (FW / 'src/main.cpp').read_text(encoding='utf-8')
codi = codi[codi.index('enum TipusTransicio'):codi.index('// ---- Paràmetres generals')]
d = pathlib.Path(tempfile.mkdtemp())
(d / 'c.cpp').write_text('#include <cstdint>\n#include <cstdio>\n#include <random>\n' + codi + '''
int main() {
  std::mt19937 r(5);
  for (int n = 0; n < 20000; n++) {
    Transicio tr;
    tr.tipus = r() % 4;
    int a = r() % 101, b = r() % 101;
    if (n % 5 == 0) { a = 0; b = 100; }
    if (a > b) { int x = a; a = b; b = x; }
    tr.inici = a;
    tr.fi = tr.tipus == SALT ? a : b;
    const int v0 = r() % 256, v1 = r() % 256;
    // Sovint, just al voltant de l'inici o del final.
    uint32_t p = r() % 100001;
    if (n % 4 == 1) p = tr.inici * 1000 + r() % 3;
    if (n % 4 == 2) p = tr.fi * 1000 - (tr.fi ? r() % 3 : 0);
    if (p > 100000) p = 100000;
    printf("%d %d %u %d %d %d %d\\n", v0, v1, p, tr.tipus, tr.inici, tr.fi, interpolar(v0, v1, p, tr));
  }
}
''', encoding='utf-8')
(d / 'c.bat').write_text(f'@call "{prova.VS}" >nul\n@cd /d "{d}"\n@cl /nologo /std:c++20 /EHsc /utf-8 /w c.cpp /Fe:c.exe >nul\n')
subprocess.run(['cmd', '/c', str(d / 'c.bat')], check=True)
sortida = subprocess.run([str(d / 'c.exe')], capture_output=True, check=True, text=True).stdout
(AQUI / 'corbes.txt').write_text(sortida, encoding='utf-8', newline='\n')
print(sortida.count('\n'), 'punts')
