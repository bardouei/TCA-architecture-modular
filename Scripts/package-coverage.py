#!/usr/bin/env python3
"""Run every package under Xcode on macOS and write English Markdown reports."""
from collections import Counter
import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
MODULES = sorted(p.parent.name for p in (ROOT / 'Packages').glob('*/Package.swift'))


def run_tests(out):
    out.mkdir(parents=True, exist_ok=False)
    ws = out / 'Modules.xcworkspace'
    schemes = ws / 'xcshareddata/xcschemes'
    schemes.mkdir(parents=True)
    project = next(p for p in ROOT.glob('*.xcodeproj') if (p / 'project.pbxproj').is_file())
    pins = project / 'project.xcworkspace/xcshareddata/swiftpm/Package.resolved'
    if pins.exists():
        (ws / 'xcshareddata/swiftpm').mkdir()
        shutil.copyfile(pins, ws / 'xcshareddata/swiftpm/Package.resolved')
    workspace = ET.Element('Workspace', version='1.0')
    prefix = os.path.relpath(ROOT, out)
    ET.SubElement(workspace, 'FileRef', location=f'group:{prefix}/{project.name}')
    scheme = ET.Element('Scheme', version='1.7')
    build = ET.SubElement(scheme, 'BuildAction', buildImplicitDependencies='YES', parallelizeBuildables='YES')
    entries = ET.SubElement(build, 'BuildActionEntries')
    action = ET.SubElement(scheme, 'TestAction', buildConfiguration='Debug', codeCoverageEnabled='YES',
                           shouldUseLaunchSchemeArgsEnv='NO', shouldAutocreateTestPlan='YES',
                           selectedDebuggerIdentifier='Xcode.DebuggerFoundation.Debugger.LLDB',
                           selectedLauncherIdentifier='Xcode.DebuggerFoundation.Launcher.LLDB')
    tests = ET.SubElement(action, 'Testables')
    for module in MODULES:
        path = f'{prefix}/Packages/{module}'
        ET.SubElement(workspace, 'FileRef', location='group:' + path)
        entry = ET.SubElement(entries, 'BuildActionEntry', buildForTesting='YES', buildForRunning='NO',
                              buildForProfiling='NO', buildForArchiving='NO', buildForAnalyzing='NO')
        test = ET.SubElement(tests, 'TestableReference', skipped='NO', parallelizable='NO')
        for parent in (entry, test):
            ET.SubElement(parent, 'BuildableReference', BuildableIdentifier='primary',
                          BlueprintIdentifier=module + 'Tests', BlueprintName=module + 'Tests',
                          BuildableName=module + 'Tests', ReferencedContainer='container:' + path)
    fixture = ROOT / 'Scripts/mapper-ui-fixture.py'
    server = None
    try:
        if fixture.exists():
            with socket.socket() as probe:
                probe.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
                probe.bind(('127.0.0.1', 52385))
            ET.SubElement(ET.SubElement(action, 'EnvironmentVariables'), 'EnvironmentVariable',
                          key='FEEDAR_ORGAN_ORIGIN', value='http://127.0.0.1:52385', isEnabled='YES')
            server = subprocess.Popen([sys.executable, str(fixture)], cwd=ROOT)
            deadline = time.monotonic() + 10
            while True:
                if server.poll() is not None or time.monotonic() >= deadline:
                    raise RuntimeError('The loopback fixture failed to start. Check port 52385.')
                try:
                    with socket.create_connection(('127.0.0.1', 52385), timeout=0.25):
                        break
                except OSError:
                    time.sleep(0.1)
        ET.ElementTree(workspace).write(ws / 'contents.xcworkspacedata', encoding='utf-8')
        ET.ElementTree(scheme).write(schemes / 'Modules.xcscheme', encoding='utf-8')
        result = out / 'Modules.xcresult'
        subprocess.run(['xcodebuild', 'test', '-workspace', str(ws), '-scheme', 'Modules',
                        '-destination', 'platform=macOS,arch=arm64', '-enableCodeCoverage', 'YES',
                        '-parallel-testing-enabled', 'NO', '-skipPackageUpdates', '-derivedDataPath',
                        os.getenv('COVERAGE_DERIVED_DATA', str(out / 'DerivedData')),
                        '-resultBundlePath', str(result)], check=True, cwd=ROOT)
        return result
    finally:
        if server is not None:
            server.terminate()
            server.wait()


def cases(node):
    if node['nodeType'] == 'Test Case':
        yield node
    else:
        for child in node.get('children', []):
            yield from cases(child)


def percent(hit, total):
    return f'{100 * hit / total:.2f}%' if total else 'N/A'


def reports(result):
    def read(*args):
        return json.loads(subprocess.check_output(['xcrun', *args]))
    summary = read('xcresulttool', 'get', 'test-results', 'summary', '--path', str(result))
    tree = read('xcresulttool', 'get', 'test-results', 'tests', '--path', str(result))
    coverage = read('xccov', 'view', '--report', '--json', str(result))
    groups = {g['name']: g for root in tree['testNodes'] for g in root.get('children', [])}
    targets = {t['name']: t for t in coverage['targets']}
    expected = {name + 'Tests' for name in MODULES}
    if set(groups) != expected or not expected.issubset(targets):
        raise SystemExit(f'Incomplete target set. Missing {expected - (groups.keys() & targets.keys())}')
    if summary['result'] != 'Passed' or summary['failedTests'] or summary['skippedTests']:
        raise SystemExit('Resolve failed or skipped tests before replacing a verified report.')
    date = datetime.fromtimestamp(summary['finishTime'], timezone.utc).date()
    device = summary['devicesAndConfigurations'][0]['device']
    run = f'{date} UTC · {device["platform"]} {device["osVersion"]} · {device["architecture"]} · Debug'
    rows = []
    docs = {}
    counts = Counter()
    for module in MODULES:
        name = module + 'Tests'
        root = ROOT / 'Packages' / module
        group = groups[name]
        passed = sum(c['result'] == 'Passed' for c in cases(group))
        if not passed or any(c['result'] != 'Passed' for c in cases(group)):
            raise SystemExit(f'Check the results for {name}.')
        files = {}
        for file in targets[name]['files']:
            source = Path(file['path']).resolve()
            if source.is_relative_to(root / 'Sources') and file['executableLines']:
                if source in files:
                    raise SystemExit(f'Duplicate coverage for {source}')
                files[source] = (file['coveredLines'], file['executableLines'])
        if not files:
            raise SystemExit(f'No executable sources for {module}. Check the checkout and result bundle.')
        hit = sum(x for x, _ in files.values())
        total = sum(y for _, y in files.values())
        counts.update(tests=passed, hit=hit, total=total)
        rows.append(f'| [{module}](Packages/{module}/COVERAGE.md) | {passed} | {hit} | {total} | {total-hit} | {percent(hit,total)} |')
        lines = [f'# {module} test report', '', run, '',
                 f'**{percent(hit,total)} line coverage** · {hit} of {total} executable lines covered · {total-hit} uncovered.',
                 '', f'**{passed} tests passed**, 0 failed, 0 skipped in `{name}`.', '',
                 '## Suite results', '', '| Suite | Passed |', '|---|---:|']
        for suite in group['children']:
            lines.append(f'| {suite["name"]} | {len(list(cases(suite)))} |')
        lines += ['', '## Source files', '', '| File | Covered | Executable | Missed | Coverage |', '|---|---:|---:|---:|---:|']
        for path, (a, b) in sorted(files.items(), key=lambda item: (item[1][0]/item[1][1], str(item[0]))):
            lines.append(f'| [{path.name}]({path.relative_to(root)}) | {a} | {b} | {b-a} | {percent(a,b)} |')
        missing = sorted(set((root / 'Sources').rglob('*.swift')) - set(files))
        if missing:
            lines += ['', '### Sources without executable lines in this report', '',
                      'These files were absent from the coverage map or had zero instrumented lines. Platform guards and declaration-only files can cause this.', '']
            lines += [f'- [{p.name}]({p.relative_to(root)})' for p in missing]
        gaps = sorted(((b-a,p.name) for p,(a,b) in files.items() if b>a), reverse=True)[:3]
        lines += ['', '## Follow-up', '']
        if gaps:
            lines += ['Largest gaps by uncovered line count. Inspect the highlighted branches in Xcode before adding tests.', '']
            lines += [f'- `{file}` has {count} uncovered lines.' for count,file in gaps]
        else:
            lines += ['Every reported line executed. Continue checking failure paths, state transitions and boundary values.']
        lines += ['', 'See the [usage guide](USAGE.md) for scenarios and the [coverage methodology](../../COVERAGE.md) for scope and reproduction.', '']
        docs[root / 'COVERAGE.md'] = '\n'.join(lines)
    if counts['tests'] != summary['passedTests']:
        raise SystemExit('Suite counts do not match the result bundle.')
    a,b = counts['hit'], counts['total']
    docs[ROOT / 'COVERAGE.md'] = '\n'.join([
        '# Package coverage', '', run, '',
        f'**{counts["tests"]} tests passed across {len(MODULES)} packages.** No failures or skips.', '',
        '| Package | Passed | Covered | Executable | Missed | Line coverage |', '|---|---:|---:|---:|---:|---:|',
        *rows, f'| **Total** | **{counts["tests"]}** | **{a}** | **{b}** | **{b-a}** | **{percent(a,b)}** |',
        '', '## Method', '',
        'Xcode ran one test target per package on Apple Silicon. Each result uses the matching test target and its own Sources directory. This avoids counting the same source again when a dependency is linked into another test bundle. The total divides the sum of covered lines by the sum of executable lines. Parameterized tests count once per test case.',
        '', 'This measures line execution. Tests, generated accessors, dependencies, application entry points and iOS-only code outside the macOS binary are excluded. Open [host results](HOST-TESTS.md) for separate checks.',
        '', '## Reproduce', '', 'From the repository root with Xcode selected and Python 3.9 or newer, run', '',
        '```sh', 'python3 Scripts/package-coverage.py --output "$(mktemp -d)/run"', '```', '',
        'The script creates a temporary workspace and Modules.xcresult in the specified new folder. It only replaces the Markdown reports after checking the target list and test counts. Use `--result PATH.xcresult` to reprocess a run from the same checkout. Keep raw bundles outside version control.',
        '', '[Package index](Packages/README.md)', ''])
    for path, content in docs.items():
        path.write_text(content, encoding='utf-8')
    print(rows)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument('--result', type=Path)
    source.add_argument('--output', type=Path)
    args = parser.parse_args()
    reports(args.result.resolve() if args.result else run_tests(args.output.resolve()))
