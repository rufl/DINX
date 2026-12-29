#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Exercise the installed Atlas wheel, not patch text or an unbuilt source tree.

Usage: python distro/packages/atlas-pm/test_locale.py [upstream-0.16.1.tar.gz]
An optional pinned archive argument lets builders run offline.
"""

import ast
import hashlib
import json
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
        smoke = r'''
import os
from pathlib import Path
from unittest.mock import patch
from atlas.view.core.config import CoreConfigManager
from atlas.context import generate_i18n
from atlas.view.util import resource, translation
import re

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

atlas_dir = Path(locale_dir).parents[2]
components = {
    'view': atlas_dir / 'view/resources/locale',
    **{name: atlas_dir / 'gems' / name / 'resources/locale'
       for name in ('appimage', 'arch', 'flatpak', 'snap', 'web', 'debian')}
}
newly_covered = {
    'view': ('category.mail', 'correio eletrônico', 'correio eletrónico', 'correo electrónico'),
    'appimage': ('appimage.error.uninstall_current_version',
                 'Não foi possível desinstalar a versão atual de {}',
                 'Não foi possível desinstalar a versão atual de {}',
                 'No se pudo desinstalar la versión actual de {}'),
    'arch': ('arch.install.optdep.warning',
             '{pkg} foi instalado, mas não foi possível compilar estas dependências opcionais: {failed}',
             '{pkg} foi instalado, mas não foi possível compilar estas dependências opcionais: {failed}',
             '{pkg} se instaló, pero no se pudieron compilar estas dependencias opcionales: {failed}'),
    'web': ('web.install.error', 'Ocorreu um erro durante a instalação de {}',
            'Ocorreu um erro durante a instalação de {}',
            'Ha ocurrido un error durante la instalación de {}'),
    'debian': ('debian.info.04.priority.optional', 'opcional', 'opcional', 'opcional'),
}
for component, directory in components.items():
    _, english = translation.get_locale_keys('en', str(directory))
    assert english, component
    for language_index, language in enumerate(('pt_br', 'pt_pt', 'es'), 1):
        chosen, localized = translation.get_locale_keys(language, str(directory))
        assert chosen == language, (component, language, chosen)
        missing = english.keys() - localized.keys()
        assert not missing, (component, language, sorted(missing))
        empty = [key for key in english if not localized[key].strip()]
        assert not empty, (component, language, empty)
        for key, source in english.items():
            tokens = lambda text: sorted(re.findall(r'\{[^{}]*\}', text))
            assert tokens(source) == tokens(localized[key]), (component, language, key)
        if component in newly_covered:
            key, *translations = newly_covered[component]
            assert localized[key] == translations[language_index - 1], (component, language, key)
print('atlas_locale pt_br=ok pt_pt=ok es=ok en=ok override=ok wheel_resources=ok catalog_coverage=ok')
'''
        # The catalog label is a real localized key from the packaged resource;
        # compare data, not a synthetic marker inserted into the wheel.
        env = os.environ.copy()
        env['HOME'] = str(work / 'home')
        env['PYTHONPATH'] = str(atlas.parent)
        summary = run(sys.executable, '-c', smoke, cwd=work, env=env)

        # The shipped webview script must render translated navigation and newly
        # inserted UI labels from the Python-selected locale, not navigator.language.
        audit_tree = ast.parse((atlas / 'gems/arch/pkgbuild_audit.py').read_text())
        audit_labels = []
        for assignment in ast.walk(audit_tree):
            if not isinstance(assignment, ast.Assign) or len(assignment.targets) != 1:
                continue
            target = assignment.targets[0]
            if not isinstance(target, ast.Name):
                continue
            if target.id in ('_RULES', '_STRUCTURAL'):
                audit_labels.extend(ast.literal_eval(entry.elts[2])
                                    for entry in assignment.value.elts)
            elif target.id in ('DISCLAIMER', '_SRCINFO_DIVERGENCE_WHY'):
                audit_labels.append(ast.literal_eval(assignment.value))

        webview_smoke = r'''
const fs = require('fs');
const vm = require('vm');
const source = fs.readFileSync(process.argv[1], 'utf8');
const auditLabels = JSON.parse(process.argv[2]);
const mainSource = fs.readFileSync(process.argv[3], 'utf8');
const headerSource = mainSource.slice(mainSource.indexOf('function buildDashboardHeaderHTML('),
    mainSource.indexOf('\nasync function renderAttentionCenter('));
const renderHeader = vm.runInNewContext(headerSource + '\nbuildDashboardHeaderHTML', {
    escapeHtml: text => String(text).replace(/&/g, '&amp;').replace(/</g, '&lt;')
});
function renderedGreeting(greeting, name) {
    // Use the installed Atlas renderer, not a greeting copied into the test.
    const html = renderHeader(greeting, name, 'Checking your system…', null);
    const match = /<h1 class="dash-greeting"><span class="dash-greeting-label">([^<]*)<\/span>([^<]*)<\/h1>/.exec(html);
    if (!match) throw Error(`Atlas dashboard greeting lost its translatable boundary: ${html}`);
    if (name && !html.includes(`, ${name.replace(/&/g, '&amp;')}`))
        throw Error(`Atlas dashboard escaped name changed: ${html}`);
    const label = {nodeType: 3, nodeValue: match[1]};
    const user = {nodeType: 3, nodeValue: match[2].replace(/&amp;/g, '&')};
    const heading = {
        nodeType: 1, childNodes: [label, user], matches: () => false,
        getAttribute: () => null, setAttribute: () => {}
    };
    return {heading, label, user};
}
const greetings = {
    'pt-BR': ['Bom dia', 'Boa tarde', 'Boa noite'],
    'pt-PT': ['Bom dia', 'Boa tarde', 'Boa noite'],
    es: ['Buenos días', 'Buenas tardes', 'Buenas noches'],
    en: ['Good morning', 'Good afternoon', 'Good evening'],
    'zz-ZZ': ['Good morning', 'Good afternoon', 'Good evening']
};
async function check(locale, navLabel, dynamicLabel, queueLabel, promptLabel, attrLabel) {
    const nav = {nodeType: 3, nodeValue: 'Dashboard'};
    const added = {nodeType: 3, nodeValue: 'Install'};
    const queue = {nodeType: 3, nodeValue: 'Queue (12)'};
    const prompt = {nodeType: 3, nodeValue: 'Install firefox?'};
    const safety = {nodeType: 3, nodeValue: 'Potentially unsafe permissions'};
    const greeting = {nodeType: 3, nodeValue: 'Good evening'};
    const files = {nodeType: 3, nodeValue: 'Showing the first 200 of 300 files — use the filter to narrow down.'};
    const findings = auditLabels.map(text => ({nodeType: 3, nodeValue: text}));
    const settings = {
        nodeType: 1, childNodes: [], matches: () => false,
        attributes: {title: 'Remember root password for the session'},
        getAttribute(attr) { return this.attributes[attr] || null; },
        setAttribute(attr, value) { this.attributes[attr] = value; }
    };
    const initial = renderedGreeting('Good morning', 'Ana & Bob');
    const body = {
        nodeType: 1, childNodes: [nav, initial.heading], matches: () => false,
        getAttribute: () => null, setAttribute: () => {}
    };
    const handlers = {};
    let observer;
    let observerCount = 0;
    let selectedLocale = locale;
    const document = {body, title: 'Atlas - Application Manager', documentElement: {lang: 'en'}};
    const context = {
        Node: {TEXT_NODE: 3, ELEMENT_NODE: 1},
        document,
        window: {
            addEventListener: (event, fn) => { handlers[event] = fn; },
            pywebview: {api: {get_ui_locale: async () => selectedLocale}}
        },
        MutationObserver: class {
            constructor(callback) { this.callback = callback; observerCount++; }
            observe() { observer = this; }
        }
    };
    vm.runInNewContext(source, context);
    await handlers.pywebviewready();
    await context.window.dinxLocaleReady;
    if (initial.label.nodeValue !== greetings[locale][0] || initial.user.nodeValue !== ', Ana & Bob')
        throw Error(`${locale}: initial dashboard greeting: ${initial.label.nodeValue}${initial.user.nodeValue}`);
    if (nav.nodeValue !== navLabel) throw Error(`${locale}: ${nav.nodeValue}`);
    if (observer) {
        body.childNodes.push(settings);
        observer.callback([{type: 'childList', addedNodes: [added, queue, prompt, safety, greeting, files, settings, ...findings]}]);
        if (added.nodeValue !== dynamicLabel) throw Error(`${locale}: ${added.nodeValue}`);
        if (locale !== 'en' && locale !== 'zz-ZZ')
            for (let i = 0; i < findings.length; i++)
                if (findings[i].nodeValue === auditLabels[i]) throw Error(`${locale}: audit warning untranslated: ${auditLabels[i]}`);
        if (queue.nodeValue !== queueLabel) throw Error(`${locale}: ${queue.nodeValue}`);
        if (prompt.nodeValue !== promptLabel) throw Error(`${locale}: ${prompt.nodeValue}`);
        if (settings.attributes.title !== attrLabel) throw Error(`${locale}: ${settings.attributes.title}`);
        if (locale !== 'en' && locale !== 'zz-ZZ') {
            if (safety.nodeValue === 'Potentially unsafe permissions') throw Error(`${locale}: untranslated permission warning`);
            if (greeting.nodeValue === 'Good evening') throw Error(`${locale}: untranslated dashboard greeting`);
            if (!files.nodeValue.startsWith(locale === 'es' ? 'Mostrando los primeros' : 'Mostrando os primeiros'))
                throw Error(`${locale}: untranslated file count: ${files.nodeValue}`);
        }
        if (document.documentElement.lang !== (locale === 'zz-ZZ' ? 'en' : locale.toLowerCase()))
            throw Error(`${locale}: document language: ${document.documentElement.lang}`);
        settings.attributes.placeholder = 'Type a command or page…';
        observer.callback([{type: 'attributes', target: settings, attributeName: 'placeholder'}]);
        if (locale !== 'en' && locale !== 'zz-ZZ' && settings.attributes.placeholder === 'Type a command or page…')
            throw Error(`${locale}: dynamic attribute was not translated`);
    } else if (dynamicLabel !== 'Install') {
        throw Error(`${locale}: observer missing`);
    }
    const rerendered = renderedGreeting('Good afternoon', 'João & Ana');
    body.childNodes.push(rerendered.heading);
    observer.callback([{type: 'childList', addedNodes: [rerendered.heading]}]);
    if (rerendered.label.nodeValue !== greetings[locale][1] || rerendered.user.nodeValue !== ', João & Ana')
        throw Error(`${locale}: rerendered dashboard greeting: ${rerendered.label.nodeValue}${rerendered.user.nodeValue}`);
    const unnamed = renderedGreeting('Good evening', '');
    body.childNodes.push(unnamed.heading);
    observer.callback([{type: 'childList', addedNodes: [unnamed.heading]}]);
    if (unnamed.label.nodeValue !== greetings[locale][2] || unnamed.user.nodeValue !== '')
        throw Error(`${locale}: greeting without a name: ${unnamed.label.nodeValue}${unnamed.user.nodeValue}`);
    return {
        async switchTo(next) {
            selectedLocale = next;
            await handlers.pywebviewready();
            if (observerCount !== 1 || rerendered.label.nodeValue !== greetings[next][1]
                || rerendered.user.nodeValue !== ', João & Ana'
                || nav.nodeValue !== (next === 'es' ? 'Panel' : next === 'en' ? 'Dashboard' : 'Painel')
                || document.documentElement.lang !== (next === 'en' ? 'en' : next.toLowerCase())
                || settings.attributes.title !== (next === 'es'
                    ? 'Recordar la contraseña de administrador durante la sesión'
                    : next === 'en' ? 'Remember root password for the session'
                    : 'Lembrar a senha de administrador durante a sessão'))
                throw Error(`${locale} → ${next}: greeting, navigation or settings did not switch: ${rerendered.label.nodeValue}${rerendered.user.nodeValue}, ${nav.nodeValue}, ${settings.attributes.title}`);
            const last = renderedGreeting('Good evening', 'Maria');
            observer.callback([{type: 'childList', addedNodes: [last.heading]}]);
            if (last.label.nodeValue !== greetings[next][2] || last.user.nodeValue !== ', Maria')
                throw Error(`${locale} → ${next}: newly rendered greeting: ${last.label.nodeValue}${last.user.nodeValue}`);
            last.label.nodeValue = 'Good morning';
            observer.callback([{type: 'characterData', target: last.label}]);
            if (last.label.nodeValue !== greetings[next][0] || last.user.nodeValue !== ', Maria')
                throw Error(`${locale} → ${next}: updated greeting: ${last.label.nodeValue}${last.user.nodeValue}`);
        }
    };
}
(async () => {
    const switched = await check('pt-BR', 'Painel', 'Instalar', 'Fila (12)', 'Instalar firefox?',
                'Lembrar a senha de administrador durante a sessão');
    await switched.switchTo('es');
    await switched.switchTo('pt-PT');
    await switched.switchTo('en');
    await switched.switchTo('pt-BR');
    await check('pt-PT', 'Painel', 'Instalar', 'Fila (12)', 'Instalar firefox?',
                'Lembrar a senha de administrador durante a sessão');
    await check('es', 'Panel', 'Instalar', 'Cola (12)', '¿Instalar firefox?',
                'Recordar la contraseña de administrador durante la sesión');
    await check('en', 'Dashboard', 'Install', 'Queue (12)', 'Install firefox?',
                'Remember root password for the session');
    await check('zz-ZZ', 'Dashboard', 'Install', 'Queue (12)', 'Install firefox?',
                'Remember root password for the session');
})().catch(error => { console.error(error); process.exitCode = 1; });
'''
        run('node', '-e', webview_smoke, str(atlas / 'view/webview/dinx-locale.js'),
            json.dumps(audit_labels, ensure_ascii=False), str(atlas / 'view/webview/main.js'))
        main_js = (atlas / 'view/webview/main.js').read_text()
        assert 'new Date(act.timestamp).toLocaleString(document.documentElement.lang)' in main_js
        assert 'new Date().toLocaleDateString(document.documentElement.lang)' in main_js
        assert main_js.count('new Date(n.date_iso).toLocaleDateString(document.documentElement.lang') == 2
        assert "'date_iso': dt.isoformat() if dt else None" in (atlas / 'view/webview/api.py').read_text()
        assert not __import__('re').search(r'\.toLocale(?:Date)?String\(\)', main_js), 'browser-default locale leaked into dates or numbers'
        print(summary.strip(), f'webview=ok audit_labels={len(audit_labels)} localized_dates=ok')


if __name__ == '__main__':
    main()
