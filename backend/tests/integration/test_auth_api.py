"""Intégration API <-> base : connexion, rôles et contrôle d'accès par jeton."""
import pytest
from fastapi import HTTPException
from jose import jwt

from utils.security import ALGORITHM, SECRET_KEY, create_access_token, get_current_user


def _login(client, email, password):
    return client.post("/api/auth/login", json={"email": email, "password": password})


def test_connexion_reussie_retourne_jeton_et_role(client, creer_utilisateur):
    user = creer_utilisateur(role="Medecin")

    r = _login(client, "alice@example.com", "MotDePasse1!")

    assert r.status_code == 200
    body = r.json()
    assert body["token_type"] == "bearer"
    assert body["role"] == "Medecin"
    assert body["user_id"] == user.utilisateur_id
    payload = jwt.decode(body["access_token"], SECRET_KEY, algorithms=[ALGORITHM])
    assert payload["sub"] == str(user.utilisateur_id)


def test_connexion_insensible_a_la_casse_de_l_email(client, creer_utilisateur):
    creer_utilisateur(email="alice@example.com")
    assert _login(client, "  ALICE@Example.COM ", "MotDePasse1!").status_code == 200


def test_mauvais_mot_de_passe_retourne_401_et_aucun_jeton(client, creer_utilisateur):
    """Échec contrôlé : un mauvais mot de passe ne donne jamais de jeton."""
    creer_utilisateur()
    r = _login(client, "alice@example.com", "mauvais")
    assert r.status_code == 401
    assert "access_token" not in r.json()


def test_email_inconnu_retourne_401(client):
    assert _login(client, "personne@example.com", "x").status_code == 401


def test_compte_inactif_retourne_403(client, creer_utilisateur):
    creer_utilisateur(statut="INACTIVE")
    r = _login(client, "alice@example.com", "MotDePasse1!")
    assert r.status_code == 403
    assert "inactif" in r.json()["detail"].lower()


def test_get_current_user_retourne_le_role_de_la_base(db, creer_utilisateur):
    user = creer_utilisateur(role="Administrateur")
    token = create_access_token({"sub": str(user.utilisateur_id), "role": "Patient"})

    courant = get_current_user(token=token, db=db)

    # Le rôle vient de la base, pas du jeton.
    assert courant["role"] == "Administrateur"
    assert courant["user_id"] == user.utilisateur_id


def test_get_current_user_refuse_un_utilisateur_supprime(db):
    token = create_access_token({"sub": "4242", "role": "Patient"})
    with pytest.raises(HTTPException) as exc:
        get_current_user(token=token, db=db)
    assert exc.value.status_code == 401
