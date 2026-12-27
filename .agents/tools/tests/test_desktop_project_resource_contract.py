"""Caracteriza las declaraciones de entrada sin ejecutar MSBuild."""

from pathlib import Path
import unittest
import xml.etree.ElementTree as ET


ROOT = Path(__file__).resolve().parents[3] / "xupertv-desktop"
PACKAGE = "$(XprChannelPackage)"
DIGEST = "$(XprChannelPackageSha256)"


class DesktopProjectResourceContractTest(unittest.TestCase):
    def project(self, product, name):
        return ET.parse(ROOT / product / f"XuperTv{name}.csproj").getroot()

    def check_gate(self, project):
        gates = project.findall("./Target[@Name='RequireAuthorizedDesktopBuild']")
        self.assertEqual(len(gates), 1)
        gate, = gates
        self.assertTrue({"PrepareForBuild", "PrepareResources", "CoreCompile"}
                        .issubset(gate.attrib["BeforeTargets"].split(";")))
        self.assertTrue(any(
            error.get("Condition") == "'$(XprDesktopBuildAuthorized)' != 'true'"
            for error in gate.findall("Error")
        ))
        self.assertEqual(project.findtext("./PropertyGroup/TargetFramework"), "net48")
        self.assertEqual(project.findtext("./PropertyGroup/Deterministic"), "true")
        return gate

    def check_resource(self, project):
        gate = self.check_gate(project)
        resources = project.findall("./ItemGroup/EmbeddedResource")
        self.assertEqual(len(resources), 1)
        resource, = resources
        self.assertEqual(resource.get("Include"), PACKAGE)
        self.assertEqual(resource.findtext("LogicalName"), "XuperTV-v3-fixed.zip")
        self.assertTrue(any(
            error.get("Condition") == f"'{PACKAGE}' == '' or '{DIGEST}' == ''"
            for error in gate.findall("Error")
        ))
        hashes = gate.findall("VerifyFileHash")
        self.assertEqual(len(hashes), 1)
        digest, = hashes
        self.assertEqual(digest.attrib, {"File": PACKAGE, "Hash": DIGEST, "Algorithm": "SHA256"})

    def test_bridge_has_no_roku_resource_dependency(self):
        project = self.project("bridge", "Bridge")
        self.check_gate(project)
        self.assertFalse(project.findall(".//EmbeddedResource"))
        self.assertFalse(project.findall(".//VerifyFileHash"))

    def test_installer_checks_the_input_it_embeds(self):
        self.check_resource(self.project("installer", "Installer"))

    def test_rejects_a_hash_check_for_a_different_input(self):
        project = self.project("installer", "Installer")
        project.find(".//VerifyFileHash").set("File", "$(UnrelatedPackage)")
        with self.assertRaises(AssertionError):
            self.check_resource(project)

    def test_rejects_unchecked_resource_preparation(self):
        project = self.project("installer", "Installer")
        project.find("./Target").set("BeforeTargets", "PrepareForBuild;CoreCompile")
        with self.assertRaises(AssertionError):
            self.check_resource(project)
