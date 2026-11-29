"""Intégration service d'analyse <-> base : du bilan au rapport d'anomalies."""
import pytest

from models.bilan_biologique import BilanBiologique, StatutDocument
from models.patient import Patient
from models.rapport_anomalie import RapportAnomalie
from services.analysis_service import process_bilan


@pytest.fixture
def bilan(db, creer_utilisateur):
    user = creer_utilisateur(role="Patient")
    patient = Patient(utilisateur_id=user.utilisateur_id)
    db.add(patient)
    db.commit()
    b = BilanBiologique(type="Sang", nom_fichier="bilan.csv", patient_id=patient.patient_id)
    db.add(b)
    db.commit()
    return b


def test_bilan_avec_anomalies_persiste_un_rapport(db, bilan):
    result = process_bilan(db, bilan.bilan_id, {"sex": "female", "hemoglobin": 10.5, "crp": 15})

    assert result["status"] == "ANOMALIES_DETECTED"
    db.expire_all()
    assert db.get(BilanBiologique, bilan.bilan_id).statut == StatutDocument.EN_COURS
    rapports = db.query(RapportAnomalie).filter_by(bilan_id=bilan.bilan_id).all()
    assert len(rapports) == 1
    assert rapports[0].type_anomalie == "hemoglobin_low, crp_high"
    assert rapports[0].patient_id == bilan.patient_id


def test_bilan_normal_est_valide_sans_rapport(db, bilan):
    result = process_bilan(db, bilan.bilan_id, {"sex": "male", "hemoglobin": 15, "crp": 1})

    assert result["status"] == "NO_ANOMALY"
    db.expire_all()
    assert db.get(BilanBiologique, bilan.bilan_id).statut == StatutDocument.VALIDE
    assert db.query(RapportAnomalie).count() == 0


def test_bilan_inexistant_ne_cree_rien(db, bilan):
    """Échec contrôlé : un identifiant inconnu lève une erreur et ne modifie rien."""
    with pytest.raises(Exception, match="Bilan introuvable"):
        process_bilan(db, bilan.bilan_id + 1000, {"hemoglobin": 5})
    assert db.query(RapportAnomalie).count() == 0
