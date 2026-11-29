"""Tests unitaires des parseurs de fichiers de bilans (CSV, JSON, XML) et de la fabrique."""
import json

import pytest

from parsers.csv_parser import CSVParser
from parsers.json_parser import JSONParser
from parsers.parser_factory import ParserFactory
from parsers.xml_parser import XMLParser


@pytest.mark.parametrize(
    "nom, classe",
    [("bilan.csv", CSVParser), ("bilan.JSON", JSONParser), ("a.b.xml", XMLParser)],
)
def test_fabrique_choisit_le_bon_parseur(nom, classe):
    assert isinstance(ParserFactory.get_parser(nom), classe)


def test_fabrique_refuse_un_format_non_supporte():
    with pytest.raises(ValueError, match="Format non supporté"):
        ParserFactory.get_parser("bilan.exe")


def test_csv_valide(tmp_path):
    f = tmp_path / "bilan.csv"
    f.write_text("parametre,valeur\nhemoglobin,12.5\nglucose_fasting,1.1\n", encoding="utf-8")
    result = CSVParser().parse(str(f))
    assert result == {
        "type": "GENERAL",
        "parametres": {"hemoglobin": 12.5, "glucose_fasting": 1.1},
    }


def test_csv_sans_colonne_valeur_leve_une_erreur(tmp_path):
    f = tmp_path / "mauvais.csv"
    f.write_text("parametre,mesure\nhemoglobin,12.5\n", encoding="utf-8")
    with pytest.raises(KeyError):
        CSVParser().parse(str(f))


def test_csv_valeur_non_numerique_leve_une_erreur(tmp_path):
    f = tmp_path / "texte.csv"
    f.write_text("parametre,valeur\nhemoglobin,beaucoup\n", encoding="utf-8")
    with pytest.raises(ValueError):
        CSVParser().parse(str(f))


def test_json_valide(tmp_path):
    f = tmp_path / "bilan.json"
    f.write_text(json.dumps({"type": "Sang", "parametres": {"crp": 3.0}}), encoding="utf-8")
    assert JSONParser().parse(str(f)) == {"type": "Sang", "parametres": {"crp": 3.0}}


def test_json_invalide_leve_une_erreur(tmp_path):
    f = tmp_path / "casse.json"
    f.write_text("{pas du json", encoding="utf-8")
    with pytest.raises(json.JSONDecodeError):
        JSONParser().parse(str(f))


def test_xml_valide(tmp_path):
    f = tmp_path / "bilan.xml"
    f.write_text(
        "<bilan><type>Sang</type>"
        "<parametre><nom>crp</nom><valeur>4.5</valeur></parametre>"
        "<parametre><nom>wbc</nom><valeur>7000</valeur></parametre></bilan>",
        encoding="utf-8",
    )
    assert XMLParser().parse(str(f)) == {
        "type": "Sang",
        "parametres": {"crp": 4.5, "wbc": 7000.0},
    }
