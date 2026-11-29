"""Tests unitaires de l'API FastAPI qui ne touchent pas la base de données."""
import pytest
from fastapi.testclient import TestClient


@pytest.fixture(scope="module")
def client():
    import main  # importe l'application (aucune connexion à la base à l'import)

    return TestClient(main.app)


def test_health_repond_healthy(client):
    r = client.get("/health")
    assert r.status_code == 200
    assert r.json() == {"status": "healthy"}


def test_racine_indique_que_lapi_est_operationnelle(client):
    r = client.get("/")
    assert r.status_code == 200
    assert "docs" in r.json()


def test_route_inconnue_retourne_404(client):
    assert client.get("/api/route-qui-nexiste-pas").status_code == 404


def test_login_sans_corps_retourne_422(client):
    assert client.post("/api/auth/login", json={}).status_code == 422


def test_documentation_openapi_est_disponible(client):
    r = client.get("/openapi.json")
    assert r.status_code == 200
    assert "/api/auth/login" in r.json()["paths"]
