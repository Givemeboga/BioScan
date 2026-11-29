"""Intégration base de données : rôles de référence et contraintes d'intégrité."""
import pytest
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError

from models.patient import Patient
from models.role import Role
from models.utilisateur import Utilisateur


def test_les_quatre_roles_de_reference_existent(db):
    noms = {r.nom for r in db.query(Role).all()}
    assert noms == {"Administrateur", "Patient", "Technicien biologiste", "Medecin"}


def test_email_doit_etre_unique(db, creer_utilisateur):
    creer_utilisateur(email="dup@example.com")
    db.add(Utilisateur(email="dup@example.com", mot_de_passe="x", statut="ACTIVE"))
    with pytest.raises(IntegrityError):
        db.commit()
    db.rollback()


def test_patient_exige_un_utilisateur_existant(db):
    db.add(Patient(utilisateur_id=987654))
    with pytest.raises(IntegrityError):
        db.commit()
    db.rollback()


def test_un_utilisateur_ne_peut_avoir_qu_un_profil_patient(db, creer_utilisateur):
    user = creer_utilisateur()
    db.add(Patient(utilisateur_id=user.utilisateur_id))
    db.commit()
    db.add(Patient(utilisateur_id=user.utilisateur_id))
    with pytest.raises(IntegrityError):
        db.commit()
    db.rollback()


def test_connexion_utilise_le_schema_bioscan(db):
    assert db.execute(text("SHOW search_path")).scalar().replace(" ", "").startswith("bioscan")
