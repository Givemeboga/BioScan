"""Fixtures d'intégration : vraie base PostgreSQL de test.

Garde-fou : ces tests vident les tables. Ils refusent de tourner si le nom de la
base ne contient pas « test », pour ne jamais effacer une base de développement.
Le schéma « bioscan » est créé à partir des modèles SQLAlchemy (même schéma que
celui utilisé par l'application : voir database.py et __table_args__ des modèles).
"""
import importlib
import pkgutil

import pytest
from sqlalchemy import text
from sqlalchemy.engine import make_url
from sqlalchemy.orm import sessionmaker

ROLES = ["Administrateur", "Patient", "Technicien biologiste", "Medecin"]


@pytest.fixture(scope="session")
def engine():
    from database import DATABASE_URL, Base
    from database import engine as app_engine
    import models

    nom_base = make_url(DATABASE_URL).database or ""
    if "test" not in nom_base.lower():
        pytest.exit(
            f"Refus d'exécuter les tests d'intégration sur la base « {nom_base} » : "
            "le nom doit contenir « test ».",
            returncode=2,
        )

    for module in pkgutil.iter_modules(models.__path__):
        importlib.import_module(f"models.{module.name}")

    with app_engine.begin() as conn:
        conn.execute(text("DROP SCHEMA IF EXISTS bioscan CASCADE"))
        conn.execute(text("CREATE SCHEMA bioscan"))
    Base.metadata.create_all(app_engine)
    yield app_engine
    app_engine.dispose()


@pytest.fixture(autouse=True)
def base_propre(engine):
    """Vide toutes les tables avant chaque test et recrée les 4 rôles de référence."""
    from database import Base

    tables = ", ".join(f'"{t.schema}"."{t.name}"' for t in Base.metadata.sorted_tables)
    with engine.begin() as conn:
        conn.execute(text(f"TRUNCATE {tables} RESTART IDENTITY CASCADE"))
        for nom in ROLES:
            conn.execute(text("INSERT INTO bioscan.role (nom) VALUES (:nom)"), {"nom": nom})
    yield


@pytest.fixture
def db(engine):
    session = sessionmaker(bind=engine, autoflush=False)()
    try:
        yield session
    finally:
        session.close()


@pytest.fixture
def creer_utilisateur(db):
    """Fabrique un utilisateur avec un mot de passe haché et le rôle demandé."""
    from models.role import Role
    from models.utilisateur import Utilisateur
    from utils.security import hash_password

    def _creer(email="alice@example.com", password="MotDePasse1!", role="Patient", statut="ACTIVE"):
        role_obj = db.query(Role).filter_by(nom=role).one()
        user = Utilisateur(
            nom_utilisateur="Alice Test",
            email=email,
            mot_de_passe=hash_password(password),
            statut=statut,
            role_id=role_obj.role_id,
        )
        db.add(user)
        db.commit()
        return user

    return _creer


@pytest.fixture
def client(engine):
    from fastapi.testclient import TestClient

    import main

    return TestClient(main.app)
