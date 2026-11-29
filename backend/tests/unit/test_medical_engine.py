"""Tests unitaires du moteur d'analyse biologique (medical_engine)."""
import json
from pathlib import Path

import pytest

from medical_engine import analyzer
from medical_engine.analyzer import analyze_bilan, analyze_parameter

ENGINE_DIR = Path(analyzer.__file__).parent


def test_valeur_normale_ne_donne_aucune_anomalie():
    assert analyze_parameter("glucose_fasting", 85) is None


def test_valeur_trop_basse_donne_anomalie_low():
    assert analyze_parameter("hemoglobin", 10.5, sex="female") == "hemoglobin_low"


def test_valeur_trop_haute_donne_anomalie_high():
    assert analyze_parameter("glucose_fasting", 130) == "glucose_fasting_high"


def test_bornes_incluses_sont_normales():
    # 70 et 100 sont les bornes de la glycémie à jeun : elles sont normales.
    assert analyze_parameter("glucose_fasting", 70) is None
    assert analyze_parameter("glucose_fasting", 100) is None


def test_parametre_inconnu_est_ignore():
    assert analyze_parameter("parametre_inexistant", 42) is None


def test_plage_depend_du_sexe():
    # 12.5 g/dL : normal pour une femme (12-16), bas pour un homme (13-17).
    assert analyze_parameter("hemoglobin", 12.5, sex="female") is None
    assert analyze_parameter("hemoglobin", 12.5, sex="male") == "hemoglobin_low"


def test_sexe_sans_plage_specifique_utilise_la_plage_generale():
    # « wbc » n'a que la plage « general » : le sexe ne doit rien changer.
    assert analyze_parameter("wbc", 3000, sex="female") == "wbc_low"
    assert analyze_parameter("wbc", 7000, sex="male") is None


def test_analyze_bilan_complet():
    data = {"sex": "female", "hemoglobin": 10.5, "glucose_fasting": 130, "crp": 2}
    assert analyze_bilan(data) == ["hemoglobin_low", "glucose_fasting_high"]


def test_analyze_bilan_normal_retourne_liste_vide():
    assert analyze_bilan({"sex": "male", "hemoglobin": 15, "crp": 1}) == []


def test_analyze_bilan_ne_traite_pas_le_sexe_comme_un_parametre():
    assert analyze_bilan({"sex": "female"}) == []


def test_valeur_non_numerique_leve_une_erreur():
    """Cas d'erreur : une valeur texte ne doit pas être silencieusement acceptée."""
    with pytest.raises(TypeError):
        analyze_parameter("glucose_fasting", "abc")


def test_valeur_manquante_dans_le_bilan_leve_une_erreur():
    with pytest.raises(TypeError):
        analyze_bilan({"sex": "male", "hemoglobin": None})


def test_plages_de_reference_sont_coherentes():
    """min < max pour chaque plage de chaque paramètre."""
    ranges = json.loads((ENGINE_DIR / "reference_ranges.json").read_text(encoding="utf-8"))
    assert ranges, "reference_ranges.json ne doit pas être vide"
    for name, ref in ranges.items():
        for key in ("general", "male", "female"):
            if key in ref:
                assert ref[key]["min"] < ref[key]["max"], f"{name}/{key}"


def test_explications_ont_un_texte_medecin_et_patient():
    explanations = json.loads((ENGINE_DIR / "explanations.json").read_text(encoding="utf-8"))
    for key, texts in explanations.items():
        assert texts.get("doctor_text"), key
        assert texts.get("patient_text"), key


@pytest.mark.xfail(
    reason="Explications manquantes pour plusieurs anomalies (voir rapport) : "
    "à compléter dans explanations.json",
    strict=False,
)
def test_toute_anomalie_possible_a_une_explication():
    ranges = json.loads((ENGINE_DIR / "reference_ranges.json").read_text(encoding="utf-8"))
    explanations = json.loads((ENGINE_DIR / "explanations.json").read_text(encoding="utf-8"))
    attendues = {f"{p}_{s}" for p in ranges for s in ("low", "high")}
    assert attendues <= set(explanations)
