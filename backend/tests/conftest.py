"""Configuration pytest commune (tests unitaires et d'intégration).

Les variables d'environnement sont définies AVANT tout import de l'application,
car `database.py` crée l'engine SQLAlchemy dès son import.
"""
import os
import sys
from pathlib import Path

import pytest

BACKEND_DIR = Path(__file__).resolve().parents[1]
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

# Base de test : jamais la base de développement. Surchargée par Jenkins / test.sh.
os.environ.setdefault(
    "DATABASE_URL", "postgresql://postgres:test@localhost:55432/bioscan_test"
)
os.environ.setdefault("SECRET_KEY", "cle-de-test-uniquement")
os.environ["TESTING"] = "1"


def _charger_tous_les_modeles():
    """Importe tous les modèles ORM.

    Certains modèles se référencent par leur nom (ex. « Patient » dans
    BilanBiologique) : SQLAlchemy ne peut résoudre ces relations que si toutes les
    classes sont importées. L'application le fait via main.py ; un test qui
    importe un seul service doit donc le faire aussi (aucune connexion à la base).
    """
    import importlib
    import pkgutil

    import models

    for module in pkgutil.iter_modules(models.__path__):
        importlib.import_module(f"models.{module.name}")


_charger_tous_les_modeles()


def pytest_collection_modifyitems(config, items):
    """Marque automatiquement comme « integration » tout test du dossier integration/."""
    for item in items:
        if "integration" in Path(str(item.fspath)).parts:
            item.add_marker(pytest.mark.integration)
