"""Genera converses.txt: missatges a l'atzar i el que hi contesta el firmware de
debò, executat al PC. firmware_test.dart comprova que l'EVO simulat de les
proves contesta exactament el mateix.

    python test/v3/firmware/genera.py [carpeta del firmware v3]

Cal tornar-lo a executar si el firmware canvia els missatges V79 a V89.
"""
import pathlib, random, sys, tempfile

AQUI = pathlib.Path(__file__).resolve().parent
FW = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else AQUI.parents[5] / 'ardmx4-evo-firmware-v3'
sys.path.insert(0, str(FW / 'proves/pc'))
import prova

r = random.Random(3)
NOMS = ['Foc', 'Habitació', "Cel de l'est", 'Església gran del poble', 'ÀÀÀÀÀÀÀÀÀ', '', 'Preu 5']
COMPOSICIONS = ['RGB', 'RGB', 'RGBW', 'I', 'I', 'IRGBWEXX', 'IRGB', 'RG', 'BGR', 'WRGB']


def n(maxim=4): return r.choice([r.randint(1, maxim)] * 12 + [0, 33, 'x'])
def esc(): return r.choice([r.randint(1, 8)] * 12 + [0, 9, ''])
def val(): return r.choice([0, 255, r.randint(0, 255), r.randint(0, 255), r.randint(0, 9)])
def ds(): return r.choice([1, r.randint(1, 600), r.randint(1, 600), 0, 20000, 65536])


def element(e):
    # Gairebé sempre, l'element e als seus canals: si no, tot són «ocupat».
    comp = r.choice(COMPOSICIONS)
    c = (e - 1) * 4 + 1 if isinstance(e, int) and r.random() < .8 else r.randint(1, 10)
    return '|'.join(f'{a}:{c + i}' for i, a in enumerate(comp))


def missatge():
    t = r.randrange(130)
    if t < 6: return f'80={n()}|{r.randint(0, 110)}|{r.choice([12, 12, 12, 12, 8, 3, 0])}|model-{r.randint(1, 9)}|{r.choice(NOMS)}'
    if t < 9: return f'80={r.choice(["?", "?", n(), n(), n(), n(), str(n()) + "|0"])}'
    if t < 24:
        e = n(3)
        return f'81={n()}|{e}|{r.choice(NOMS)}|{element(e)}'
    if t < 25: return f'81={n()}|{n(5)}|'
    if t < 34: return f'81={n()}' + r.choice(['', f'|{n(5)}', f'|{n(5)}'])
    if t < 50: return f'79={r.randint(1, 110)}|{esc()}|' + '|'.join(str(val()) for _ in range(r.randint(1, 17)))
    if t < 66: return f'82={n()}|{n(3)}|{esc()}|' + '|'.join(f'{a}:{val()}' for a in r.sample('IRGB' * 3 + 'WEX', r.randint(1, 2)))
    if t < 78: return f'82={n()}|{n(3)}|{esc()}'
    if t < 84: return f'83={n()}|{n(5)}|{esc()}'
    if t < 92:
        a, b = r.randint(0, 101), r.randint(0, 100)
        c = r.randint(0, 4)
        return f'83={n()}|{n(5)}|{esc()}|{c}|{a}|{a if c == 1 or r.random() < .1 else max(a, b)}'
    if t < 95: return f'84={esc()}|{r.choice(NOMS)}|{ds()}|{ds()}'
    if t < 97: return f'84={r.choice(["?", esc(), f"0|{esc()}"])}'
    if t < 99: return f'85={esc()}'
    if t < 100: return f'68={r.choice(NOMS + ["?"])}'
    if t < 104: return '87=' + r.choice(['0', f'{n()}', f'{n()}|{n(5)}', f'{n()}|{n(5)}', f'{n()}|{n(5)}', '1|1|1'])
    if t >= 112: return '88=' + r.choice(['?', '1', '1', '2', '0', 'desat', 'desat', 'final|1', 'final|2', f'final|3|{esc()}', f'final|3|{esc()}', r.choice(['', '3', 'final', 'final|3', 'final|4', 'x'])])
    return f'89={esc()}|{n()}' + r.choice(['|0', '|0', '|0', f'|{r.randint(0, 6)}', f'|{r.choice([255, 256, "x"])}', '', '|0|0'])


prova.OBRA.mkdir(parents=True, exist_ok=True)
prova.compila('nova')
evo = prova.Evo('nova', pathlib.Path(tempfile.mkdtemp(dir=prova.OBRA)) / 'nvs')
linies = []
bons = {}
for _ in range(6000):
    m = missatge()
    resposta = evo.o(f'tx !V{m}$')
    linies.append(f'{m}\t{resposta}')
    clau = m[:2] + ('' if 'ERROR' in resposta else ' bé')
    bons[clau] = bons.get(clau, 0) + 1
evo.fi(desa=False)
(AQUI / 'converses.txt').write_text('\n'.join(linies) + '\n', encoding='utf-8', newline='\n')
print(sorted(bons.items()))
