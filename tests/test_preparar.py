"""tools/preparar.sh with broken links (make check runs it: python3 -m unittest discover -s tests).

In a throwaway copy (a main checkout with raw/, node_modules/, scripts/deploy/node_modules/ and modelo3d/{mapa,datos},
and a worktree of it whose links point to where the main checkout was before it moved, as happened in November 2026):
`preparar.sh --revisar` reports them as missing and exits 1, `preparar.sh` replaces them with links to the main
checkout, and a second run changes nothing (trap «Los enlaces a la copia principal son rutas absolutas»). The git
variables of a hook (GIT_DIR, GIT_INDEX_FILE…) are removed, so that the pre-commit hook's run cannot touch this
repository. Needs git and bash; ~0.3 s.
"""
import os, shutil, subprocess, tempfile, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ENLACES = ('raw', 'node_modules', 'scripts/deploy/node_modules', 'modelo3d/mapa', 'modelo3d/datos')


@unittest.skipUnless(shutil.which('git') and shutil.which('bash'), 'sin git o bash')
class Preparar(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix='preparar-')).resolve()
        self.env = {k: v for k, v in os.environ.items() if not k.startswith('GIT_')}
        self.env.update(GIT_AUTHOR_NAME='p', GIT_AUTHOR_EMAIL='p@p', GIT_COMMITTER_NAME='p', GIT_COMMITTER_EMAIL='p@p')
        p = self.principal = self.tmp / 'principal'
        for d in ('tools', 'scripts/deploy', *ENLACES):
            (p / d).mkdir(parents=True, exist_ok=True)
        shutil.copy(ROOT / 'tools' / 'preparar.sh', p / 'tools' / 'preparar.sh')
        (p / 'scripts' / 'deploy' / 'package.json').write_text('{}')
        (p / 'modelo3d' / 'leeme').write_text('x')
        (p / '.gitignore').write_text(''.join(f'{n}\n' for n in ENLACES))
        for c in (['init', '-q', '.'], ['add', 'tools', 'scripts/deploy/package.json', 'modelo3d/leeme', '.gitignore'],
                  ['commit', '-qm', 'base'], ['worktree', 'add', '-q', str(self.tmp / 'wt')]):
            self.git(c, p)
        self.wt = self.tmp / 'wt'

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def git(self, args, cwd):
        subprocess.run(['git', '-c', 'init.defaultBranch=main', *args], cwd=cwd, env=self.env, check=True, capture_output=True)

    def preparar(self, *args):
        return subprocess.run(['bash', 'tools/preparar.sh', *args], cwd=self.wt, env=self.env, capture_output=True, text=True)

    def test_reemplaza_los_rotos(self):
        for n in ('raw', 'node_modules', 'modelo3d/mapa', 'modelo3d/datos'):   # rotos: la copia principal se movió
            (self.wt / n).symlink_to(self.tmp / 'vieja' / n)
        r = self.preparar('--revisar')
        self.assertEqual(r.returncode, 1)
        self.assertEqual(sum('falta el enlace' in l for l in r.stderr.splitlines()), len(ENLACES))
        self.assertEqual(self.preparar().returncode, 0)
        for n in ENLACES:
            self.assertTrue((self.wt / n).is_symlink(), n)
            self.assertEqual((self.wt / n).resolve(), (self.principal / n).resolve(), n)
        self.assertEqual(self.preparar('--revisar').returncode, 0)
        r = self.preparar()
        self.assertEqual((r.returncode, r.stderr), (0, ''))   # la segunda vez no toca nada


if __name__ == '__main__':
    unittest.main()
