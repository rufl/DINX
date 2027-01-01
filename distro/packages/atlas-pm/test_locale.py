#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Exercise the installed Atlas wheel, not patch text or an unbuilt source tree.

Usage: python distro/packages/atlas-pm/test_locale.py [upstream-0.16.1.tar.gz]
An optional pinned archive argument lets builders run offline.
"""

import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import urllib.request

PACKAGE_DIR = Path(__file__).resolve().parent
WRAPPER = PACKAGE_DIR.parents[2] / 'distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/atlas-pm'


def run(*args, **kwargs):
    result = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            text=True, **kwargs)
    if result.returncode:
        raise RuntimeError(f'{args[0]} exited {result.returncode}:\n{result.stdout[-12000:]}')
    return result.stdout


def main():
    pinned = {}
    for line in (PACKAGE_DIR / 'source.env').read_text().splitlines():
        if line.startswith('ATLAS_PM_'):
            key, value = line.split('=', 1)
            pinned[key] = value
    listed = subprocess.check_output(
        ['bash', '-c', 'startdir=\"$1\"; source \"$startdir/PKGBUILD\"; for ((i=1;i<${#source[@]};i++)); do printf \"%s %s\\n\" \"${source[i]}\" \"${sha256sums[i]}\"; done',
         'atlas-recipe', str(PACKAGE_DIR)], text=True)
    for entry in listed.splitlines():
        name, digest = entry.split()
        assert hashlib.sha256((PACKAGE_DIR / name).read_bytes()).hexdigest() == digest, f'{name} PKGBUILD checksum mismatch'

    with tempfile.TemporaryDirectory(prefix='atlas-locale-') as scratch:
        work = Path(scratch)
        archive = Path(sys.argv[1]) if len(sys.argv) > 1 else work / 'source.tar.gz'
        if len(sys.argv) == 1:
            urllib.request.urlretrieve(pinned['ATLAS_PM_SOURCE_URL'], archive)
        actual = hashlib.sha256(archive.read_bytes()).hexdigest()
        assert actual == pinned['ATLAS_PM_SOURCE_SHA256'], 'Atlas upstream archive checksum mismatch'
        run('tar', '-xf', str(archive), '-C', str(work))
        for name in ('dinx-pkexec.patch', 'dinx-locale.patch', 'dinx-webview-locale.patch', 'dinx-locale.js'):
            (work / name).write_bytes((PACKAGE_DIR / name).read_bytes())

        pkgdir = work / 'installed'
        script = 'startdir="$1"; srcdir="$2"; pkgdir="$3"; source "$startdir/PKGBUILD"; prepare; build; package'
        run('bash', '-e', '-c', script, 'atlas-recipe', str(PACKAGE_DIR), str(work), str(pkgdir))

        installed = list(pkgdir.glob('usr/lib/python*/site-packages/atlas'))
        assert len(installed) == 1, f'Atlas wheel was not installed exactly once: {installed}'
        atlas = installed[0]
        for component in ('view', 'appimage', 'arch', 'flatpak', 'snap', 'web', 'debian'):
            locale_dir = atlas / ('view' if component == 'view' else f'gems/{component}') / 'resources/locale'
            for language in ('pt_br', 'pt_pt', 'es'):
                expected = (PACKAGE_DIR / 'locales' / component / language).read_bytes()
                assert (locale_dir / language).read_bytes() == expected, f'{component}/{language} not installed from DINX source'
        assert (atlas / 'view/webview/dinx-locale.js').read_bytes() == (PACKAGE_DIR / 'dinx-locale.js').read_bytes()
        assert not list(atlas.rglob('*.orig')), 'Patch backup files leaked into the installed wheel'
        assert '<script src="dinx-locale.js"></script>' in (atlas / 'view/webview/index.html').read_text()
        assert 'Exec=/usr/local/bin/atlas-pm' in (pkgdir / 'usr/share/applications/atlas-pm.desktop').read_text()
        wrapper = WRAPPER.read_text()
        assert '. /usr/local/libexec/dinx-app-env' in wrapper
        assert 'exec /usr/bin/atlas "$@"' in wrapper

        # Import from the actual installed wheel and use Atlas's real configuration,
        # catalog reader and i18n generator. The fake home isolates user preferences.
        smoke = '''
import os
from pathlib import Path
from unittest.mock import patch
from atlas.view.core.config import CoreConfigManager
from atlas.context import generate_i18n
from atlas.view.util import resource

configman = CoreConfigManager()
assert configman.get_default_config()['locale'] is None
locale_dir = resource.get_path('locale')
for first_run, override, expected, label in (
    ('pt-BR', None, 'pt_br', 'nome do aplicativo'),
    ('pt-PT', None, 'pt_pt', 'nome do aplicação'),
    ('es', None, 'es', 'nombre de la aplicación'),
    ('en', None, 'en', 'application name'),
    ('zz-ZZ', None, 'en', 'application name'),
    ('pt-BR', 'es', 'es', 'nombre de la aplicación'),
    ('es', 'pt-PT', 'pt_pt', 'nome do aplicação'),
    ('es', 'en', 'en', 'application name'),
):
    with patch.dict(os.environ, {'DINX_FIRST_RUN_LANGUAGE': first_run}):
        config = configman.get_config()
        config['locale'] = override
        i18n = generate_i18n(config, locale_dir)
        assert i18n.current_key == expected, (first_run, override, i18n.current_key)
        assert i18n['app.name'] == label, (first_run, override, i18n['app.name'])
print('atlas_locale pt_br=ok pt_pt=ok es=ok en=ok override=ok wheel_resources=ok')
'''
        # The catalog label is a real localized key from the packaged resource;
        # compare data, not a synthetic marker inserted into the wheel.
        env = os.environ.copy()
        env['HOME'] = str(work / 'home')
        env['PYTHONPATH'] = str(atlas.parent)
        summary = run(sys.executable, '-c', smoke, cwd=work, env=env)

        # The shipped webview script must render translated navigation and newly
        # inserted UI labels from the Python-selected locale, not navigator.language.
        webview_smoke = r'''
const fs = require('fs');
const vm = require('vm');
const source = fs.readFileSync(process.argv[1], 'utf8');
async function check(locale, navLabel, dynamicLabel) {
    const nav = {nodeType: 3, nodeValue: 'Dashboard'};
    const added = {nodeType: 3, nodeValue: 'Install'};
    const body = {
        nodeType: 1, childNodes: [nav], matches: () => false,
        getAttribute: () => null, setAttribute: () => {}
    };
    const handlers = {};
    let observer;
    const document = {body, title: 'Atlas - Application Manager', documentElement: {lang: 'en'}};
    const context = {
        Node: {TEXT_NODE: 3, ELEMENT_NODE: 1},
        document,
        window: {
            addEventListener: (event, fn) => { handlers[event] = fn; },
            pywebview: {api: {get_ui_locale: async () => locale}}
        },
        MutationObserver: class {
            constructor(callback) { this.callback = callback; }
            observe() { observer = this; }
        }
    };
    vm.runInNewContext(source, context);
    await handlers.pywebviewready();
    if (nav.nodeValue !== navLabel) throw Error(`${locale}: ${nav.nodeValue}`);
    if (observer) {
        observer.callback([{type: 'childList', addedNodes: [added]}]);
        if (added.nodeValue !== dynamicLabel) throw Error(`${locale}: ${added.nodeValue}`);
    } else if (dynamicLabel !== 'Install') {
        throw Error(`${locale}: observer missing`);
    }
}
(async () => {
    await check('pt-BR', 'Painel', 'Instalar');
    await check('pt-PT', 'Painel', 'Instalar');
    await check('es', 'Panel', 'Instalar');
    await check('en', 'Dashboard', 'Install');
    await check('zz-ZZ', 'Dashboard', 'Install');
})().catch(error => { console.error(error); process.exitCode = 1; });
'''
        run('node', '-e', webview_smoke, str(atlas / 'view/webview/dinx-locale.js'))
        print(summary.strip(), 'webview=ok')


if __name__ == '__main__':
    main()
