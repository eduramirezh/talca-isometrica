"""Los conteos de los estudios de tránsito (make check la corre: python3 -m unittest discover -s tests).

Solo biblioteca estándar y sin SUMO: la secuencia entera, con SUMO, la prueba transito/sim/ensayo.py. Revisa que lo que
hay en el repositorio sea lo que dice ser (cada escenario con su origen; los medidos, con sus archivos, reales y que den
los mismos números; ningún conteo sintético en transito/), que el contador tenga los nombres de su esquina y que
conteo.py lea, expanda, rechace y escriba bien, con conteos sintéticos y en una copia temporal. ~0,3 s.
"""
import contextlib, io, json, re, shutil, sys, tempfile, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'transito' / 'sim'))
import conteo, ensayo, esquina, umbrales  # noqa: E401,E402

T = ROOT / 'transito'
ESQUINAS = sorted(p.stem for p in (T / 'esquinas').glob('*.json'))


class Repositorio(unittest.TestCase):
    def test_json_como_a_mano(self):
        for e in ESQUINAS:
            s = (T / 'esquinas' / f'{e}.json').read_text()
            self.assertEqual(esquina.texto(json.loads(s)) + '\n', s, f'{e}: no está escrito como lo escribe esquina.texto')

    def test_origen_de_cada_escenario(self):
        for e in ESQUINAS:
            E = esquina.cargar(e)
            for k, s in E['escenarios'].items():
                self.assertIn(s.get('origen'), esquina.ORIGENES, f'{e}/{k}')
                if s['origen'] == 'medido':
                    c = next(c for c in E['conteos'] if c['id'] == s['conteo'])
                    self.assertNotIn('sintetico', c, f'{e}/{k}')
                    cabs, filas = conteo.juntar(E, [T / 'conteos' / e / a for a in c['archivos']])
                    R = conteo.resumir(E, cabs, filas, conteo.minutos(c['desde']), conteo.minutos(c['hasta']))
                    self.assertEqual((R['vol'], R['giros']), (s['vol'], s['giros']), f'{e}/{k}: no es lo que dan sus archivos')

    def test_nada_sintetico(self):
        for p in (T / 'conteos').rglob('*.csv'):
            self.assertNotRegex(p.read_text().lower(), r'(?m)^"?#\s*sintetico:\s*s', p)
        for p in list((T / 'esquinas').glob('*.json')) + list((T / 'informes').rglob('data.json')):
            self.assertNotRegex(p.read_text(), 'SINTÉTICA|"sintetico"', p)

    def test_contador(self):
        for p in (T / 'informes').glob('*/contador.html'):
            h = p.read_text()
            D = json.loads(re.search(r'id="esquina">(.*?)</script>', h, re.S)[1])
            E = esquina.cargar(p.parent.name)
            self.assertEqual([D[k] for k in ('id', 'nombre', 'principal', 'secundaria')],
                             [E[k] for k in ('id', 'nombre', 'principal', 'secundaria')])
            for k, r in D['ramas'].items():
                self.assertEqual(r, {x: E['ramas'][k][x] for x in r})
            self.assertIn('"' + ','.join(conteo.CAMPOS) + '"', h, 'el contador exporta otras columnas')


class Conteo(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix='conteo-'))
        self.E = esquina.cargar('2n-34o')
        self.vol = {'W': 600, 'E': 440, 'S': 120, 'N': 72}

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def csv(self, texto, n='c.csv'):
        (self.tmp / n).write_text(texto)
        return self.tmp / n

    def leer(self, *ps, **k):
        cabs, filas = conteo.juntar(self.E, ps)
        return conteo.resumir(self.E, cabs, filas, **k)

    def fila(self, *filas, sintetico='si', cab=True):
        return (f'# esquina: 2n-34o\n# quien: x\n# sintetico: {sintetico}\n' if cab else '') + ','.join(conteo.CAMPOS) + '\n' + '\n'.join(filas) + '\n'

    def test_hora_completa(self):
        R = self.leer(self.csv(ensayo.csv_sintetico(self.E, self.vol)))
        self.assertEqual(R['min'], dict.fromkeys('NESW', 60.0))
        self.assertEqual(R['vol'], R['n'])               # contada entera, lo que pasó es la hora
        self.assertEqual(R['sigma']['S']['muestra'], 0)
        self.assertTrue(0.8 < R['fhp'] <= 1)
        for g in R['giros'].values():
            self.assertAlmostEqual(sum(g.values()), 1, places=6)

    def test_por_turnos(self):
        R = self.leer(self.csv(ensayo.csv_sintetico(self.E, self.vol, alternado=True, intervalo=5, cuantos=12)))
        self.assertEqual(R['min'], dict.fromkeys('NESW', 30.0))
        self.assertEqual(R['vol']['W'], 2 * R['n']['W'])
        self.assertIsNone(R['fhp'])
        self.assertAlmostEqual(R['sigma']['W']['muestra'], (0.5 / R['n']['W']) ** 0.5)

    def test_un_cuarto_y_la_cola(self):
        f = [f'2026-04-14,18:00,15,{k},1,0,7,1,1,0,,{q}' for k, q in (('W', ','), ('E', ','), ('S', '2,12'), ('N', '0,0'))]
        R = self.leer(self.csv(self.fila(*f)))
        self.assertEqual((R['vol']['W'], R['vol']['N']), (40, 40))
        self.assertEqual(R['vol']['S'], 80)              # 40 que pasaron y 40 más por hora que se quedaron en la fila
        self.assertEqual(R['giros']['W'], {'R': 0.1, 'T': 0.8, 'L': 0.1})
        self.assertEqual(R['pesados'], 0.1)

    def test_punto_y_coma_y_dos_personas(self):
        t = ensayo.csv_sintetico(self.E, self.vol).splitlines()
        i = t.index(','.join(conteo.CAMPOS)) + 1
        a = self.csv('\n'.join(t[:i] + [x for x in t[i:] if x.split(',')[3] in 'WE']).replace(',', ';'), 'a.csv')
        b = self.csv('\n'.join(t[:i] + [x for x in t[i:] if x.split(',')[3] in 'SN']), 'b.csv')
        self.assertEqual(self.leer(a, b)['vol'], self.leer(self.csv('\n'.join(t)))['vol'])

    def test_elige_la_hora_con_mas_transito(self):
        t = [ensayo.csv_sintetico(self.E, {k: v * f for k, v in self.vol.items()}, inicio=h, cuantos=n)
             for f, h, n in ((0.5, 17 * 60, 2), (1, 17 * 60 + 30, 4), (0.5, 18 * 60 + 30, 2))]
        R = self.leer(*[self.csv(x, f'{i}.csv') for i, x in enumerate(t)])
        self.assertEqual(conteo.hhmm(R['desde']), '17:30')

    def test_rechaza(self):
        b = '2026-04-14,18:00,15,{},1,0,7,1,1,0,,,'
        malos = {'no es una de': b.format('O'), 'negativos': '2026-04-14,18:00,15,W,-1,0,7,1,1,0,,,',
                 'giros vacíos': '2026-04-14,18:00,15,W,1,,7,1,1,0,,,', 'no caben': '2026-04-14,18:00,15,W,1,0,700,1,1,0,,,',
                 'no ha llegado': '2999-04-14,18:00,15,W,1,0,7,1,1,0,,,', 'no se entiende': '2026-04-14,25:00,15,W,1,0,7,1,1,0,,,',
                 'se cruza': b.format('W') + '\n' + b.format('W').replace('18:00', '18:10')}
        for dice, f in malos.items():
            with self.assertRaisesRegex(conteo.Malo, dice):
                self.leer(self.csv(self.fila(f)))
        with self.assertRaisesRegex(conteo.Malo, 'falta quién'):
            self.leer(self.csv(self.fila(b.format('W'), cab=False)))
        with self.assertRaisesRegex(conteo.Malo, 'cuatro ramas'):
            self.leer(self.csv(self.fila(b.format('W'), b.format('E'), b.format('S'))))

    def test_escribe_en_una_copia_y_no_en_git(self):
        p = self.csv(ensayo.csv_sintetico(self.E, self.vol))
        R = self.leer(p)
        antes = (T / 'esquinas' / '2n-34o.json').read_bytes()
        with self.assertRaisesRegex(conteo.Malo, 'sintético'):
            conteo.escribir(self.E, R, [p], 'tarde')
        self.assertEqual((T / 'esquinas' / '2n-34o.json').read_bytes(), antes)
        base = esquina.BASE
        try:
            esquina.BASE = str(self.tmp / 'transito')
            shutil.copytree(T / 'esquinas', self.tmp / 'transito' / 'esquinas')
            for _ in range(2):                           # repetirlo no pierde lo que se suponía
                conteo.escribir(self.E, R, [p], 'tarde')
            J = esquina.cargar('2n-34o')
        finally:
            esquina.BASE = base
        s = J['escenarios']['tarde']
        self.assertEqual((s['origen'], s['vol'], s['supuesto_antes']['vol']), ('medido', R['vol'], self.E['escenarios']['tarde']['vol']))
        self.assertEqual(J['escenarios']['tarde20']['vol']['W'], round(1.2 * R['vol']['W']))
        self.assertEqual(J['escenarios']['manana'], self.E['escenarios']['manana'])
        self.assertEqual(J['giros_origen']['supuesto_antes']['giros'], self.E['giros'])
        self.assertEqual((len(J['conteos']), J['conteos'][0]['quien']), (1, ['ensayo']))
        self.assertTrue((self.tmp / 'transito' / 'conteos' / '2n-34o' / J['conteos'][0]['archivos'][0]).exists())
        with contextlib.redirect_stdout(io.StringIO()) as o:
            conteo.informar(self.E, R)
        self.assertIn('CONTEO SINTÉTICO', o.getvalue())

    def test_umbrales(self):
        S = umbrales.barrido(self.E)
        self.assertEqual(umbrales.veredicto(self.E, S, esquina.barrido(self.E, 1400, 400)), umbrales.GANA)
        self.assertEqual(umbrales.veredicto(self.E, S, esquina.barrido(self.E, 800, 100)), umbrales.NO)
        c = S['1000_300']
        self.assertAlmostEqual(umbrales.dif(self.E, S, esquina.barrido(self.E, 1000, 300))[0], c['rotonda']['delay'] - c['pare']['delay'])


if __name__ == '__main__':
    unittest.main()
