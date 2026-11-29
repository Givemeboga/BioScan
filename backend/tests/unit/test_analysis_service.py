"""Tests unitaires de services.analysis_service avec une session de base simulée."""
from unittest.mock import MagicMock

import pytest

from models.rapport_anomalie import RapportAnomalie
from services.analysis_service import process_bilan


def _db_avec_bilan(bilan):
    db = MagicMock()
    db.query.return_value.filter_by.return_value.first.return_value = bilan
    return db


def test_bilan_avec_anomalies_cree_un_rapport():
    bilan = MagicMock(patient_id=5)
    db = _db_avec_bilan(bilan)

    result = process_bilan(db, 1, {"sex": "female", "hemoglobin": 10.5, "glucose_fasting": 130})

    assert result["status"] == "ANOMALIES_DETECTED"
    assert result["anomalies"] == ["hemoglobin_low", "glucose_fasting_high"]
    rapport = db.add.call_args.args[0]
    assert isinstance(rapport, RapportAnomalie)
    assert rapport.patient_id == 5
    assert rapport.type_anomalie == "hemoglobin_low, glucose_fasting_high"
    assert bilan.statut == "EN_COURS"
    db.commit.assert_called_once()


def test_bilan_normal_est_valide_sans_rapport():
    bilan = MagicMock(patient_id=5)
    db = _db_avec_bilan(bilan)

    result = process_bilan(db, 1, {"sex": "male", "hemoglobin": 15})

    assert result["status"] == "NO_ANOMALY"
    assert bilan.statut == "VALIDE"
    db.add.assert_not_called()
    db.commit.assert_called_once()


def test_bilan_introuvable_leve_une_erreur():
    db = _db_avec_bilan(None)
    with pytest.raises(Exception, match="Bilan introuvable"):
        process_bilan(db, 999, {"hemoglobin": 15})
    db.commit.assert_not_called()
