"""Genera temps.txt: ordres a l'atzar mentre passa el temps, i el DMX que treu a
cada instant el firmware de debò, executat al PC. firmware_test.dart comprova
que l'EVO simulat de l'app treu exactament el mateix.

    python test/v3/firmware/genera_temps.py [carpeta del firmware v3]

Cada línia: instant en microsegons, què i dades.
    m  missatge i resposta     d  valors DMX dels canals 1 a 48
    v  una volta de loop()
    p  es prem el polsador     b  l'app es desconnecta (0) o connecta (1)
    r  se'n va el corrent i torna; el rellotge torna a començar
"""
import pathlib, random, sys, tempfile

AQUI = pathlib.Path(__file__).resolve().parent
FW = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else AQUI.parents[5] / 'ardmx4-evo-firmware-v3'
sys.path.insert(0, str(FW / 'proves/pc'))
import prova

r = random.Random(11)
CANALS = 48
linies = []
t = 0


def apunta(que, dades=''): linies.append(f'{t}\t{que}\t{dades}')


def passa(us):
    """loop() abans i després de deixar passar el temps; la segona ho calcula tot."""
    global t
    apunta('v')
    evo.o(f'run 1 {us} {us}')
    evo.o('run 1 1 1')
    t += us
    apunta('d', evo.o(f'dmx 1 {CANALS}'))
    t += 1


def m(text): apunta('m', f'{text}\t{evo.o(f"tx !V{text}$")}')


def corrent():
    global evo, t
    evo.fi()
    evo = prova.Evo('nova', nvs)
    t = 0
    apunta('r')


COMP = ['RGB', 'RGB', 'RGBW', 'I', 'I', 'IRGBWEXX', 'IRGB', 'RG', 'WRGB']


def element(n, e):
    comp = r.choice(COMP)
    c = r.randint(1, 13 - len(comp))
    return f'81={n}|{e}|x|' + '|'.join(f'{a}:{c + i}' for i, a in enumerate(comp))


def ordre():
    n, e, s = r.randint(1, 3), r.randint(1, 4), r.randint(1, r.choice([3, 8]))
    k = r.randrange(100)
    if k < 22: return f'79={r.randint(1, 40)}|{s}|' + '|'.join(str(r.choice([0, 255, r.randrange(256)])) for _ in range(r.randint(1, 8)))
    if k < 34: return f'82={n}|{e}|{s}|' + r.choice(['I', 'R', 'G', 'B']) + f':{r.randrange(256)}'
    if k < 46:
        a, b = sorted((r.randint(0, 100), r.randint(0, 100)))
        c = r.randrange(4)
        return f'83={n}|{e}|{s}|{c}|{a}|{a if c == 1 else b}'
    if k < 54: return f'84={s}|x|{r.choice([1, 2, 7, 20, 45])}|{r.choice([1, 3, 15, 30, 60])}'
    if k < 58: return f'84=0|{r.choice([1, 2, 3, 3, 4, 5, 8])}'
    if k < 63: return f'85={s}'
    if k < 72: return f'87={n}|{e}'
    if k < 73: return '87=0'
    if k < 77: return element(n, e)
    if k < 79: return f'80={n}|{r.choice([1, 5, 13, 17, 25, 29, 36])}|{r.choice([12, 12, 12, 8, 4])}|model|x'
    if k < 80: return f'80={n}|0'
    return '88=' + r.choice(['?', '1', '1', '1', '1', '1', '2', '2', '0', 'desat', 'desat', 'final|1', 'final|1', 'final|2', 'final|2', f'final|3|{s}'])


prova.OBRA.mkdir(parents=True, exist_ok=True)
prova.compila('nova')
for _ in range(12):
    nvs = pathlib.Path(tempfile.mkdtemp(dir=prova.OBRA)) / 'nvs'
    evo = prova.Evo('nova', nvs)
    t = 0
    apunta('nou')
    m('84=0|3')
    for n in 1, 2, 3:
        m(f'80={n}|{n * 12 - 11}|12|model|x')
        for e in range(1, 5): m(element(n, e))
        for s in range(1, 9): m(f'79={n * 12 - 11}|{s}|' + '|'.join(str(r.choice([0, 255, r.randrange(256)])) for _ in range(12)))
    for s in range(1, 9): m(f'84={s}|x|{r.randint(1, 20)}|{r.randint(5, 40)}')
    for i in range(700):
        for _ in range(r.choice([0, 0, 0, 1, 1, 2])): m(ordre())
        k = r.random()
        if k < .04:
            apunta('p')
            evo.o('pin 0'); evo.o('run 1 1 1'); evo.o('pin 1')
            t += 1
        elif k < .05:
            corrent()
        passa(r.choice([25000, 40000, 100000, 100000, 333333, 700000]) if r.random() < .97 else r.randint(1, 9) * 1000000)
    # Cinc minuts configurant sense ningú connectat.
    m(f'88={"final|2" if _ % 2 else "final|3|2"}'); m('84=0|3'); m('85=3'); passa(100000)
    apunta('b', 0); evo.o('ble 0')
    passa(299 * 1000000); passa(900000); passa(200000); passa(100000)
    apunta('b', 1); evo.o('ble 1')
    m('88=?'); passa(100000)
    evo.fi(desa=False)
(AQUI / 'temps.txt').write_text('\n'.join(linies) + '\n', encoding='utf-8', newline='\n')
print(len(linies), 'línies')
