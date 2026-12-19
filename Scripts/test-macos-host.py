#!/usr/bin/env python3
"""Exercise the sample's shared SwiftUI entry point and unit tests on a Mac.

Only the throwaway Xcode project targets macOS. The actual iOS project, App Clip,
provisioning settings and sources are never edited.
"""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="A new .xcresult path")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    result = args.output.resolve()
    result.parent.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory(prefix="TCAHost-") as directory:
        work = Path(directory)
        for folder in ("TCAtest", "TCAtestTests", "Packages", "MyAppClip", "TCAtestUITests"):
            (work / folder).symlink_to(root / folder, target_is_directory=True)
        project = work / "TCAtest.xcodeproj"
        shutil.copytree(root / project.name, project, ignore=shutil.ignore_patterns("xcuserdata"))
        pbx = project / "project.pbxproj"
        text = pbx.read_text()
        # Exclude the iOS-only App Clip from the temporary application target.
        for entry in ("2676C0182F2F3F1B00338353 /* Embed App Clips */,",
                      "2676C0162F2F3F1B00338353 /* PBXTargetDependency */,"):
            if text.count(entry) != 1:
                raise RuntimeError("Review App Clip target references before running the Mac harness")
            text = text.replace(entry, "")
        pbx.write_text(text.replace('SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";',
                                    'SUPPORTED_PLATFORMS = macosx;')
                       .replace('Composable.TCAtest;', 'Composable.TCAtest.MacTests;'))
        scheme = project / "xcshareddata/xcschemes/TCAtest.xcscheme"
        doc = ET.parse(scheme)
        tests = doc.find("./TestAction/Testables")
        for item in list(tests):
            if item.find("BuildableReference").get("BuildableName") != "TCAtestTests.xctest":
                tests.remove(item)
        action = doc.find("./TestAction")
        action.set("shouldUseLaunchSchemeArgsEnv", "NO")
        ET.SubElement(ET.SubElement(action, "CommandLineArguments"), "CommandLineArgument",
                      argument="--ui-testing", isEnabled="YES")
        doc.write(scheme)
        command = ["xcodebuild", "test", "-project", str(project), "-scheme", "TCAtest",
                   "-destination", "platform=macOS,arch=arm64", "-enableCodeCoverage", "YES",
                   "-only-testing:TCAtestTests", "-parallel-testing-enabled", "NO",
                   "-resultBundlePath", str(result), "-skipPackageUpdates",
                   "-derivedDataPath", os.getenv("COVERAGE_DERIVED_DATA", str(work / "DerivedData")),
                   "CODE_SIGN_STYLE=Manual", "CODE_SIGN_IDENTITY=-", "DEVELOPMENT_TEAM="]
        subprocess.run(command, cwd=work, check=True)


if __name__ == "__main__":
    main()
